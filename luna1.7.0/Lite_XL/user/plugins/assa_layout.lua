-- assa_layout.lua — ASSA 脚本编辑器定制布局
--   顶部：菜单条（常用功能） + 工具栏（常用按钮）
--   主体（仿 editer）：左 命令树+命令解释 | 中 标签+编辑+底部日志/变量
--                      | 右 文件树 | 命令面板行 + 状态栏垫底
-- UTF-8, no BOM.
-- NOTE: priority must come BEFORE mod-version here: the header scanner in
-- core/init.lua stops reading as soon as mod-version matches, so a priority
-- line placed after it would be ignored (defaulting to 100 and loading
-- before treeview).
-- priority:200
-- mod-version:3

local core = require "core"
local Node = require "core.node"
local View = require "core.view"
local style = require "core.style"
local command = require "core.command"
local renderer = require "renderer"
local LogView = require "core.logview"
local ContextMenu = require "core.contextmenu"
local RootView = require "core.rootview"
local keymap = require "core.keymap"
local config = require "core.config"
local common = require "core.common"

-- ---------------------------------------------------------------------------
-- 提示里带快捷键：调试 6 件套有 F5/F9/F10/F11/F12 等（见下方 keymap.add）
--   单个键名大写好看（F9），组合键原样（ctrl+alt+=）
local function tip_of(cmd, text)
  if not text or not cmd then return text end
  local b = keymap.get_binding(cmd)
  if not b or b == "" then return text end
  if b:match("^[a-z][0-9]*$") then b = b:upper() end
  return text .. "    " .. b
end

-- 顶部按钮的悬浮提示（2026-10-20）
--   菜单（文件/编辑/…）不加 —— 菜单项本身带说明文字。
--   说法一律"简单直观"：一句话说清这个按钮干什么。
--   放文件顶层：工具栏 / 菜单行 / 右端开关三处都要用（分处不同作用域）。
-- ---------------------------------------------------------------------------
local BTN_TIPS = {
  -- 菜单行右侧：调试按钮组
  ["assa:debug-start"] = "调试模式：开=可断点/单步",
  ["assa:pause"]       = "运行 / 暂停 / 继续",
  ["assa:step-over"]   = "单步：执行下一行",
  ["assa:step-in"]     = "步入：进到函数里",
  ["assa:step-out"]    = "步出：跳出当前函数",
  ["assa:stop-script"] = "停止正在运行的脚本",
  -- 菜单行右端：三个开关
  ["__hover"]  = "悬浮提示：指向 API/指令时出说明",
  ["__guides"] = "缩进参考线：显示缩进层级",
  ["__color"]  = "按钮菜色显示",
  -- 第 2 排：工具栏
  ["core:new-doc"]         = "新建空白文件",
  ["core:open-file"]       = "打开文件",
  ["doc:save"]             = "保存当前文件",
  ["core:open-user-module"] = "用户配置：编辑器设置",
  ["assa:encrypt"]         = "加密当前文件",
  ["assa:decrypt"]         = "解密当前文件",
  ["code:format"]          = "格式化全文：自动排版",
  ["assa:fold-toggle-all"] = "折叠 / 展开全文",
}

-- 悬浮提示浮在鼠标旁（不占状态栏）。
-- 三处按钮分处不同作用域，lite-xl 又把一次鼠标移动派发给所有视图 → 各处直接
-- 写会互相清除。故按来源登记 + 统一裁决：谁命中谁登记（含鼠标位置），没命中
-- 就注销，最后取优先级最高的一条绘制。
local TIP_ORDER = { "menubar", "tb", "switches" }
local tip_sources = {}
local btn_tip = { text = nil, x = 0, y = 0 }
local function set_tip(key, tip, px, py)
  if tip then
    tip_sources[key] = { text = tip, x = px or 0, y = py or 0 }
  else
    tip_sources[key] = nil
  end
  local best
  for _, k in ipairs(TIP_ORDER) do
    if tip_sources[k] then best = tip_sources[k] break end
  end
  btn_tip = best or { text = nil, x = 0, y = 0 }
  -- 状态栏不显示 tooltip：原生工具栏会 show_tooltip(英文命令名)，这里一律清掉，
  -- 否则第 2 排按钮冒出来的就是 "core:new-doc" 这种英文。
  core.status_view:remove_tooltip()
end

-- 画顶部按钮的悬浮框（RootView 层 = 全部内容之上、无裁剪；与指令树悬浮同层）
local function draw_btn_tip()
  local t = btn_tip.text
  if not t then return end
  local font = style.font
  local pad = 8 * SCALE
  local lh = font:get_height() + 4 * SCALE
  local w = font:get_width(t) + pad * 2
  local h = lh + pad * 2
  local x, y = btn_tip.x + 14 * SCALE, btn_tip.y + 20 * SCALE
  local sw, sh = renderer.get_size()
  if x + w > sw - 6 then x = btn_tip.x - 14 * SCALE - w end -- 右缘翻到左侧
  if y + h > sh - 6 then y = btn_tip.y - 20 * SCALE - h end  -- 下缘翻到上方
  x = math.max(6, x)
  y = math.max(6, y)
  renderer.draw_rect(x, y, w, h, style.background3)
  local bc = style.line_number
  renderer.draw_rect(x, y, w, 1, bc)
  renderer.draw_rect(x, y + h - 1, w, 1, bc)
  renderer.draw_rect(x, y, 1, h, bc)
  renderer.draw_rect(x + w - 1, y, 1, h, bc)
  renderer.draw_text(font, t, x + pad, y + pad, style.text)
end

-- ---------------------------------------------------------------------------
-- 核心类打补丁（只对 assa 标记的节点/自有视图生效，不改 data\ 任何文件）
--   1) 锁定节点默认不显示页签（核心区规则），给 assa_tabs 标记的节点放行，
--      并把页签条高度计入锁定尺寸，保证“像素锁定 + 页签”同时成立。
-- ---------------------------------------------------------------------------
local orig_should_show_tabs = Node.should_show_tabs
function Node:should_show_tabs()
  if not self.assa_tabs then
    return orig_should_show_tabs(self)
  end
  local locked = self.locked
  self.locked = nil
  local ok = orig_should_show_tabs(self)
  self.locked = locked
  return ok
end

local orig_get_locked_size = Node.get_locked_size
function Node:get_locked_size()
  local sx, sy = orig_get_locked_size(self)
  if self.assa_tabs and self.type == "leaf" and self:should_show_tabs() then
    local _, _, _, th = self:get_tab_rect(1)
    if sy and th then sy = sy + th end
  end
  return sx, sy
end

--   1b) assa 页签（日志/变量）：不给关闭按钮，选中页签标题用强调色
local orig_draw_tab = Node.draw_tab
function Node:draw_tab(view, is_active, is_hovered, is_close_hovered, x, y, w, h, standalone)
  if self.assa_tabs then
    local saved = config.tab_close_button
    config.tab_close_button = false
    orig_draw_tab(self, view, is_active, is_hovered, is_close_hovered, x, y, w, h, standalone)
    config.tab_close_button = saved
  else
    orig_draw_tab(self, view, is_active, is_hovered, is_close_hovered, x, y, w, h, standalone)
  end
end

local orig_tab_hovered_update = Node.tab_hovered_update
function Node:tab_hovered_update(px, py)
  if self.assa_tabs then
    local saved = config.tab_close_button
    config.tab_close_button = false
    orig_tab_hovered_update(self, px, py)
    config.tab_close_button = saved
    self.hovered_close = 0
  else
    orig_tab_hovered_update(self, px, py)
  end
end

local orig_draw_tab_title = Node.draw_tab_title
function Node:draw_tab_title(view, font, is_active, is_hovered, x, y, w, h)
  local override = (self.assa_tabs and is_active) and style.accent or nil
  if not override then
    return orig_draw_tab_title(self, view, font, is_active, is_hovered, x, y, w, h)
  end
  local text = view and view:get_name() or ""
  local dots_width = font:get_width("…")
  local align = "center"
  if font:get_width(text) > w then
    align = "left"
    for i = 1, #text do
      local reduced = text:sub(1, #text - i)
      if font:get_width(reduced) + dots_width <= w then
        text = reduced .. "…"
        break
      end
    end
  end
  common.draw_text(font, override, text, align, x, y, w, h)
end

--   2) 四组独立缩放 + 持久化（user/font_scales.lua，重启原样恢复）：
--      G1 两树+解释+模式条 / G2 日志+变量 / G3 顶部两排+菜单 / G4 代码区
local SCALES_FILE = USERDIR .. PATHSEP .. "font_scales.lua"
local g1_font_scale, g2_font_scale, g3_font_scale, code_font_scale = 1.0, 1.0, 1.0, 1.0
do
  local ok, t = pcall(dofile, SCALES_FILE)
  if ok and type(t) == "table" then
    g1_font_scale = tonumber(t.g1) or g1_font_scale
    g2_font_scale = tonumber(t.g2) or g2_font_scale
    g3_font_scale = tonumber(t.g3) or g3_font_scale
    code_font_scale = tonumber(t.g4) or code_font_scale
  end
end

local function save_scales()
  local f = io.open(SCALES_FILE, "w")
  if not f then return end
  f:write(string.format(
    "-- ASSA editor font scales (auto-written). UTF-8, no BOM.\n"
    .. "return { g1 = %.2f, g2 = %.2f, g3 = %.2f, g4 = %.2f }\n",
    g1_font_scale, g2_font_scale, g3_font_scale, code_font_scale))
  f:close()
end

-- 布局尺寸持久化（user/layout_sizes.lua）：命令树宽 / 文件树宽 / 日志高 /
-- 模式条高。尺寸按逻辑单位（除以 SCALE）存盘，换 DPI 自适应。
-- （旧存档里的 explain 键按 key 读取时自然忽略，双向兼容）
local LAYOUT_FILE = USERDIR .. PATHSEP .. "layout_sizes.lua"
local saved_layout = nil
do
  local ok, t = pcall(dofile, LAYOUT_FILE)
  if ok and type(t) == "table" then saved_layout = t end
end
local layout_refs = nil -- build() 末尾填 { ctv, tv, log, mode }
local function save_layout()
  local r = layout_refs
  if r then
    local f = io.open(LAYOUT_FILE, "w")
    if f then
      f:write(string.format(
        "-- ASSA layout sizes (auto-written). UTF-8, no BOM.\n"
        .. "return { cmdtree = %.2f, filetree = %.2f, log = %.2f, mode = %.2f }\n",
        r.ctv.size.x / SCALE,
        (r.tv and (r.tv.target_size or r.tv.size.x) or 0) / SCALE,
        r.log.size.y / SCALE,
        (r.mode and r.mode.size.y or 0) / SCALE))
      f:close()
    end
  end
end

-- 菜色开关：勾=彩色按钮启用配色；不勾=全部暗色（工具栏4组/调试组/模式条）。
-- user/color_btn.lua 持久化，重启原样恢复。
local COLOR_BTN_FILE = USERDIR .. PATHSEP .. "color_btn.lua"
local color_btn_on = true
do
  local ok, t = pcall(dofile, COLOR_BTN_FILE)
  if ok and type(t) == "table" and t.on ~= nil then color_btn_on = not not t.on end
end
local function save_color_btn()
  local f = io.open(COLOR_BTN_FILE, "w")
  if f then
    f:write("-- ASSA color-buttons toggle (auto-written). UTF-8, no BOM.\n"
      .. "return { on = " .. tostring(color_btn_on) .. " }\n")
    f:close()
  end
end

-- 悬浮开关：开=代码区/指令树悬停提示正常显示；关=全部隐藏（工具栏"参考"左侧按钮）。
-- user/hover_btn.lua 持久化，重启原样恢复；经 config.assa_hover_enabled 供 assa_complete 查询。
local HOVER_BTN_FILE = USERDIR .. PATHSEP .. "hover_btn.lua"
local hover_btn_on = true
do
  local ok, t = pcall(dofile, HOVER_BTN_FILE)
  if ok and type(t) == "table" and t.on ~= nil then hover_btn_on = not not t.on end
end
local function save_hover_btn()
  local f = io.open(HOVER_BTN_FILE, "w")
  if f then
    f:write("-- ASSA hover-tooltip toggle (auto-written). UTF-8, no BOM.\n"
      .. "return { on = " .. tostring(hover_btn_on) .. " }\n")
    f:close()
  end
end
config.assa_hover_enabled = function() return hover_btn_on end

-- 字体随包分发（user\fonts\），不依赖本机用户字体目录——别人机器没装字体也能正常加载
local SARASA_TTF = USERDIR .. PATHSEP .. "fonts" .. PATHSEP .. "SarasaTermSC-Regular.ttf"
local FONTS = {}
local function make_font(s)
  local ok, f = pcall(renderer.font.load, SARASA_TTF, 15 * SCALE * s)
  return (ok and f) or style.font -- 字体缺席时退回正文字体，绝不让加载中断
end
FONTS.g1 = make_font(g1_font_scale)
FONTS.g2 = make_font(g2_font_scale)
FONTS.g2_scale = g2_font_scale -- G2 字号倍率：列宽等比缩放基准（1.0 时=默认列宽）
FONTS.g3 = make_font(g3_font_scale)
FONTS.g4 = make_font(code_font_scale)

-- 按钮字体 = 正文字体像素高再小 2（懒加载；正文字号变化后自动重建）
-- 注意 renderer.font.load 第二参是字号(em)，像素高 ≈ 字号×1.2，
-- 必须按“目标像素高”反推字号并逐档试调，否则字体反而变大。
local btn_font_cache, btn_font_h = nil, nil
local function btn_font()
  local h = style.font:get_height()
  if btn_font_cache and btn_font_h == h then return btn_font_cache end
  local target = math.max(6 * SCALE, h - 2 * SCALE)
  local size = math.max(5, math.floor(target * 15 / 18 + 0.5))
  local f, last
  for _ = 1, 8 do
    local ok, cand = pcall(renderer.font.load, SARASA_TTF, size)
    if not ok or not cand then break end
    last = cand
    if cand:get_height() <= target then f = cand break end
    if size <= 5 then break end
    size = size - 1
  end
  if not f then f = last end -- 压不下就用试出来的最小号
  do
    local fp = io.open(USERDIR .. PATHSEP .. "font_debug.txt", "a")
    if fp then
      fp:write(os.date("%H:%M:%S"), " btn_font style_h=", tostring(h),
        " target=", tostring(target),
        " fh=", tostring(f and f:get_height() or "nil"),
        " used=", tostring((f and f ~= style.font) and "btn80" or "fallback"), "\n")
      fp:close()
    end
  end
  btn_font_cache = f or style.font
  btn_font_h = h
  return btn_font_cache
end

-- 工具栏专用字体：只给第 2 排（新建文件…格式全文），比正文小 2 号。
-- 与调试排的 btn_font() 互不影响。
local tb_font_cache, tb_font_h = nil, nil
local function tb_font()
  local h = style.font:get_height()
  if tb_font_cache and tb_font_h == h then return tb_font_cache end
  local target = math.max(6 * SCALE, h - 2 * SCALE)
  local size = math.max(5, math.floor(target * 15 / 18 + 0.5))
  local f, last
  for _ = 1, 8 do
    local ok, cand = pcall(renderer.font.load, SARASA_TTF, size)
    if not ok or not cand then break end
    last = cand
    if cand:get_height() <= target then f = cand break end
    if size <= 5 then break end
    size = size - 1
  end
  if not f then f = last end
  tb_font_cache = f or style.font
  tb_font_h = h
  return tb_font_cache
end

local EMPTY_FONTS, EMPTY_FONTS_SCALE = nil, nil
local function empty_fonts()
  if not EMPTY_FONTS or EMPTY_FONTS_SCALE ~= g3_font_scale then
    local ok1, f1 = pcall(renderer.font.load, SARASA_TTF, 21 * SCALE * g3_font_scale)
    local ok2, f2 = pcall(renderer.font.load, SARASA_TTF, 31 * SCALE * g3_font_scale)
    EMPTY_FONTS = {
      font = (ok1 and f1) or style.font,
      big = (ok2 and f2) or style.big_font,
    }
    EMPTY_FONTS_SCALE = g3_font_scale
  end
  return EMPTY_FONTS
end

local ok_ev, EmptyView = pcall(require, "core.emptyview")
if ok_ev and type(EmptyView) == "table" and EmptyView.draw then
  function EmptyView:draw()
    self:draw_background(style.background)
    local fs = empty_fonts()
    local font, big = fs.font, fs.big
    local lines = {
      { t = "Luna 脚本编辑器 1.1.5", f = big, c = style.accent, gap = 11 },
      { t = "基于 Lite XL · 字体：等距更纱黑体", f = font, c = style.dim, gap = 28 },
      { t = "ctrl+shift+p   打开命令面板", f = font, c = style.dim, gap = 7 },
      { t = "ctrl+p   按文件名搜索文件", f = font, c = style.dim, gap = 7 },
      { t = "ctrl+s   保存文件      ctrl+f   查找", f = font, c = style.dim, gap = 7 },
      { t = "左侧命令树可浏览全部命令", f = font, c = style.dim, gap = 7 },
      { t = "右侧文件树可双击文件运行到Luna", f = font, c = style.dim, gap = 0 },
    }
    local total, maxw = 0, 0
    for _, l in ipairs(lines) do
      total = total + l.f:get_height() + l.gap * SCALE
      maxw = math.max(maxw, l.f:get_width(l.t))
    end
    local y = self.position.y + (self.size.y - total) / 2
    local cx = self.position.x + self.size.x / 2
    for _, l in ipairs(lines) do
      local w = l.f:get_width(l.t)
      renderer.draw_text(l.f, l.t, cx - w / 2, y, l.c)
      y = y + l.f:get_height() + l.gap * SCALE
    end
  end
end

--   3) 工具栏按钮：圆角 + 中文文字（像 editer 的按钮）
local function draw_round_rect(x, y, w, h, r, color)
  r = math.floor(math.min(r, w / 2, h / 2))
  if r < 1 then
    renderer.draw_rect(x, y, w, h, color)
    return
  end
  renderer.draw_rect(x + r, y, w - 2 * r, h, color)
  renderer.draw_rect(x, y + r, w, h - 2 * r, color)
  for i = 0, r - 1 do
    local dy = r - i - 0.5
    local inset = math.floor(r - math.sqrt(math.max(r * r - dy * dy, 0)) + 0.5)
    renderer.draw_rect(x + inset, y + i, w - 2 * inset, 1, color)
    renderer.draw_rect(x + inset, y + h - 1 - i, w - 2 * inset, 1, color)
  end
end

local ok_tb, TBView = pcall(require, "plugins.toolbarview")
if ok_tb and type(TBView) == "table" and TBView.draw then
  -- 工具栏分组配色：组内同色，四组互不相同（蓝 / 深灰 / 玫红 / 橙）
  local TB_COLORS = {
    -- 文件组：蓝
    ["core:new-doc"]     = { bg = { 58, 110, 165, 255 }, fg = { 240, 248, 255, 255 }, bd = { 130, 180, 230, 255 } },
    ["core:open-file"]   = { bg = { 58, 110, 165, 255 }, fg = { 240, 248, 255, 255 }, bd = { 130, 180, 230, 255 } },
    ["doc:save"]         = { bg = { 58, 110, 165, 255 }, fg = { 240, 248, 255, 255 }, bd = { 130, 180, 230, 255 } },
    ["core:find-file"]   = { bg = { 58, 110, 165, 255 }, fg = { 240, 248, 255, 255 }, bd = { 130, 180, 230, 255 } },
    -- 命令组：青
    ["core:find-command"]     = { bg = { 30, 105, 110, 255 }, fg = { 228, 250, 252, 255 }, bd = { 80, 175, 180, 255 } },
    ["core:open-user-module"] = { bg = { 30, 105, 110, 255 }, fg = { 228, 250, 252, 255 }, bd = { 80, 175, 180, 255 } },
    ["assa:reload-script"]    = { bg = { 30, 105, 110, 255 }, fg = { 228, 250, 252, 255 }, bd = { 80, 175, 180, 255 } },
    -- 加密组：玫红
    ["assa:encrypt"] = { bg = { 150, 45, 90, 255 }, fg = { 255, 235, 243, 255 }, bd = { 220, 110, 155, 255 } },
    ["assa:decrypt"] = { bg = { 150, 45, 90, 255 }, fg = { 255, 235, 243, 255 }, bd = { 220, 110, 155, 255 } },
    -- 格式化：橙
    ["code:format"]  = { bg = { 205, 110, 25, 255 }, fg = { 255, 244, 230, 255 }, bd = { 255, 165, 80, 255 } },
    -- 折叠组：绿（独立色相，区别于前四组蓝/青/玫红/橙；同样受菜色开关控制）
    ["assa:fold-toggle-all"] = { bg = { 42, 128, 74, 255 }, fg = { 240, 255, 244, 255 }, bd = { 110, 205, 145, 255 } },
  }

  -- 第 2 排工具栏按钮：悬停出说明（原生只记录 hovered_item，这里补 tooltip）
  local raw_tbmm = TBView.on_mouse_moved
  function TBView:on_mouse_moved(px, py, ...)
    raw_tbmm(self, px, py, ...)
    local item = self.hovered_item
    set_tip("tb", item and tip_of(item.command, BTN_TIPS[item.command]) or nil, px, py)
  end

  function TBView:draw()
    if not self.visible then return end
    self:draw_background(style.background2)
    local font = self.toolbar_font
    for item, x, y, w, h in self:each_item() do
      local valid = command.is_valid(item.command)
      local hovered = (item == self.hovered_item)
      local px, py = 6 * SCALE, 3 * SCALE
      local rx, ry, rw, rh = x - px, y - py, w + px * 2, h + py * 2
      local rad = 4 * SCALE
      local pal = valid and color_btn_on and TB_COLORS[item.command] or nil
      if pal then
        -- 分组配色：色底 + 色边，悬停描白边；命令无效时退回灰色禁用态
        draw_round_rect(rx - 1, ry - 1, rw + 2, rh + 2, rad + 1,
          hovered and style.text or pal.bd)
        draw_round_rect(rx, ry, rw, rh, rad, pal.bg)
      elseif hovered and valid then
        draw_round_rect(rx, ry, rw, rh, rad, style.selection)
      else
        draw_round_rect(rx - 1, ry - 1, rw + 2, rh + 2, rad + 1, style.line)
        draw_round_rect(rx, ry, rw, rh, rad, style.background3)
      end
      -- 折叠单按钮：文字按当前文档折叠状态实时取（有折→展开全文，无折→折叠全文），
      -- 恢复读档/手动三角/点按钮三种来源自动同步；两词等宽（4 汉字）布局不抖
      local sym = item.symbol
      if item.command == "assa:fold-toggle-all" then
        local dv = core.active_view
        local any = false
        if dv and dv.doc and config.assa_any_collapsed then
          local okv, v = pcall(config.assa_any_collapsed, dv.doc)
          any = okv and not not v
        end
        sym = any and "展开" or "折叠"
        item.symbol = sym
      end
      local color = pal and pal.fg or (valid and style.text or style.dim)
      local tw = font:get_width(sym)
      renderer.draw_text(font, sym, x + (w - tw) / 2, y, color)
    end
  end

  -- 紧凑按钮间距：每个按钮之间留 1 个中文字的空隙（加上两侧 6px 圆角留边）
  function TBView:each_item()
    local icon_h, icon_w = self.toolbar_font:get_height(), self:get_icon_width()
    local toolbar_spacing = self.toolbar_font:get_width("字") + 12 * SCALE
    local ox, oy = self:get_content_offset()
    local index = 0
    local iter = function()
      index = index + 1
      if index <= #self.toolbar_commands then
        local dx = style.padding.x + (icon_w + toolbar_spacing) * (index - 1)
        local dy = style.padding.y
        if dx + icon_w > self.size.x then return end
        return self.toolbar_commands[index], ox + dx, oy + dy, icon_w, icon_h
      end
    end
    return iter
  end
end

-- ---------------------------------------------------------------------------
-- 工具：状态栏提示（带 pcall，状态栏实现差异不影响功能）
-- ---------------------------------------------------------------------------
local function status_info(msg)
  pcall(core.status_view.show_message, core.status_view, "i", style.text, msg)
end

-- 字号调试追加日志：user/font_debug.txt（与 zz_font_probe 同一文件）。
-- strict.lua 禁止未声明全局，此前只有调用没有定义，导致插件加载即崩。
-- 必须声明在 bump_font / rebuild_fonts 之前才能被当 upvalue 捕获。
local function flog(msg)
  local path = USERDIR .. PATHSEP .. "font_debug.txt"
  local ok, err = pcall(function()
    local f = io.open(path, "r")
    if f then
      local size = f:seek("end")
      f:close()
      if size > 128 * 1024 then os.remove(path) end -- 超限重开，防无限膨胀
    end
    local g = io.open(path, "a")
    if g then
      g:write(os.date("%H:%M:%S"), " ", tostring(msg), "\n")
      g:close()
    end
  end)
  return ok, err
end

-- 前置声明：实现体在文件后部（命令在点击时才执行，但编译期必须可见）
local crypto_op       -- 加解密后端（user/crypto.ps1，PBKDF2 600k 由 .NET 算）
local theme_apply     -- 切换主题
local open_about      -- 打开"关于"说明页
local open_version    -- 版本号说明页（版本一行 + 功能简介）
local rebuild_fonts   -- 字号重建（G1 树/G2 日志/G3 顶栏/G4 代码）
local mode_strip_view -- 模式条视图（G1 高度随字号）
local toolbar_view_ref -- 顶部工具栏实例（Ctrl+滚轮分组判定用）
local last_mx, last_my = -1000, -1000 -- 最近一次鼠标位置（滚轮分组判定用）
local script_mode = "lua"
local switch_mode, apply_dataset -- lua/asc 切换：指令树数据 + 目录树指向
local cmdtree_view    -- build() 里赋值，供 switch_mode 重置行缓存
local logpanel_views  -- { 日志, 变量 }，build() 里赋值，面板开关用

-- ---------------------------------------------------------------------------
-- 面板开关：指令(左命令树) / 文件(右文件树) / 日志(底部日志+变量组)
--   隐藏 = 节点 views 换本地哑壳（0 尺寸 → locked 节点宽/高归 0，面板与
--   分隔线一并消失，布局结构与拖拽尺寸保留）；恢复 = 隐藏前快照放回。
--   user/panels.lua 持久化，重启按状态恢复。
-- ---------------------------------------------------------------------------
local PANELS_FILE = USERDIR .. PATHSEP .. "panels.lua"
local panels_on = { cmdtree = true, filetree = true, log = true }
do
  local ok, t = pcall(dofile, PANELS_FILE)
  if ok and type(t) == "table" then
    panels_on.cmdtree = t.cmdtree ~= false
    panels_on.filetree = t.filetree ~= false
    panels_on.log = t.log ~= false
  end
end
local function save_panels()
  local f = io.open(PANELS_FILE, "w")
  if f then
    f:write("-- ASSA panels visibility (auto-written). UTF-8, no BOM.\n"
      .. "return { cmdtree = " .. tostring(panels_on.cmdtree)
      .. ", filetree = " .. tostring(panels_on.filetree)
      .. ", log = " .. tostring(panels_on.log) .. " }\n")
    f:close()
  end
end

-- 隐藏态哑壳：0 尺寸、什么都不画（官方 EmptyView 会画欢迎文字，不能用）
local HiddenView = View:extend()
function HiddenView:__tostring() return "HiddenView" end
function HiddenView:get_name() return "" end
function HiddenView:draw() end

-- 工具栏右端开关组（从左到右：行显 指令 文件 日志；cmd=点击执行的命令）
-- "行显"不是面板开关：它控制"暂停时在当前行行尾显示本行变量和值"，
-- 状态存在 core.assa_inline_vars（assa_luna 的开关，priority 210 后加载）。
local panels = {
  { kind = "inline",   label = "行显", desc = "行内变量",
    cmd = "assa:toggle-inline-vars" },
  { kind = "cmdtree",  label = "指令", desc = "指令树",   cmd = "assa:panel-cmdtree" },
  { kind = "filetree", label = "文件", desc = "文件树",   cmd = "assa:panel-filetree" },
  { kind = "log",      label = "日志", desc = "日志/变量", cmd = "assa:panel-log" },
}
-- 开关态取值："行显"读 assa_luna 的开关，其余读面板显隐
local function panel_switch_on(p)
  if p.kind == "inline" then return core.assa_inline_vars and true or false end
  return panels_on[p.kind]
end
local panels_hidden = {} -- kind -> { views = {..}, active = v }（隐藏前快照）

local function panel_view(kind)
  if kind == "cmdtree" then return cmdtree_view end
  if kind == "filetree" then
    local ok, tvmod = pcall(require, "plugins.treeview")
    return ok and tvmod or nil
  end
  return logpanel_views and logpanel_views[1]
end

local function panel_apply(kind, show)
  if kind == "inline" then return true end -- "行显"不是面板开关（不藏任何视图）
  if show then
    local snap = panels_hidden[kind]
    if not snap then return true end
    local node = snap.node
    panels_hidden[kind] = nil
    if not node then return false end
    node.views = {}
    for _, pv in ipairs(snap.views) do node.views[#node.views + 1] = pv end
    node:set_active_view(snap.active or node.views[1])
    if kind == "log" then node.assa_tabs = true end
  else
    if panels_hidden[kind] then return true end
    local v = panel_view(kind)
    if not v then return false end
    -- 隐藏时视图还在节点树里，才能按视图找到节点；节点引用要存进快照，
    -- 恢复时视图已摘下（不在树里），不能再按视图找
    local node = core.root_view.root_node:get_node_for_view(v)
    if not node or node.type ~= "leaf" then return false end
    panels_hidden[kind] = { views = node.views, active = node.active_view,
      node = node }
    local hv = HiddenView()
    node.views = { hv }
    node:set_active_view(hv)
    if kind == "log" then node.assa_tabs = nil end
  end
  core.redraw = true
  return true
end

local function panel_toggle(kind, desc)
  panels_on[kind] = not panels_on[kind]
  if panel_apply(kind, panels_on[kind]) then
    save_panels()
    status_info(desc .. (panels_on[kind] and "：显示" or "：隐藏"))
  else
    panels_on[kind] = not panels_on[kind] -- 应用失败回滚状态
    status_info(desc .. "：面板未就位，无法切换")
  end
  core.redraw = true
end

-- ---------------------------------------------------------------------------
-- ASSA 占位命令（先让菜单/按钮/命令树全部可点，接入 luna 后替换实现体）
-- ---------------------------------------------------------------------------
local assa_tree_crypto_op -- 前向声明：文件树右键加解密实现体在文件后部(crypto_op 之后)
command.add(nil, {
  ["assa:run-script"] = function() status_info("运行脚本 —— 对接 luna 后生效") end,
  ["assa:stop-script"] = function() status_info("停止运行 —— 对接 luna 后生效") end,
  ["assa:reload-script"] = function() status_info("重新加载脚本 —— 对接 luna 后生效") end,
  ["assa:toggle-breakpoint"] = function() status_info("断点：点击行号槽红点切换（调试联动接入后生效）") end,
  ["assa:step-over"] = function() status_info("单步执行 —— 对接 luna 调试后生效") end,
  ["assa:show-locals"] = function() status_info("变量查看 —— 调试功能接入后生效") end,
  -- 调试按钮组（菜单条右侧）
  ["assa:debug-start"] = function() status_info("开始 —— 对接 luna 调试后生效") end,
  ["assa:pause"] = function() status_info("暂停 —— 对接 luna 调试后生效") end,
  ["assa:step-in"] = function() status_info("步入 —— 对接 luna 调试后生效") end,
  ["assa:step-out"] = function() status_info("步出 —— 对接 luna 调试后生效") end,
  -- 主题 / 关于 / 加解密（编辑器本地功能）
  ["assa:theme-dark"] = function() theme_apply("vscode-dark") end,
  ["assa:theme-light"] = function() theme_apply("oxocarbon-light") end,
  ["assa:theme-toggle"] = function()
    local cur = "vscode-dark"
    local ok, st = pcall(require, "plugins.settings")
    if ok and st and st.config and st.config.theme then cur = st.config.theme end
    theme_apply(cur == "vscode-dark" and "oxocarbon-light" or "vscode-dark")
  end,
  ["assa:open-about"] = function() flog("menu: open-about clicked") open_about() end,
  -- 菜色开关：彩色按钮配色启/停（菜单条最右按钮；user/color_btn.lua 持久化）
  ["assa:color-btn-toggle"] = function()
    color_btn_on = not color_btn_on
    save_color_btn()
    core.redraw = true
    status_info(color_btn_on and "菜色：开 —— 按钮彩色" or "菜色：关 —— 按钮暗色")
  end,
  -- 悬浮开关：代码区/指令树悬停提示启停（"参考"左侧按钮；user/hover_btn.lua 持久化）
  ["assa:hover-toggle"] = function()
    hover_btn_on = not hover_btn_on
    save_hover_btn()
    core.redraw = true
    status_info(hover_btn_on and "悬浮：开 —— 悬停提示正常显示"
      or "悬浮：关 —— 悬停提示全部隐藏")
  end,
  -- 三面板开关（工具栏右端）：指令(左命令树)/文件(右文件树)/日志(底部组)显隐
  ["assa:panel-cmdtree"] = function() panel_toggle("cmdtree", "指令树") end,
  ["assa:panel-filetree"] = function() panel_toggle("filetree", "文件树") end,
  ["assa:panel-log"] = function() panel_toggle("log", "日志/变量") end,
  -- 无边框标题栏：标题栏由编辑器自绘（随主题明暗）；Win10 无法改系统标题栏颜色，
  -- 这是让"暗主题=暗标题栏、亮主题=亮标题栏"的唯一可靠途径
  ["assa:borderless-toggle"] = function()
    config.borderless = not config.borderless
    core.configure_borderless_window()
    core.redraw = true
    status_info(config.borderless
      and "无边框标题栏：开 —— 标题栏随主题明暗"
      or "无边框标题栏：关 —— 用系统标题栏")
  end,
  ["assa:show-version"] = function()
    flog("menu: show-version clicked")
    open_version()
  end,
  ["assa:encrypt"] = function() crypto_op("enc") end,
  ["assa:decrypt"] = function() crypto_op("dec") end,
  -- 文件树右键加解密：已打开走文档通道, 未打开走磁盘通道(直改文件)
  ["assa:tree-encrypt"] = function() assa_tree_crypto_op("enc") end,
  ["assa:tree-decrypt"] = function() assa_tree_crypto_op("dec") end,
  -- 折叠单按钮（工具栏最右）：按当前文档状态翻转——有折→全展（踢出记录），
  -- 无折→全折（记入记录）。只有此按钮触发才写 user/fold_state.lua，
  -- 手动三角折叠/展开=临时操作不记录（2026-10-16 拍板）
  ["assa:fold-toggle-all"] = function()
    local dv = core.active_view
    local any = false
    if dv and dv.doc and config.assa_any_collapsed then
      local ok, v = pcall(config.assa_any_collapsed, dv.doc)
      if ok then any = not not v end
    end
    local target = any and "fold:expand-all" or "fold:collapse-all"
    if not command.is_valid(target) then
      status_info("折叠功能不可用（code_fold 未加载）")
      return
    end
    command.perform(target)
    if dv and dv.doc and config.assa_fold_record then
      pcall(config.assa_fold_record, dv.doc)
    end
    core.redraw = true
  end,
})

-- ---------------------------------------------------------------------------
-- 四组字号缩放（各自持久化）：
--   G1 两树+解释+模式条   ctrl+alt + = / - / 0
--   G2 日志/变量          ctrl+alt+shift + = / - / 0
--   G3 顶部两排+菜单      ctrl+alt + m / n / b
--   G4 代码区             ctrl + = / - / 0
-- ---------------------------------------------------------------------------
local FONT_GROUP_NAMES = {
  [1] = "树/解释/模式条",
  [2] = "日志/变量",
  [3] = "顶部按钮/菜单",
  [4] = "代码区",
}

local function bump_font(group, delta, reset)
  local function clamp(v)
    return math.min(math.max(v, 0.5), 3.0)
  end
  if group == 1 then
    g1_font_scale = reset and 1.0 or clamp(g1_font_scale + delta)
  elseif group == 2 then
    g2_font_scale = reset and 1.0 or clamp(g2_font_scale + delta)
  elseif group == 3 then
    g3_font_scale = reset and 1.0 or clamp(g3_font_scale + delta)
  else
    code_font_scale = reset and 1.0 or clamp(code_font_scale + delta)
  end
  rebuild_fonts()
  local s = (group == 1 and g1_font_scale) or (group == 2 and g2_font_scale)
    or (group == 3 and g3_font_scale) or code_font_scale
  status_info(string.format("%s字号：×%.1f（已记住）", FONT_GROUP_NAMES[group], s))
  flog(string.format("bump g=%d scale=%.2f", group, s))
end

command.add(nil, {
  ["assa:font-g1-inc"] = function() bump_font(1, 0.1) end,
  ["assa:font-g1-dec"] = function() bump_font(1, -0.1) end,
  ["assa:font-g1-reset"] = function() bump_font(1, 0, true) end,
  ["assa:font-g2-inc"] = function() bump_font(2, 0.1) end,
  ["assa:font-g2-dec"] = function() bump_font(2, -0.1) end,
  ["assa:font-g2-reset"] = function() bump_font(2, 0, true) end,
  ["assa:font-g3-inc"] = function() bump_font(3, 0.1) end,
  ["assa:font-g3-dec"] = function() bump_font(3, -0.1) end,
  ["assa:font-g3-reset"] = function() bump_font(3, 0, true) end,
  ["assa:font-code-inc"] = function() bump_font(4, 0.1) end,
  ["assa:font-code-dec"] = function() bump_font(4, -0.1) end,
  ["assa:font-code-reset"] = function() bump_font(4, 0, true) end,
})
keymap.add {
  ["ctrl+alt+="] = "assa:font-g1-inc",
  ["ctrl+alt+-"] = "assa:font-g1-dec",
  ["ctrl+alt+0"] = "assa:font-g1-reset",
  ["ctrl+alt+shift+="] = "assa:font-g2-inc",
  ["ctrl+alt+shift+-"] = "assa:font-g2-dec",
  ["ctrl+alt+shift+0"] = "assa:font-g2-reset",
  ["ctrl+alt+m"] = "assa:font-g3-inc",
  ["ctrl+alt+n"] = "assa:font-g3-dec",
  ["ctrl+alt+b"] = "assa:font-g3-reset",
  ["ctrl+="] = "assa:font-code-inc",
  ["ctrl+-"] = "assa:font-code-dec",
  ["ctrl+0"] = "assa:font-code-reset",
}

-- ---------------------------------------------------------------------------
-- 树过滤框输入：退格/ESC 走 keymap（这版核心不回调 View:on_key_pressed；
-- IME 拼字期间核心会忽略 keypressed，上屏文本走 on_text_input，互不打架）
-- ---------------------------------------------------------------------------
local function filter_utf8_backspace(s)
  if s == "" then return s end
  local ok, res = pcall(function()
    local i = utf8.offset(s, -1)
    return i and s:sub(1, i - 1) or s:sub(1, #s - 1)
  end)
  return (ok and res) or s:sub(1, #s - 1)
end

keymap.add {
  ["backspace"] = function()
    local av = core.active_view
    if av and type(av.set_filter) == "function" and av.filter_focus then
      av:set_filter(filter_utf8_backspace(av.filter or ""))
      return true
    end
    return false
  end,
  ["esc"] = function()
    local av = core.active_view
    if av and type(av.set_filter) == "function" and av.filter_focus then
      if av.filter ~= "" then
        av:set_filter("")
      else
        av.filter_focus = false
        core.redraw = true
      end
      return true
    end
    return false
  end,
}

-- ---------------------------------------------------------------------------
-- 主题全启用：自动扫描 data/colors 下全部主题（文件名即主题名），55 套全可切；
-- 每套同时注册成命令（命令面板 Ctrl+Shift+P 可直接搜）；菜单按页显示（18 条/页）
-- ---------------------------------------------------------------------------
local THEME_NAMES = (function()
  local t = {}
  for _, fn in ipairs(system.list_dir(DATADIR .. PATHSEP .. "colors") or {}) do
    local n = fn:match("^(.+)%.lua$")
    if n then t[#t + 1] = n end
  end
  table.sort(t)
  return t
end)()

local THEME_PER_PAGE = 18
local THEME_PAGE = 1
local CURRENT_THEME       -- theme_apply 里记录；菜单据此打 ✓
local theme_items = {}    -- "主题"菜单项表（注册时是同一张表，翻页原地重写）

local function current_theme_name()
  if CURRENT_THEME then return CURRENT_THEME end
  local ok, st = pcall(require, "plugins.settings")
  if ok and st and st.config and st.config.theme then return st.config.theme end
  return ""
end

-- 前置声明：theme_apply（文件后部）切换成功后调用刷新打勾状态
local refresh_theme_menu

refresh_theme_menu = function()
  local items = theme_items
  for i = #items, 1, -1 do items[i] = nil end
  local total = #THEME_NAMES
  local pages = math.max(1, math.ceil(total / THEME_PER_PAGE))
  if THEME_PAGE > pages then THEME_PAGE = 1
  elseif THEME_PAGE < 1 then THEME_PAGE = pages end
  items[#items + 1] = { text = "暗色 (VSCode)", command = "assa:theme-dark" }
  items[#items + 1] = { text = "亮色 (oxocarbon)", command = "assa:theme-light" }
  items[#items + 1] = { text = "高比 (focus)", command = "assa:theme-set:focus" }
  items[#items + 1] = { text = "护眼 (flexoki_light)", command = "assa:theme-set:flexoki_light" }
  if pages > 1 then
    items[#items + 1] = {
      text = ("◀ 上一页 (%d/%d)"):format(THEME_PAGE, pages),
      command = "assa:theme-prev-page",
    }
    items[#items + 1] = { text = "下一页 ▶", command = "assa:theme-next-page" }
  end
  local s = (THEME_PAGE - 1) * THEME_PER_PAGE + 1
  local e = math.min(total, s + THEME_PER_PAGE - 1)
  local cur = current_theme_name()
  for i = s, e do
    local n = THEME_NAMES[i]
    items[#items + 1] = {
      text = (n == cur and "✓ " or "") .. n,
      command = "assa:theme-set:" .. n,
    }
  end
  -- ContextMenu:show 用注册时缓存的 items.width，这里按当前字号重算
  local w = 0
  for _, it in ipairs(items) do
    local tw = style.font:get_width(it.text)
    if it.info then tw = tw + style.padding.x + style.font:get_width(it.info) end
    if tw > w then w = tw end
  end
  items.width = w + style.padding.x * 2
  items.height = (style.font:get_height() + style.padding.y) * #items
  core.redraw = true
end

-- 每套主题一个命令：菜单点击 / 命令面板搜索都走它
for _, tname in ipairs(THEME_NAMES) do
  local n = tname
  command.add(nil, { ["assa:theme-set:" .. n] = function() theme_apply(n) end })
end
command.add(nil, {
  ["assa:theme-prev-page"] = function() THEME_PAGE = THEME_PAGE - 1 refresh_theme_menu() end,
  ["assa:theme-next-page"] = function() THEME_PAGE = THEME_PAGE + 1 refresh_theme_menu() end,
})
refresh_theme_menu()

-- 调试：把扫描结果写盘验证（user\theme_debug.txt，验证后可删）
do
  local f = io.open(USERDIR .. PATHSEP .. "theme_debug.txt", "wb")
  if f then
    f:write(("共 %d 套主题，菜单首层 %d 条\n"):format(#THEME_NAMES, #theme_items))
    f:write(table.concat(THEME_NAMES, ", ") .. "\n")
    f:close()
  end
end

-- ---------------------------------------------------------------------------
-- 顶部菜单条数据（菜单项显示快捷键为自动附加；命令未注册/不满足条件时自动隐藏）
-- ---------------------------------------------------------------------------
local menus = {
  { label = "文件", items = {
    { text = "新建文件", command = "core:new-doc" },
    { text = "打开文件", command = "core:open-file" },
    { text = "保存", command = "doc:save" },
    { text = "另存为", command = "doc:save-as" },
    ContextMenu.DIVIDER,
    { text = "打开日志", command = "core:open-log" },
    { text = "用户配置", command = "core:open-user-module" },
    ContextMenu.DIVIDER,
    { text = "退出", command = "core:quit" },
  }},
  { label = "编辑", items = {
    { text = "撤销", command = "doc:undo" },
    { text = "重做", command = "doc:redo" },
    ContextMenu.DIVIDER,
    { text = "剪切", command = "doc:cut" },
    { text = "复制", command = "doc:copy" },
    { text = "粘贴", command = "doc:paste" },
    ContextMenu.DIVIDER,
    { text = "查找", command = "find-replace:find" },
    { text = "替换", command = "find-replace:replace" },
    ContextMenu.DIVIDER,
    { text = "命令面板", command = "core:find-command" },
    { text = "按文件名搜索", command = "core:find-file" },
  }},
  { label = "查看", items = {
    { text = "放大", command = "scale:increase" },
    { text = "缩小", command = "scale:decrease" },
    { text = "字号重置", command = "scale:reset" },
    ContextMenu.DIVIDER,
    { text = "全屏", command = "core:toggle-fullscreen" },
    { text = "无边框标题栏", command = "assa:borderless-toggle" },
    { text = "缩进参考线", command = "guides:toggle" },
    { text = "日志面板", command = "core:open-log" },
  }},
  { label = "脚本", items = {
    { text = "运行脚本", command = "assa:run-script" },
    { text = "停止运行", command = "assa:stop-script" },
    { text = "重新加载", command = "assa:reload-script" },
    { text = "查询 luna 状态", command = "assa:luna-status" },
    ContextMenu.DIVIDER,
    { text = "转换编码…", command = "doc:change-encoding" },
    { text = "按编码重新载入…", command = "doc:reload-with-encoding" },
  }},
  { label = "调试", items = {
    { text = "切换断点", command = "assa:toggle-breakpoint" },
    { text = "单步执行", command = "assa:step-over" },
    { text = "变量查看", command = "assa:show-locals" },
  }},
  { label = "主题", items = theme_items },
  { label = "关于", items = {
    { text = "说明", command = "assa:open-about" },
    { text = "版本", command = "assa:show-version" },
  }},
}

local menubar_view -- 在 build() 里创建
local menubar_menu = ContextMenu()
for k, m in ipairs(menus) do
  menubar_menu:register(function()
    return menubar_view ~= nil and menubar_view.open_idx == k
  end, m.items)
end

-- ---------------------------------------------------------------------------
-- RootView 事件挂钩：下拉打开期间接管点击/悬停/动画
-- ---------------------------------------------------------------------------
-- 菜单条右侧的调试按钮组（与菜单标签同一行，隔一段距离；各配前景色）
local DEBUG_BTNS = {
  -- 钮1 = 调试总开关（文字/配色由 assa_luna 的 sync_debug_btns 按开关态改写）
  { t = "调试·关", c = "assa:debug-start", col = nil },
  -- 钮2 = 运行⇄暂停（原"暂停"钮）：无会话点它=启动调试运行，会话中=暂停/继续
  { t = "运行", c = "assa:pause",
    col = { bg = { 146, 110, 30, 255 }, fg = { 255, 246, 225, 255 }, bd = { 210, 165, 70, 255 } } },
  { t = "单步", c = "assa:step-over",
    col = { bg = { 36, 86, 156, 255 }, fg = { 232, 242, 255, 255 }, bd = { 96, 148, 226, 255 } } },
  { t = "步入", c = "assa:step-in",
    col = { bg = { 116, 74, 156, 255 }, fg = { 246, 236, 255, 255 }, bd = { 176, 128, 224, 255 } } },
  { t = "步出", c = "assa:step-out",
    col = { bg = { 30, 105, 110, 255 }, fg = { 228, 250, 252, 255 }, bd = { 80, 175, 180, 255 } } },
  { t = "停止", c = "assa:stop-script",
    col = { bg = { 152, 50, 46, 255 }, fg = { 255, 236, 234, 255 }, bd = { 212, 104, 94, 255 } } },
}
core.assa_debug_btns = DEBUG_BTNS -- assa_luna 调试状态机（priority 210）改写文字/配色

local function install_menu_hooks()
  if RootView.__assa_menu then return end
  RootView.__assa_menu = true

  local orig_press = RootView.on_view_mouse_pressed
  local orig_root_press = RootView.on_mouse_pressed
  local orig_move = RootView.on_mouse_moved
  local orig_update = RootView.update

  -- 下拉打开期间，在 RootView:on_mouse_pressed 最前面拦截：
  -- stock 路由先判"分隔条/标签栏/滚动按钮"，而下拉面板是 defer_draw 画在最上层的，
  -- 物理位置却压在这些控件之上 → 面板内点击会被它们截胡（表现为"点不中"）。
  -- 按 调试按钮 → 菜单标签 → 下拉条目 优先处理；其余吞掉并收起。
  function RootView:on_mouse_pressed(button, x, y, clicks)
    local v = menubar_view
    if v and v.open_idx then
      do -- 探针：记录下拉打开期间的点击与命中判定（排“点不中”用）
        local mm2 = menubar_menu
        local it = mm2.items and mm2.items[mm2.selected]
        flog(("menu-press xy=%.0f,%.0f label=%s dbg=%s sel=%s pos=%.0f,%.0f panel=%sx%s animh=%.1f"):format(
          x, y, tostring(v:label_at(x, y)), tostring(v:debug_at(x, y)),
          it and (it.text or "DIV") or "nil",
          mm2.position.x, mm2.position.y,
          tostring(mm2.items and mm2.items.width or -1),
          tostring(mm2.items and mm2.items.height or -1),
          mm2.height or -1))
      end
      local d = v:debug_at(x, y)
      if d then
        v:close_menu()
        command.perform(DEBUG_BTNS[d].c)
        return true
      end
      local i = v:label_at(x, y)
      if i then
        if i == v.open_idx then
          v:close_menu()
          v.hover_block = true -- 手动点关：鼠标还停在该标签上，别被悬停计时重开
        else
          v:open_menu(i)
        end
        return true
      end
      if menubar_menu:on_mouse_pressed(button, x, y, clicks) then
        v.open_idx = nil
        core.redraw = true
        return true
      end
      v:close_menu() -- 面板外点击：收起并吞掉（不透给下层，防误触）
      return true
    end
    return orig_root_press(self, button, x, y, clicks)
  end

  function RootView.on_view_mouse_pressed(button, x, y, clicks)
    return orig_press(button, x, y, clicks)
  end

  function RootView:on_mouse_moved(x, y, dx, dy)
    last_mx, last_my = x, y
    local v = menubar_view
    if v and v.open_idx then
      -- 注意：stock ContextMenu:on_mouse_moved 只要下拉开着就无条件 return true，
      -- 不能直接用它判“在不在下拉里”（会吞掉移动事件，跨菜单切换/自动收回全失效）。
      local mm = menubar_menu
      if mm.show_context_menu and mm.items then
        local mx, my = mm.position.x, mm.position.y
        local mw, mh = mm.items.width, mm.items.height
        if x > mx and x <= mx + mw and y > my and y <= my + mh then
          v.leave_t = nil -- 回到面板内：取消“离开计时”
          mm:on_mouse_moved(x, y) -- 更新条目悬停高亮
          return true             -- 下拉区域内：事件归下拉
        end
        flog(("menu-move OUT xy=%.0f,%.0f panel=%.0f,%.0f %sx%s"):format(x, y, mx, my, mw, mh))
      end
      -- 下拉区外：压在菜单标签上 → 放行跨菜单切换；离开面板+标签 → 计时收回
      -- （宽限 0.45s：鼠标划过空隙/小幅越界不再立刻收起，回来即取消计时）
      if not v:label_at(x, y) then
        if not v.leave_t then v.leave_t = system.get_time() end
      else
        v.leave_t = nil
      end
    end
    return orig_move(self, x, y, dx, dy)
  end

  function RootView:update(...)
    orig_update(self, ...)
    menubar_menu:update()
    -- 离开宽限到期 → 收回（帧驱动，鼠标停着不动也会收）
    local v = menubar_view
    if v and v.open_idx and v.leave_t and system.get_time() - v.leave_t > 0.45 then
      v:close_menu()
    end
  end
end

install_menu_hooks()

-- ---------------------------------------------------------------------------
-- 查找/替换栏（editer 风格：常驻代码区上方，收起时高度0）
--   Ctrl+F / 菜单"查找" → 打开并聚焦；Ctrl+H → 打开并聚焦替换行
--   输入即搜（选区即高亮，与核心实现一致）；Enter 下一个 / Shift 反向由
--   按钮承担；Esc 关闭并把焦点还给编辑器。搜索复用 core.doc.search。
-- ---------------------------------------------------------------------------
local search = require "core.doc.search"
local DocView = require "core.docview"

local findbar_node, findbar_view

local FindBarView = View:extend()

function FindBarView:get_name() return "查找" end

function FindBarView:new()
  FindBarView.super.new(self)
  self.scrollable = false
  self.size.y = 0
  self.target_h = 0
  self.opened = false
  self.find_text = ""
  self.repl_text = ""
  self.focus = 1
  self.hover = nil
  self.dv0 = nil
  self.sel0 = nil
end

function FindBarView:update()
  self:move_towards(self.size, "y", self.target_h)
  FindBarView.super.update(self)
end

function FindBarView:set_target_size(axis, value)
  if axis == "y" then
    self.target_h = math.floor(value)
    self.size.y = self.target_h
  end
  return true
end

local function bar_row_h()
  return style.font:get_height() + 8 * SCALE
end

function FindBarView:get_rects()
  local font = style.font
  local pad = 8 * SCALE
  local gap = 5 * SCALE
  local rh = bar_row_h()
  local x0 = self.position.x + pad
  local w = self.size.x - pad * 2
  local function btn(label, x, y)
    return { label = label, x = x, y = y, w = font:get_width(label) + 14 * SCALE, h = rh }
  end
  local r = {}
  -- 第一行：[查找输入] [上一个] [下一个] [关闭]
  local y1 = self.position.y + gap
  r.close = btn("关闭", x0 + w - (font:get_width("关闭") + 14 * SCALE), y1)
  r.next = btn("下一个", r.close.x - gap - (font:get_width("下一个") + 14 * SCALE), y1)
  r.prev = btn("上一个", r.next.x - gap - (font:get_width("上一个") + 14 * SCALE), y1)
  r.find_field = { x = x0, y = y1, w = r.prev.x - gap - x0, h = rh }
  -- 第二行：[替换输入] [替换] [全部替换]
  local y2 = y1 + rh + gap
  r.all = btn("全部替换", x0 + w - (font:get_width("全部替换") + 14 * SCALE), y2)
  r.rep = btn("替换", r.all.x - gap - (font:get_width("替换") + 14 * SCALE), y2)
  r.repl_field = { x = x0, y = y2, w = r.rep.x - gap - x0, h = rh }
  return r
end

function FindBarView:open(mode)
  if not self.opened then
    local av = core.active_view
    local ok = av and av.doc and av:is(DocView) and not av:is(require "core.commandview")
    if not ok then
      local n = 0
      -- 兜底：找一个还开着的文档视图
      local function scan(node)
        if node.type == "leaf" then
          for _, v in ipairs(node.views or {}) do
            if v.doc and v:is(DocView) and not n then av = v n = 1 end
          end
        else
          scan(node.a) scan(node.b)
        end
      end
      scan(core.root_view.root_node)
      ok = n == 1
    end
    if not ok or not av then
      status_info("查找：请先打开一个文件")
      return
    end
    self.dv0 = av
    local l1, c1, l2, c2 = av.doc:get_selection()
    self.sel0 = { l1, c1, l2, c2 }
    self.opened = true
    self.target_h = bar_row_h() * 2 + 15 * SCALE
    findbar_node:set_active_view(self)
  end
  self.focus = (mode == "replace") and 2 or 1
  core.redraw = true
end

function FindBarView:close()
  if not self.opened then return end
  self.opened = false
  self.target_h = 0
  if self.dv0 then
    local node = core.root_view.root_node:get_node_for_view(self.dv0)
    if node then node:set_active_view(self.dv0) end
  end
  core.redraw = true
end

local function dv_ok(v)
  return v and v.doc and core.root_view.root_node:get_node_for_view(v) ~= nil
end

-- 从指定位置搜一次，命中则选中并滚动；返回是否命中
local function do_search(dv, text, sl, sc, reverse)
  local a1, b1, a2, b2 = search.find(dv.doc, sl, sc, text,
    { wrap = true, no_case = true, reverse = reverse })
  if a2 then
    dv.doc:set_selection(a2, b2, a1, b1)
    dv:scroll_to_line(a2, true)
    return true
  end
  return false
end

-- 输入即搜：从打开时的锚点选区向前找
function FindBarView:live()
  if not dv_ok(self.dv0) then return end
  if self.find_text == "" then
    self.dv0.doc:set_selection(table.unpack(self.sel0))
    return
  end
  do_search(self.dv0, self.find_text, self.sel0[1], self.sel0[2], false)
end

function FindBarView:step(reverse)
  if not dv_ok(self.dv0) then
    status_info("查找：文档已关闭")
    return
  end
  if self.find_text == "" then
    status_info("查找：输入要查找的内容（Ctrl+F）")
    return
  end
  local doc = self.dv0.doc
  local l1, c1, l2, c2 = doc:get_selection()
  local sl, sc
  if reverse then sl, sc = l1, c1 else sl, sc = l2, c2 end
  if not do_search(self.dv0, self.find_text, sl, sc, reverse) then
    status_info("查找：没有找到「" .. self.find_text .. "」")
  end
end

function FindBarView:replace_one()
  if not dv_ok(self.dv0) then return end
  local doc = self.dv0.doc
  local l1, c1, l2, c2 = doc:get_selection()
  if l1 == l2 and c1 == c2 then
    if not self:step(false) then end
    return
  end
  local ok, err = pcall(function()
    doc:remove(l1, c1, l2, c2)
    if self.repl_text ~= "" then
      doc:insert(l1, c1, self.repl_text)
    end
  end)
  if not ok then
    status_info("替换失败：" .. tostring(err))
    return
  end
  -- 替换后继续找下一个
  self:step(false)
end

function FindBarView:replace_all()
  if not dv_ok(self.dv0) then return end
  if self.find_text == "" then
    status_info("替换：先输入要查找的内容")
    return
  end
  local results = self.dv0.doc:replace(function(text)
    return text:gsub(self.find_text:gsub("%W", "%%%1"),
      self.repl_text:gsub("%%", "%%%%"), nil)
  end)
  local total = 0
  for _, v in pairs(results) do total = total + v end
  status_info(string.format("替换：共替换 %d 处", total))
end

function FindBarView:backspace()
  local key = (self.focus == 1) and "find_text" or "repl_text"
  local s = self[key]
  if s ~= "" then
    local off = utf8.offset(s, -1)
    self[key] = s:sub(1, (off or 2) - 1)
    if self.focus == 1 then self:live() end
    core.redraw = true
  end
end

function FindBarView:on_text_input(text)
  if not text or text == "" then return end
  if self.focus == 1 then
    self.find_text = self.find_text .. text
    self:live()
  else
    self.repl_text = self.repl_text .. text
  end
  core.redraw = true
end

function FindBarView:on_mouse_pressed(button, x, y, clicks)
  if FindBarView.super.on_mouse_pressed(self, button, x, y, clicks) then
    return true
  end
  if button ~= "left" then return false end
  local r = self:get_rects()
  local function inside(t)
    return x >= t.x and x < t.x + t.w and y >= t.y and y < t.y + t.h
  end
  if inside(r.close) then self:close()
  elseif inside(r.next) then self:step(false)
  elseif inside(r.prev) then self:step(true)
  elseif inside(r.rep) then self:replace_one()
  elseif inside(r.all) then self:replace_all()
  elseif inside(r.find_field) then self.focus = 1
  elseif inside(r.repl_field) then self.focus = 2
  end
  core.redraw = true
  return true
end

function FindBarView:on_mouse_moved(x, y, dx, dy)
  FindBarView.super.on_mouse_moved(self, x, y, dx, dy)
  local r = self:get_rects()
  local h = nil
  local function inside(t)
    return x >= t.x and x < t.x + t.w and y >= t.y and y < t.y + t.h
  end
  if inside(r.close) then h = "close"
  elseif inside(r.next) then h = "next"
  elseif inside(r.prev) then h = "prev"
  elseif inside(r.rep) then h = "rep"
  elseif inside(r.all) then h = "all"
  end
  if h ~= self.hover then
    self.hover = h
    core.redraw = true
  end
end

function FindBarView:on_mouse_left()
  FindBarView.super.on_mouse_left(self)
  self.hover = nil
end

function FindBarView:draw()
  self:draw_background(style.background)
  if not self.opened and self.size.y < 2 then return end
  local font = style.font
  local fh = font:get_height()
  local r = self:get_rects()

  local function draw_field(rect, value, focused, placeholder)
    local rad = 4 * SCALE
    draw_round_rect(rect.x - 1, rect.y - 1, rect.w + 2, rect.h + 2, rad + 1,
      focused and style.accent or style.divider)
    draw_round_rect(rect.x, rect.y, rect.w, rect.h, rad, style.background3)
    local text = (value ~= "") and value or placeholder
    local color = (value ~= "") and style.text or style.dim
    local tx = rect.x + 7 * SCALE
    local ty = rect.y + (rect.h - fh) / 2
    renderer.draw_text(font, text, tx, ty, color)
    if focused then
      local cx = tx + font:get_width(value) + 1
      renderer.draw_rect(cx, rect.y + 4 * SCALE, math.max(1, SCALE),
        rect.h - 8 * SCALE, style.accent)
    end
  end

  local function draw_btn(b, key)
    local hovered = (self.hover == key)
    if hovered then
      draw_round_rect(b.x, b.y, b.w, b.h, 4 * SCALE, style.selection)
    else
      draw_round_rect(b.x - 1, b.y - 1, b.w + 2, b.h + 2, 5 * SCALE, style.line)
      draw_round_rect(b.x, b.y, b.w, b.h, 4 * SCALE, style.background3)
    end
    local tw = font:get_width(b.label)
    renderer.draw_text(font, b.label, b.x + (b.w - tw) / 2,
      b.y + (b.h - fh) / 2, style.text)
  end

  draw_field(r.find_field, self.find_text, self.focus == 1, "查找…")
  draw_field(r.repl_field, self.repl_text, self.focus == 2, "替换为…")
  draw_btn(r.prev, "prev")
  draw_btn(r.next, "next")
  draw_btn(r.close, "close")
  draw_btn(r.rep, "rep")
  draw_btn(r.all, "all")
end

-- 查找栏获得键盘焦点时接管的按键（谓词=FindBarView，未获焦自动放行）
command.add(FindBarView, {
  ["assafind:close"] = function() findbar_view:close() end,
  ["assafind:confirm"] = function()
    if findbar_view.focus == 2 then findbar_view:replace_one()
    else findbar_view:step(false) end
  end,
  ["assafind:switch-field"] = function()
    findbar_view.focus = (findbar_view.focus == 1) and 2 or 1
    core.redraw = true
  end,
  ["assafind:backspace"] = function() findbar_view:backspace() end,
})
keymap.add {
  ["escape"] = "assafind:close",
  ["return"] = "assafind:confirm",
  ["tab"] = "assafind:switch-field",
  ["backspace"] = "assafind:backspace",
}

-- ---------------------------------------------------------------------------
-- 命令树数据（占位版：常用命令 + ASSA/调试占位，后续接 editer 命令库）
-- ---------------------------------------------------------------------------
local groups = {
  { name = "文件", collapsed = false, items = {
    { name = "新建文件", desc = "创建一个空白的新标签页。", cmd = "core:new-doc" },
    { name = "打开文件", desc = "弹出文件选择框，打开一个文件。", cmd = "core:open-file" },
    { name = "保存", desc = "保存当前正在编辑的文档。", cmd = "doc:save" },
    { name = "打开日志", desc = "在底部日志页签中查看编辑器运行日志。", cmd = "core:open-log" },
  }},
  { name = "编辑", collapsed = false, items = {
    { name = "命令面板", desc = "搜索并执行编辑器中的任意命令。", cmd = "core:find-command" },
    { name = "按文件名搜索", desc = "在当前工程目录内按文件名快速定位文件。", cmd = "core:find-file" },
    { name = "撤销", desc = "撤销最近一次编辑操作。", cmd = "doc:undo" },
  }},
  { name = "查看", collapsed = false, items = {
    { name = "全屏切换", desc = "切换编辑器的全屏显示。", cmd = "core:toggle-fullscreen" },
    { name = "用户配置", desc = "打开 user/init.lua 用户配置文件。", cmd = "core:open-user-module" },
  }},
  { name = "脚本 (ASSA)", collapsed = false, items = {
    { name = "运行脚本", desc = "保存并运行当前脚本：经 luna 管道发送，游戏内执行。", cmd = "assa:run-script" },
    { name = "停止运行", desc = "停止游戏内正在运行的 luna 脚本。", cmd = "assa:stop-script" },
    { name = "重新加载", desc = "停止后重新运行当前脚本（先停后跑）。", cmd = "assa:reload-script" },
    { name = "查询 luna 状态", desc = "查询游戏 PID 与脚本运行状态。", cmd = "assa:luna-status" },
    { name = "转换编码", desc = "按 GBK / UTF-8 等编码转换当前文档（编码插件提供）。", cmd = "doc:change-encoding" },
  }},
  { name = "调试", collapsed = false, items = {
    { name = "切换断点", desc = "在当前行设置 / 取消断点 —— 接入调试后生效。", cmd = "assa:toggle-breakpoint" },
    { name = "单步执行", desc = "逐行执行脚本 —— 待游戏侧 luna_c 加装行钩子后生效。", cmd = "assa:step-over" },
    { name = "变量查看", desc = "查看当前作用域变量，将与日志同排分页显示。", cmd = "assa:show-locals" },
  }},
}

-- 选中状态：命令树点击 → 命令解释联动
local sel = { g = groups[1], it = groups[1].items[1] }

-- ---------------------------------------------------------------------------
-- 工具函数
-- ---------------------------------------------------------------------------
-- 语义换行：优先在 空格/逗号/冒号 之后断（"简介: xxx" 不会被拆开），
-- 无语义断点时整字符硬切兜底（绝不切半个汉字）
local function wrap_text(text, max_w, font)
  local out = {}
  local function is_brk(ch) return ch:match("[,;:%s，；：、]") ~= nil end
  for para in (text .. "\n"):gmatch("(.-)\n") do
    if para == "" then
      out[#out + 1] = ""
    else
      local chars = {}
      for _, c in utf8.codes(para) do chars[#chars + 1] = utf8.char(c) end
      local i, n = 1, #chars
      while i <= n do
        local acc, lastbr, j = "", nil, i
        while j <= n do
          local cand = acc .. chars[j]
          if acc ~= "" and font:get_width(cand) > max_w then break end
          acc = cand
          if is_brk(chars[j]) then lastbr = j end
          j = j + 1
        end
        if j > n then out[#out + 1] = acc break end
        local cut = (lastbr and lastbr >= i) and lastbr or (j - 1)
        if cut < i then cut = i end
        out[#out + 1] = (table.concat(chars, "", i, cut)):gsub("%s+$", "")
        i = cut + 1
        while chars[i] == " " do i = i + 1 end
      end
    end
  end
  return out
end

-- 过滤：前缀匹配（UTF-8 字节前缀 = 整字符对齐，中文直接比），大小写不敏感
local function fmatch(s, fl)
  if fl == "" then return true end
  if not s or s == "" then return false end
  return s:lower():sub(1, #fl) == fl
end

local function build_rows(filter)
  filter = filter or ""
  local fl = filter:lower()
  local font = style.font
  local fh = font:get_height()
  local rows = {}
  for _, g in ipairs(groups) do
    if fl ~= "" then
      local items = {}
      for _, it in ipairs(g.items) do
        if fmatch(it.name, fl) or fmatch(it.cmd, fl)
            or fmatch(it.ins, fl) or fmatch(it.desc, fl) then
          items[#items + 1] = it
        end
      end
      if #items > 0 then
        -- 过滤时组一律视为展开（默认折叠的组否则一条都搜不到）
        rows[#rows + 1] = { kind = "group", g = g, h = fh + 10 * SCALE,
                            label = "－  " .. g.name }
        for _, it in ipairs(items) do
          rows[#rows + 1] = { kind = "item", g = g, it = it, h = fh + 6 * SCALE }
        end
      end
    else
      rows[#rows + 1] = { kind = "group", g = g, h = fh + 10 * SCALE,
                          label = (g.collapsed and "＋  " or "－  ") .. g.name }
      if not g.collapsed then
        for _, it in ipairs(g.items) do
          rows[#rows + 1] = { kind = "item", g = g, it = it, h = fh + 6 * SCALE }
        end
      end
    end
  end
  return rows
end

-- ---------------------------------------------------------------------------
-- 指令树数据（自 editer 源码内嵌数据全量移植；格式 分类|命令|示例|说明）
--   \ 表示说明里的字面竖线；# 开头为注释行
-- ---------------------------------------------------------------------------
local ASSA_CMD_DATA = [==[
# 分类|命令|示例|说明 (数据行以 # 开头为注释)
基础|cls|cls|清屏 (清除外挂调试窗口内容)
基础|beep|beep|提示声音 (铛一声提醒)
基础|end|end|结束脚本
基础|pause|pause|暂停脚本
基础|msg|msg 捕捉到一只%s宠物|弹出信息窗口
基础|print|print 开始挂机,red|外挂窗口显示文字 (可带颜色)
基础|delay|delay 1000|延时毫秒; delay 1000,1=精确延时
基础|log|log 1|0=重登 1=回记录点 2=登出 3=断线
基础|nearpos|nearpos|从最近坐标开始执行 (走路脚本开头用, 防止中途启动坐标错乱)
等待|waitmap|waitmap 2000,10|等待进入地图2000 (超时10秒; 可加跳行 -3)
等待|waitdlg|waitdlg 欢迎光临,1,2,-1|等对话框 (内容,行号,秒,超时跳转；内容空/?=任意非空对话文本，行号0/空/?=全文，秒空/?=5秒，上限5秒)
等待|waitsay|waitsay 1-10,成长率达到最高,5,没有达到最高|窗口1-10行内等说话内容
等待|waititem|waititem 肉,5|等待背包出现道具
鼠标|mousemove|mousemove 100,200|鼠标移动
鼠标|lclick|lclick 315,270|鼠标左击 (游戏窗口坐标)
鼠标|rclick|rclick 100,200|鼠标右击
行走|walkpos|walkpos 97,79|走到指定坐标 (使用率最高的指令)
行走|W|W 0,0,东|封包走路/转向: W 0,0,{北~西北|A-H}=转向; W 50,50,aa=在坐标向北移两步
行走|chmap|chmap 97,79|站在地图转换点上转地图
对话|say|say 存|封包说话 (56字节内; 可带颜色,坐标)
对话|button|button OK|对话框按钮: OK/CANCEL/确定/取消/上一页/下一页 或 button 1 选行
道具|buy|buy 1,5|买物品 (在买的对话框里: 序号,数量)
道具|sellitem|sellitem 高级鱼,1000|卖物品: 1|2|3-6 索引 / 名称全部 / ?名称第一个
道具|useitem|useitem ?豪华船生鱼片|使用道具: 索引1|2|3-6 / 名称 / ?名称; 第二参 0=人物,1-5=宠物
道具|doffitem|doffitem 1|2|3-6|丢出道具 (索引/名称/?名称)
道具|moveitem|moveitem 1,15|移动道具 (道具1移到15)
道具|pickup|pickup *|拾东西: *=周围全部 / 方位{北~西北|A-H}
道具|get|get 肉|取道具 (须先打开寄放店/仓库窗口)
道具|put|put 肉|存道具 (须先打开寄放店/仓库窗口)
道具|LL|LL 1,2,高级鱼|毛蟹|合成/料理 (宠物,功能,材料)
道具|packet|packet 97,79|封包过图 (打开对话框用)
道具|pass|pass 97,79|确认过图 (打开对话框用)
金钱|save|save 1000|存钱 (在村长家对话框使用)
金钱|load|load 1000|取钱 (在村长家对话框使用)
邮件|mail|mail 1,你好吗|发邮件; mail 1-40,内容=群发1-40
邮件|petmail|petmail 1,1,1,内容|宠物邮件
宠物|chpet|chpet 1|更换战宠; chpet 1,1=更换骑宠 (0-5)
宠物|doffpet|doffpet 1|丢弃宠物
宠物|usemagic|usemagic 3|使用精灵 (1帽子 2衣服 3武器 4左饰 5右饰)
流程|label|label 开始|设置标记; 保留标记 label .log.=断线重登入口, label .end.=停止时跳转
流程|goto|goto 开始|跳转标记; goto +2/-2=跳行数
流程|call|call 买票|调用模块 (执行完 return 返回下一行)
流程|return|return|模块返回 (配合 call)
判断|ifmap|ifmap 2000,到了|判断当前地图, 是则跳标记
判断|ifpos|ifpos 97,79,到了|判断人物坐标, 是则跳标记
判断|ifstone|ifstone >=,10000,钱够|判断石币数值 {=|!=|<|<=|>=|>}
判断|ifitem|ifitem 空位,>,5,去清包|判断道具: 名称/空位/索引/装备101-109 {=|!=|<|<=|>=|>} 数量,跳标记
判断|ifitem|ifitem ?,=,猜谜的参加票,+2|判断存在: 有则跳+2行
判断|iffight|iffight !=,0,-1|判断战斗回合数
判断|ifpet|ifpet 1,=,乌力,有宠|判断宠物
判断|ifdlg|ifdlg 欢迎光临,有框|判断对话框内容
判断|check|check 人物,魅力,<,100,做橘子|状态检测: 人物/宠物1-5/战宠/骑宠 的属性比较, 成立跳标记
设置|set|set 快速战斗,1|开关: 快速遇敌/快速行走/自动逃跑/自动捉宠/快速战斗/自动KNPC/原地保护/经验显示/断线重登/穿墙行走/W2/自动堆叠,1开0关
设置|set|set 捉宠名称,卡特|史克杰|捉宠设置: 捉宠名称/捉宠等级/捉宠血量/捉宠魔法/指定攻击/锁定攻击
]==]

local LUA_CMD_DATA = [==[
# 分类|命令|示例|说明  (Luna: 同源 docs\Luna_API.md 的 API 速查表; \| 表示字段内的字面竖线)
内存|module_base|base = module_base()|获取模块基址
内存|peek|hp = peek(base + 0x1234, 'i32')|读取内存
内存|poke|poke(base + 0x6789, 9999, 'i32')|写入内存
封包|send|send(48, 33)|发送封包
战斗|redirect|redirect('H\|12')|下一条人物战斗指令改用 cmd（一次性，15秒过期，''=清空）
战斗|redirect_pet|redirect_pet('W\|0\|12')|下一条宠物战斗指令改用 cmd（同上）
战斗|redirected|if redirected() > 0|已实际改道发出的回合数（回合计数器）
系统|sleep|sleep(1000)|延迟毫秒
系统|cls|cls()|清除屏幕消息
系统|exit|exit()|无条件结束脚本线程（含寻路），控制台提示 [Luna] exit() 结束脚本
系统|print|print('hp:', hp)|输出到游戏屏幕（单色）
系统|cout|cout('hp:', hp, unit)|输出到游戏屏幕（随机色，支持表）
系统|print('/lua:文件名')|print('/lua:go_out')|asc 端触发：启动 <工具根>\script\文件名.lua（同款管道语义，忙则提示，详见 §42）
系统|send(38,2)|send(38,2)|asc 里直接写 Lua 语句（混编，详见 §42）
数据表|unit|unit[12045] / unit:find('医生')|周围单位表（动态更新）
数据表|unit:find|local u = unit:find('卡卡西')|按名称模糊 / ID 精确查找单位
数据表|unit.n|cout(unit.n) / cout(#unit)|获取 unit 表单位总数（统一约定见 §9.3）
数据表|npc|npc[16056]|固定 NPC 表（只读，持久化）
数据表|item|item:find('弓')|物品表（装备+背包，24格）
数据表|bag|bag.item:find('弓')|随身仓表（bag.item 60 格 / bag.pet 50 格）
数据表|map|cout(map.id, map.width, map.x)|地图表（46C封包驱动）
封包|recv_packet|cout(recv_packet)|最新解码的收包数据字符串
内存|readint|val = readint(0x5676AC)|读内存4字节整数
内存|readbyte|v = readbyte(0x462E3D8)|读内存2字节有符号整数（同 SaSH short）
内存|readstr|s = readstr(0x5676FD, 50)|读内存字符串，指定长度，GBK→UTF-8
内存|writeint|writeint(0x1234, 999)|写内存4字节整数
内存|writestr|writestr(0x5676FD, '你好')|写内存字符串，UTF-8→GBK
内存|gbk2utf8|u8 = gbk2utf8(gbk_str)|GBK 字符串转 UTF-8
内存|utf82gbk|gbk = utf82gbk(u8_str)|UTF-8 字符串转 GBK
状态|isdialog|if isdialog() then|判断是否有对话框打开
状态|hasdlg|if hasdlg() then|判断是否有对话框打开（同 isdialog）
状态|isdlg|if isdlg() then|判断是否有对话框打开（同 isdialog）
对话框|dialog|dialog.valid / dialog.id|对话框表（66包驱动）
数据表|dialog:contains|dialog:contains('确定')|对话框内容是否包含指定字符串（UTF-8）
数据表|dialog:close|dialog:close()|清空对话框表所有数据
对话框|dialog[n]|print(dialog[1])|访问对话框第 n 行文本（从1开始）
走路|move|move(100, 200)|游戏内走路（写内存）
走路|goto_npc|goto_npc('猛犸快递', 2011)|全局函数（不在path下）：查 unit 表找到目标就走到它面前并转向+查看(触发对话)；不受 path.stop 影响
走路|path.team|if path.team('老四', 8) then con('组上了') end|自动组队：找对方(名字模糊匹配,子串包含) -> 寻路站到紧贴对方(距离1,隔一格服务端不认) -> 面向 -> 发组队包 -> 等服务端确认。 第2参 time = 寻路超时秒数，默认 5 秒。返回 true/false。
走路|path.npc|path.npc('渔村道具店')|找 NPC(名字模糊匹配,先找NPC再找玩家) -> 寻路站到它正前方 -> 转向 + 查看(触发对话)。 站位按方向优先级试(服务器给的朝向可能不准): 优先用服务器的dir,其次用朝我这侧,再按离我近。每方向3层x每层3格(正前+左右各一格)。
走路|path.say|path.say(15, 13, 4, '你好!')|寻路到 (x,y) -> 可选转向到 dir(绝对方向0-7) -> 发35号包说话。 x,y 必填；dir 缺省则不转向；str 缺省说 'buy'。目标格站不了时自动站到它前面(同 path.npc 规则)。
说话|say|say('你好', 5, 3)   /   say('你好')|游戏内说话（发包35）。text 不传默认 'buy'，color 不传随机0-9，area 不传默认0(附近)。 area: 0=附近 1=家族 2=队伍 3=世界。
系统|timer|local t = timer(); print(t.str)|计时器，.hour/.min/.sec/.ms/.str
系统|clear|clear()|清空 Luna 控制台窗口屏幕
系统|con|con('hp:', hp)|写 Luna 控制台窗口(游戏内控制台), 不影响脚本正常输出
系统|log.error|log.error('找不到目标')|彩色日志: 错误(亮红)。级别过滤 log.level = 数字, 只显示级别<=它的
系统|log.warn|log.warn('血量偏低')|彩色日志: 警告(亮黄)
系统|log.info|log.info('hp = ' .. hp)|彩色日志: 普通信息(亮青)。格式和 con() 一致, 表格自动展开
系统|log.debug|log.debug('调试信息')|彩色日志: 调试信息(亮白)
数据表|char|cout(char.name, char.lv, char.x)|人物属性表（进图后建）
数据表|pet|cout(pet[0].name)|宠物表（5 槽 0..4）
数据表|equip|cout(equip[0][2].name)|宠物装备表（equip[宠0-4][格0-6]）
数据表|pequip|pequip(0, '不错的爪子')|给宠穿装备（按背包格9-23或模糊名找物，发协议127），可带第3参 memo
数据表|puequip|puequip(0, 2)|脱宠装（按宠装格0-6或模糊名，回空背包格，返回落到的背包格号）
系统|getdaily|if getdaily() then|向服务器要任务日志（发121等120），成功整表重建 daily；默认等1500ms，可传超时
数据表|daily|cout(daily[1].name)|任务日志表（数组1..n，.n 同 #daily），条目 id/name/state/stateText
数据表|daily:find|local d = daily:find('水田')|按名字模糊找任务，返回条目或 nil；同名多条时任一已完成即按已完成
数据表|daily:state|cout(daily:state('托马任务'))|按名字模糊查状态，返回 '已完成'/'进行中'/'无'，没有该名 nil
数据表|magic|magic:find('治疗')|已学会的魔法表
数据表|skill|skill:has(3)|人物技能表
数据表|team|cout(team[0].name)|队伍表（5 槽 0..4）
数据表|chat|chat:contains('组队')|聊天记录表（最近 50 条）
数据表|game|if game.state == 'play' then|会话状态表
系统|WORLD|cout(WORLD(), GAME())|读状态地址原始值（备用）
系统|GAME|cout(WORLD(), GAME())|读状态地址原始值（备用）
系统|TIME|print(TIME())|在线时长字符串 H:时_M:分_S:秒（退登归0重计）
状态|isbattle|if isbattle() then|是否战斗中（互为取反）
状态|isnormal|if isbattle() then|是否战斗中（互为取反）
战斗|battle|battle.enemies[1].hpp|战场数据表（20位+敌我+回合，每个 BC 刷新）
走路|path.find|local p = path.find(80, 80)|A* 寻路（当前坐标 -> 目标），返回路点表；失败 nil, err
走路|path.info|cout(path.info().road)|当前图寻路信息（尺寸/路格/连通/缓存来源）
走路|path.gen|path.gen()|强制重生成该图 .luna 缓存（改配置不重启用）
走路|path.walk|path.walk(80,80)|走路执行器：自动节奏/等战斗/过传点跨图，跑完 cb(ok, why)，后三参可省；横跨多图的长途用 path.map
走路|path.map|path.map(1013, 14, 18, cb)|跨图长途：按 cross_warp 边表最少过图规划，自动逐段过图到目标图（走到传点->等换图->核对落图->下一段）；屏显路线图链与失败原因+提示；state() 期间返回 'route'
走路|path.opt|path.opt(8, 50)|设全局默认步长/步延迟（path.map / path.walk 省略对应参数时使用）；详见 §40.4c
走路|path.state|cout(path.state())|走路状态：'idle'/'walk'/'route'(跨图推进中)/'paused'
走路|path.down|path.down(-1, cb)|预生成寻路缓存：单图同步；-1 全量异步 cb(ok, msg)
走路|path.stop|path.stop()|手动停止当前寻路：立即终态，cb 收 false,'手动停止'
走路|path.ispass|path.ispass(80, 80)|当前图某格是否可通行：返回 'pass'/'fail' + 地表号 sG + 物件号 sO（排障用，§40.8）
设置|set|set('战斗物品补气', 30)|直写 assa 战斗设置控件（全程不开窗），返回回读校验结果。详见 Set_API.html
设置|saveset|saveset('我的配置.SET')|保存 assa 全部设置为 .SET 文件（默认 set\ 目录）。详见 Set_API.html
设置|loadset|loadset('我的配置.SET')|从 .SET 文件读回 assa 设置（整体覆盖）。详见 Set_API.html
asc互通|doasc|doasc('print 你好')|让 assa 执行一段 asc 代码（多行，UTF-8 自动转 GBK），返回 true 或 false,原因（详见 §43）
asc互通|runasc|runasc('run_lua')|让 assa 执行 <assa根>\脚本\名.asc（名字可带/不带 .asc），返回 true 或 false,原因（详见 §43）
对话框|dlg|dlg('第一行', 'OK\|CANCEL', 0)|游戏内造对话框（数据自动进 @[对话.N]）；带第4参=阻塞等点击：点到返回表，超时 nil（详见 §44）
对话框|close|close()|销毁当前对话框，返回 true[,路径] 或 false,原因（详见 §44）
对话框|btn|btn('确定') / btn('#输入内容')|点击对话框按钮并自动关窗（自定义窗只关不发包），返回 true[,路径] 或 false,原因（详见 §44）
]==]

-- 解析：按未转义的 | 分字段，\| 还原为字面竖线；按分类顺序聚合成 groups
local function parse_cmd_data(data)
  local out, cats = {}, {}
  for line in (data .. "\n"):gmatch("(.-)\n") do
    if not line:match("^%s*#") and not line:match("^%s*$") then
      local fields, buf = {}, ""
      local i, n = 1, #line
      while i <= n do
        local c = line:sub(i, i)
        if c == "\\" and line:sub(i + 1, i + 1) == "|" then
          buf = buf .. "|"
          i = i + 2
        elseif c == "|" then
          fields[#fields + 1] = buf
          buf = ""
          i = i + 1
        else
          buf = buf .. c
          i = i + 1
        end
      end
      fields[#fields + 1] = buf
      local cat, name, example, desc = fields[1], fields[2], fields[3], fields[4]
      if cat and name and name ~= "" then
        local g = cats[cat]
        if not g then
          g = { name = cat, collapsed = true, items = {} } -- 默认全部收缩，点击展开（同 editer）
          cats[cat] = g
          out[#out + 1] = g
        end
        g.items[#g.items + 1] = {
          name = name,
          desc = desc or "",
          ins = (example and example ~= "") and example or nil,
        }
      end
    end
  end
  return out
end

-- ---------------------------------------------------------------------------
-- 指令树数据同步进补全表（用户自己的指令）
--   并入 assa-lua 集：原有条目（print/cls/say 等同名）以当前模式树数据为准覆盖，
--   树独有条目追加；切模式时由 switch_mode 重建。
-- ---------------------------------------------------------------------------
local tree_snapshot, tree_retrying
local function build_tree_completion(mode)
  local ap = require "plugins.autocomplete"
  local v = ap.map and ap.map["assa-lua"]
  if not v then
    if not tree_retrying then
      tree_retrying = true
      core.add_thread(function()
        coroutine.yield(0) -- 等所有插件加载完
        tree_retrying = false
        build_tree_completion(script_mode)
      end)
    end
    return
  end
  if not tree_snapshot then
    -- 首次：记录 assa-lua 原始条目快照（供模式切换时还原）
    tree_snapshot = {}
    for _, it in ipairs(v.items) do
      tree_snapshot[#tree_snapshot + 1] = { it, it.info, it.desc }
    end
  end
  -- 还原原始状态
  v.items = {}
  for _, s in ipairs(tree_snapshot) do
    local it = s[1]
    it.info, it.desc = s[2], s[3]
    v.items[#v.items + 1] = it
  end
  -- 常驻底座：两套模式的树数据都并入 —— 悬停/补全不随当前模式切换丢失
  -- （luna 与 asc 的 API 全量常驻；同名以树值为准，树数据同源 docs\*，比静态词典准）
  local base_idx = {}
  for _, it in ipairs(v.items) do base_idx[it.text] = it end
  local function merge_base(data)
    for _, g in ipairs(parse_cmd_data(data)) do
      for _, cit in ipairs(g.items) do
        local desc = ((cit.ins and cit.ins ~= "") and (cit.ins .. "\n") or "")
          .. (cit.desc or "")
        local exist = base_idx[cit.name]
        if exist then
          exist.info = g.name
          if desc ~= "" then exist.desc = desc end
        else
          local it = setmetatable({ text = cit.name, info = g.name,
            desc = (desc ~= "") and desc or nil },
            { __tostring = function(t) return t.text end })
          v.items[#v.items + 1] = it
          base_idx[cit.name] = it
        end
      end
    end
  end
  merge_base(LUA_CMD_DATA)
  merge_base(ASSA_CMD_DATA)
  -- 叠加当前模式的树数据（分类 = 类型列标签；desc = 示例+说明）
  local idx, seen = {}, {}
  for _, it in ipairs(v.items) do idx[it.text] = it end
  for _, g in ipairs(parse_cmd_data(mode == "lua" and LUA_CMD_DATA or ASSA_CMD_DATA)) do
    for _, cit in ipairs(g.items) do
      local desc = ((cit.ins and cit.ins ~= "") and (cit.ins .. "\n") or "")
        .. (cit.desc or "")
      local exist = idx[cit.name]
      if exist then
        if seen[cit.name] then
          -- 树内同名第二行（如 ifitem 两种用法）：追加说明
          if desc ~= "" and not (exist.desc or ""):find(desc, 1, true) then
            exist.desc = (exist.desc or "") .. "\n" .. desc
          end
        else
          -- assa-lua 原有同名条目：树数据（模式相关）覆盖
          exist.info = g.name
          if desc ~= "" then exist.desc = desc end
        end
      else
        local it = setmetatable({ text = cit.name, info = g.name,
          desc = (desc ~= "") and desc or nil },
          { __tostring = function(t) return t.text end })
        v.items[#v.items + 1] = it
        idx[cit.name] = it
      end
      seen[cit.name] = true
    end
  end
end

-- 工程根 = user 目录上两级（...\luna）；lua→script\，asc→脚本\
local ASSA_ROOT = (USERDIR:match("^(.*)[/\\][^/\\]+$") or USERDIR)
  :match("^(.*)[/\\][^/\\]+$") or USERDIR
local MODE_DIRS = {
  lua = ASSA_ROOT .. PATHSEP .. "script",
  asc = ASSA_ROOT .. PATHSEP .. "脚本",
}
local DATASETS = {}

-- 只换数据集（构建期即可调用）
apply_dataset = function(mode)
  local ds = DATASETS[mode]
  if not ds then
    ds = parse_cmd_data(mode == "lua" and LUA_CMD_DATA or ASSA_CMD_DATA)
    DATASETS[mode] = ds
  end
  groups = ds
  sel.g = ds[1]
  sel.it = ds[1] and ds[1].items[1]
  if cmdtree_view then cmdtree_view.rows = nil end
end

-- 完整切换：数据集 + 目录树指向对应脚本目录（其它目录不再显示）
switch_mode = function(mode)
  if mode ~= "lua" and mode ~= "asc" then return end
  script_mode = mode
  apply_dataset(mode)
  build_tree_completion(mode)
  local dir = MODE_DIRS[mode]
  if dir and core.set_project_dir(dir, nil) then
    core.add_project_directory(dir)
  end
  status_info(mode == "lua" and "Lua 模式：指令树 = Luna API，目录 = script\\"
    or "ASC 模式：指令树 = ASSA 指令，目录 = 脚本\\")
  core.redraw = true
end

-- ---------------------------------------------------------------------------
-- 字号重建：G1 两树+解释+模式条 / G2 日志+变量 / G3 顶部两排+菜单 / G4 代码
-- 每次重建都落盘（save_scales），下次打开原样恢复
-- ---------------------------------------------------------------------------
local cjk_cached = nil
rebuild_fonts = function()
  if not cjk_cached then
    local ok, f = pcall(renderer.font.load, "C:/Windows/Fonts/msyh.ttc", 15 * SCALE)
    cjk_cached = (ok and f) or nil -- 缺雅黑则每次重试；失败不中断重建
  end
  local base = rawget(_G, "ASSA_BASE_FONTS") or {}
  FONTS.g1 = make_font(g1_font_scale) or FONTS.g1
  FONTS.g2 = make_font(g2_font_scale) or FONTS.g2
  FONTS.g2_scale = g2_font_scale -- 与新字体对象同步倍率
  FONTS.g3 = make_font(g3_font_scale) or FONTS.g3
  FONTS.g4 = make_font(code_font_scale) or FONTS.g4

  -- 视图在 build() 时把 assa_font 快照成了当时的字体对象；重建只是给 FONTS.gX
  -- 换了新对象，旧引用不变 -> 树/日志就一直用旧字号（不即时）。按 assa_group
  -- 把树里所有视图重绑到新对象即可。G3/G4 直接写 style.font/code_font，本就即时。
  local nbound = 0
  for _, v in ipairs(core.root_view.root_node:get_children()) do
    local g = v.assa_group
    local nf = g and FONTS["g" .. tostring(g)]
    if nf and v.assa_font ~= nf then
      v.assa_font = nf
      nbound = nbound + 1
    end
  end

  flog(string.format("rebuild g1h=%s g2h=%s g4h=%s bound=%d",
    tostring(FONTS.g1 and FONTS.g1:get_height()),
    tostring(FONTS.g2 and FONTS.g2:get_height()),
    tostring(FONTS.g4 and FONTS.g4:get_height()), nbound))
  if FONTS.g3 then
    style.font = renderer.font.group { FONTS.g3, base.font, cjk_cached }
  end
  if FONTS.g4 then
    style.code_font = renderer.font.group { FONTS.g4, base.code_font, cjk_cached }
  end
  if FONTS.g3 and base.big_font then
    style.big_font = renderer.font.group { FONTS.g3, base.big_font, cjk_cached }
  end
  if cmdtree_view then cmdtree_view.rows = nil end
  if toolbar_view_ref then
    -- 第2排工具栏：build 时一次性快照了 toolbar_font，字号缩放后必须重绑，
    -- 否则 G3 缩放时它停在旧字号（高度由 toolbarview:update 按新字体自动重算）
    toolbar_view_ref.toolbar_font = tb_font()
  end
  if mode_strip_view then
    mode_strip_view.target_y = FONTS.g1:get_height() + 16 * SCALE
  end
  if menubar_menu then
    menubar_menu.current_scale = -1 -- 下拉菜单按新字号重算宽度
  end
  EMPTY_FONTS = nil
  LogView.clear_item_height_cache() -- 清除 Log 条目高度缓存，确保 font 变动后重新计算
  save_scales()
  core.redraw = true
end

-- ---------------------------------------------------------------------------
-- 主题切换：暗色(vscode-dark) / 亮色(oxocarbon-light) 快切 + 全量 55 套菜单
-- ---------------------------------------------------------------------------
theme_apply = function(name)
  local ok = pcall(core.reload_module, "colors." .. name)
  if not ok then
    status_info("主题不存在：" .. tostring(name))
    return
  end
  CURRENT_THEME = name
  if refresh_theme_menu then refresh_theme_menu() end
  pcall(function()
    local st = require "plugins.settings"
    st.config.theme = name
  end)
  -- 持久化：原样回写 user_settings.lua，只替换 theme 值
  local path = USERDIR .. PATHSEP .. "user_settings.lua"
  local f = io.open(path, "rb")
  if f then
    local s = f:read("*a") or ""
    f:close()
    local out, cnt = s:gsub('(%["theme"%]%s*=%s*")[^"]*(")', "%1" .. name .. "%2")
    if cnt > 0 then
      local w = io.open(path, "wb")
      if w then w:write(out) w:close() end
    end
  end
  status_info("已切换主题：" .. name)
end

-- ---------------------------------------------------------------------------
-- 关于页：editer 使用说明原文 + 版本号，开在编辑区新标签
-- ---------------------------------------------------------------------------
-- 通用：在编辑区新标签打开一段只读文本（非脏，关标签不弹保存）
-- 只读 = 实例覆写底层 raw_insert/raw_remove 为无操作（编辑的唯一必经点：键入/
-- 退格/删除/粘贴/查找替换/编辑命令全被挡；undo 栈不动 → change_id 不变 → 永不脏）；
-- title = 页签名，与菜单按钮文字同名
local function open_text_page(text, ok_msg, title, fail_msg)
  -- 先把焦点放回编辑区主节点，再新建标签（避免开到菜单条所在节点）
  local function find_primary(node)
    if node.type == "leaf" then
      return node.is_primary_node and node or nil
    end
    return find_primary(node.a) or find_primary(node.b)
  end
  local dn = find_primary(core.root_view.root_node)
  if dn and dn.active_view then
    dn:set_active_view(dn.active_view)
  end
  command.perform("core:new-doc")
  local av = core.active_view
  if av and av.doc then
    local ok = pcall(function() av.doc:insert(1, 1, text) end)
    if ok then
      -- 新建文档 is_dirty 走 new_file 分支（有内容=脏），clean_change_id 不起作用；
      -- 两招并用：关掉 new_file 标志 + 打干净标记 → 关标签不再弹“是否保存”
      pcall(function()
        local doc = av.doc
        doc.new_file = false
        -- 只读：拦底层编辑入口（公开 insert/remove 及其全部上层必经点），键入/
        -- 退格/删除/粘贴/查找替换/编辑命令全部无效，选区与复制照常，光标不漂移
        doc.raw_insert = function() end
        doc.raw_remove = function() end
        doc.insert = function() end
        doc.remove = function() end
        doc.text_input = function() end
        doc.ime_text_editing = function() end
        -- 撤销防复活（2026-10-19 用户 Ctrl+Z 实测复现）：填内容时走过一次真实写入，
        -- undo 栈留有历史；Ctrl+Z 把 undo_stack.idx 减 1（raw 已拦文字不动，但计数
        -- 变了）→ 计数≠干净标记 → 永久误报 * / 关闭弹保存。清栈后重新打干净标记
        -- → 空栈 pop 直接返回、计数恒等；undo/redo 再覆空一层兜底
        doc.undo_stack = { idx = 1 }
        doc.redo_stack = { idx = 1 }
        doc:clean()
        doc.undo = function() end
        doc.redo = function() end
        -- 未保存判定兜底：标签 * 与关闭保存提示的唯一开关，恒"干净"
        doc.is_dirty = function() return false end
        -- 页签名 = 菜单按钮文字
        doc.get_name = function() return title or "说明" end
      end)
      status_info(ok_msg)
    else
      status_info(fail_msg or "页面写入失败")
    end
  end
end

-- 使用说明页：只介绍 luna，开在编辑区新标签
open_about = function()
  flog("open_about: enter")
  -- 使用说明只介绍 luna：API 速查部分由 LUA_CMD_DATA 生成（与命令树同源，改数据两边同步）
  local t = {
    "luna —— Luna 使用说明",
    "脚本放 script\\ 目录（左侧目录树同源）；脚本为 Lua，运行在游戏内 Luna 引擎。",
    "左侧命令树点选条目可看同款说明；切到 asc 模式看 ASSA 指令。",
    "",
    "== Luna API 速查（与命令树同源）==",
  }
  for _, g in ipairs(parse_cmd_data(LUA_CMD_DATA)) do
    t[#t + 1] = ""
    t[#t + 1] = "【" .. g.name .. "】"
    for _, it in ipairs(g.items) do
      local ins = (it.ins and it.ins ~= "") and (it.ins .. "  ——  ") or ""
      t[#t + 1] = "  " .. ins .. (it.desc or "")
    end
  end
  open_text_page(table.concat(t, "\n"), "已打开 Luna 使用说明（只读参考，可直接关标签）", "说明")
  flog("open_about: done")
end

-- 版本号页：版本一行 + editer 基本功能简介（关于 → 版本号）
open_version = function()
  flog("open_version: enter")
  local t = {
    "editer 1.1.5 是基于 lite-XL 2.1.8 开发的",
    "",
    "基本功能：",
    "· 多标签编辑：语法高亮、代码折叠、缩进参考线",
    "· 写命令时自动补全，鼠标停在条目上有说明",
    "· 查找/替换栏常驻编辑区上方，可收起",
    "· 左侧命令树：点选条目看说明，Luna / ASSA 双模式",
    "· 底部面板：日志、变量 页签",
    "· 菜单与工具栏：主题切换、无边框标题栏、文本加密解密",
  }
  open_text_page(table.concat(t, "\n"), "已打开 editer 版本说明（可直接关标签）", "版本")
  flog("open_version: done")
end

-- ---------------------------------------------------------------------------
-- 加解密：算法与 GSpro 兼容（PBKDF2-SHA256 x600000 + AES-256-CBC + HMAC）。
-- 首选 user\crypto.exe：CNG 原生 KDF ~2 秒，start 异步拉起 + 协程轮询 .code
-- 标记，期间界面不冻结；exe 缺席时解密回落 user\crypto.ps1（同步老路，
-- 已降级为只解不加），加密无后端（执行密钥只在 exe 里）。
-- 本侧零算法零密钥：只管写临时文件、拉起进程、读标记、替换缓冲。
-- ---------------------------------------------------------------------------
local function replace_buffer(dv, text)
  pcall(function()
    local doc = dv.doc
    doc:remove(1, 1, #doc.lines + 1, 1)
    doc:insert(1, 1, text)
  end)
end

-- 自动保存：只对存过盘的文档执行（无文件名的新缓冲留给 Ctrl+S 另存）。
-- Doc:save() 无参即存到原文件、自动 clean；无文件名会 assert，故先检再 pcall。
local function save_doc_quiet(dv)
  local doc = dv and dv.doc
  if not (doc and doc.filename) then return false end
  local okc = pcall(function() doc:save() end)
  return okc
end

local function run_ps1(mode, text, pwd)
  local base = USERDIR .. PATHSEP .. "crypto_tmp"
  local inf, pwf, outf = base .. "_in.tmp", base .. "_pwd.tmp", base .. "_out.tmp"
  local f = io.open(inf, "wb")
  if not f then return nil, "临时文件不可写" end
  f:write(text)
  f:close()
  f = io.open(pwf, "wb")
  f:write(pwd)
  f:close()
  local cmd = 'powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "'
    .. USERDIR .. PATHSEP .. 'crypto.ps1" -Mode ' .. mode
    .. ' -InFile "' .. inf .. '" -OutFile "' .. outf .. '" -PwdFile "' .. pwf .. '"'
  -- 无窗执行：process.start 走 C 层 CreateProcessW + CREATE_NO_WINDOW（不经过
  -- cmd、不新建控制台窗口），从根上消除闪黑屏。子进程输出为管道，边等边排空，
  -- 防止写满 2KB 缓冲把后端卡死；输出尾巴记入错误信息方便排障。
  local code, diag = nil, ""
  local okc, proc = pcall(function() return process.start(cmd) end)
  if okc and proc then
    local t0, chunks = system.get_time(), {}
    while true do
      local st = proc:wait(50)
      local c1 = proc:read_stdout()
      local c2 = proc:read_stderr()
      if c1 and #c1 > 0 and #chunks < 8 then chunks[#chunks + 1] = c1 end
      if c2 and #c2 > 0 and #chunks < 8 then chunks[#chunks + 1] = c2 end
      if st then code = st break end
      if system.get_time() - t0 > 120 then code = "timeout" break end
    end
    -- 只留可打印字符（管道编码不可控，防止乱码进状态栏）
    diag = ((table.concat(chunks):gsub("%s+", " ")):gsub("[^%w%p%s]", "")):sub(1, 200)
  else
    -- 兜底：process API 异常时退回老路 os.execute（会闪一下，功能优先）
    flog("ps1: process.start failed, fallback os.execute: " .. tostring(proc))
    local r1, r2, r3 = os.execute(cmd)
    code = (type(r1) == "number") and r1
      or (type(r3) == "number") and r3
      or (type(r2) == "number") and r2
      or nil
  end
  local result = nil
  local rf = io.open(outf, "rb")
  if rf then
    result = rf:read("*a")
    rf:close()
  end
  os.remove(inf)
  os.remove(pwf)
  os.remove(outf)
  if code == 0 and result and result ~= "" then
    return result
  end
  return nil, "backend exit " .. tostring(code)
    .. (diag ~= "" and (" | " .. diag) or "")
end

-- ---------------------------------------------------------------------------
-- 异步后端：crypto.exe + 标记协议（OutFile+".code" 写 "0" 成功 / "1 原因" 失败）。
-- ---------------------------------------------------------------------------
local crypto_exe = USERDIR .. PATHSEP .. "crypto.exe"
local crypto_busy = false
local CRYPTO_TIMEOUT = 120 -- 秒

local function has_crypto_exe()
  local f = io.open(crypto_exe, "rb")
  if f then f:close() return true end
  return false
end

local function start_crypto_async(mode, text, dv, pwd, ok_msg)
  -- 头行 CRLF 归一：老文件/部分编辑器保存后头行是 \r\n，crypto.exe 死匹配 \n
  -- 会报 bad header；base64 体无换行，归一只动第一行，安全
  if mode == "dec" then
    text = text:gsub("^GSPRO%-LUA%-ENC%-1\r?\n", "GSPRO-LUA-ENC-1\n", 1)
  end
  local base = USERDIR .. PATHSEP .. "crypto_tmp"
  local inf, pwf, outf = base .. "_in.tmp", base .. "_pwd.tmp", base .. "_out.tmp"
  local codef = outf .. ".code"
  local f = io.open(inf, "wb")
  if not f then
    status_info(mode == "enc" and "加密失败：临时文件不可写" or "解密失败：临时文件不可写")
    return
  end
  f:write(text)
  f:close()
  f = io.open(pwf, "wb")
  f:write(pwd)
  f:close()
  os.remove(outf)
  os.remove(codef)
  -- 无窗直启：process.start = C 层 CreateProcessW + CREATE_NO_WINDOW（不经过
  -- cmd、不新建控制台窗口），彻底不闪黑屏；不等待立即返回，结果仍靠 .code 标记。
  local cmd = '"' .. crypto_exe .. '" ' .. mode
    .. ' "' .. inf .. '" "' .. outf .. '" "' .. pwf .. '"'
  local okc, proc = pcall(function() return process.start(cmd) end)
  if not okc or not proc then
    os.remove(inf)
    os.remove(pwf)
    status_info(mode == "enc" and "加密失败：无法启动 crypto.exe（被杀毒软件拦截？）"
      or "解密失败：无法启动 crypto.exe（被杀毒软件拦截？）")
    flog("crypto: launch failed: " .. tostring(proc))
    return
  end
  crypto_busy = true
  status_info(mode == "enc" and "加密中…（后台运行，界面不冻结）"
    or "解密中…（后台运行，界面不冻结）")
  flog("crypto: started mode=" .. mode .. " bytes=" .. #text)
  local t0 = system.get_time()
  core.add_thread(function()
    while true do
      -- 排空子进程管道（默认仅 2KB 缓冲，写满会把后端卡死）；proc 作为 upvalue
      -- 被本协程持有，退出后 GC 的 __gc 会顺手终止超时挂死的后端。
      pcall(proc.read_stdout, proc)
      pcall(proc.read_stderr, proc)
      local rf = io.open(codef, "rb")
      local cv = rf and rf:read("*a")
      if rf then rf:close() end
      if cv and #cv > 0 then
        local ok = (cv:sub(1, 1) == "0")
        local out = nil
        if ok then
          local rf2 = io.open(outf, "rb")
          out = rf2 and rf2:read("*a")
          if rf2 then rf2:close() end
        end
        os.remove(inf)
        os.remove(pwf)
        os.remove(outf)
        os.remove(codef)
        crypto_busy = false
        flog("crypto: done mode=" .. mode .. " marker=" .. cv)
        if not ok then
          local msg = cv:match("^1%s*(.*)") or ""
          if mode == "dec" and (msg == "bad mac" or msg == "") then
            status_info("解密失败：密码错误或内容损坏")
          elseif mode == "dec" then
            status_info("解密失败：" .. msg)
          else
            status_info("加密失败：" .. (msg ~= "" and msg or "后端错误"))
          end
        elseif not out or out == "" then
          status_info("后端异常：未产出结果")
        elseif not (dv and dv.doc) then
          status_info("完成，但原脚本标签已关闭，结果未写入")
        else
          local now = dv.doc:get_text(1, 1, #dv.doc.lines + 1, 1)
          if now ~= text then
            status_info("完成，但脚本内容已被编辑，未替换（请重新操作）")
          else
            replace_buffer(dv, out)
            local saved = save_doc_quiet(dv)
            if mode == "enc" then
              core.log("%s", "[加解密] 加密完成，明文密码（务必另行保存，丢失将无法查看源码）：" .. pwd)
            end
            status_info(ok_msg .. (saved and "，已自动保存"
              or "（新文件未存过盘，Ctrl+S 另存）"))
          end
        end
        return
      end
      if system.get_time() - t0 > CRYPTO_TIMEOUT then
        os.remove(inf)
        os.remove(pwf)
        os.remove(outf)
        os.remove(codef)
        crypto_busy = false
        flog("crypto: timeout mode=" .. mode)
        status_info("加解密超时（120 秒），已放弃")
        return
      end
      coroutine.yield(0.05)
    end
  end)
end

crypto_op = function(mode)
  if crypto_busy then
    status_info("加解密进行中，请稍候")
    return
  end
  local dv = core.active_view
  if not (dv and dv.doc) then
    status_info(mode == "enc" and "加密：请先在编辑区打开脚本"
      or "解密：请先在编辑区打开加密脚本")
    return
  end
  local doc = dv.doc
  local text = doc:get_text(1, 1, #doc.lines + 1, 1)
  if mode == "enc" then
    if text:find("GSPRO%-LUA%-ENC%-") then
      status_info("当前脚本已是加密格式")
      return
    end
    if not has_crypto_exe() then
      status_info("加密需要 crypto.exe（缺失，可能被杀毒软件隔离）")
      return
    end
    core.command_view:enter("加密密码（6～15 位）", {
      show_suggestions = false,
      submit = function(pwd)
        -- 按字符计数（中英文各算1位），utf8.codes 在本文件已有活用例
        local n = 0
        local okc = pcall(function()
          for _ in utf8.codes(pwd) do n = n + 1 end
        end)
        if not okc then n = #pwd end
        if n < 6 or n > 15 then
          status_info("密码需 6～15 位（按字符计，中英文均可）")
          return
        end
        if crypto_busy then status_info("加解密进行中，请稍候") return end
        local d2 = dv.doc
        if not d2 then status_info("原脚本标签已关闭") return end
        text = d2:get_text(1, 1, #d2.lines + 1, 1)
        if text:find("GSPRO%-LUA%-ENC%-") then
          status_info("当前脚本已是加密格式")
          return
        end
        start_crypto_async("enc", text, dv, pwd, "已加密，明文密码见日志页签")
      end,
    })
  else
    if not text:find("GSPRO%-LUA%-ENC%-") then
      status_info("当前内容不是加密格式（GSPRO-LUA-ENC-1）")
      return
    end
    core.command_view:enter("解密密码", {
      show_suggestions = false,
      submit = function(pwd)
        if crypto_busy then status_info("加解密进行中，请稍候") return end
        local d2 = dv.doc
        if not d2 then status_info("原脚本标签已关闭") return end
        text = d2:get_text(1, 1, #d2.lines + 1, 1)
        if not text:find("GSPRO%-LUA%-ENC%-") then
          status_info("当前内容不是加密格式（GSPRO-LUA-ENC-1）")
          return
        end
        if has_crypto_exe() then
          start_crypto_async("dec", text, dv, pwd, "已解密")
          return
        end
        -- exe 缺席：ps1 同步兜底（只解不加）
        local out, err = run_ps1("dec", text, pwd)
        if not out then
          status_info("解密失败：密码错误或内容损坏（" .. tostring(err) .. "）")
          return
        end
        replace_buffer(dv, out)
        status_info("已解密" .. (save_doc_quiet(dv) and "，已自动保存"
          or "（新文件未存过盘，Ctrl+S 另存）"))
      end,
    })
  end
end

-- ---------------------------------------------------------------------------
-- 文件树右键加解密：文件已打开 → 委托文档通道(assa:encrypt/decrypt)；
-- 文件未打开 → 磁盘通道：crypto.exe 直改文件，若文档开着且未手改则同步替换。
-- ---------------------------------------------------------------------------
local assa_tree_crypto_file -- 前向声明（闭包内互相调用必须同作用域可见，否则 strict 拦）
assa_tree_crypto_op = function(mode)
  local oktv, tv = pcall(require, "plugins.treeview")
  if not (oktv and type(tv) == "table") then return end
  local item = tv.hovered_item or tv.selected_item
  if not item or item.type ~= "file" then return end
  local path = item.abs_filename
  if not path or path:sub(-4):lower() ~= ".lua" then
    status_info("加解密仅支持 .lua 文件")
    return
  end
  local dv = core.active_view
  local open_path = nil
  if dv and dv.doc then
    local p = dv.doc.abs_filename
    if type(p) == "function" then
      local ok2, v = pcall(p, dv.doc)
      p = ok2 and v or nil
    end
    open_path = p
  end
  if open_path == path then
    if mode == "enc" then command.perform("assa:encrypt") else command.perform("assa:decrypt") end
    return
  end
  assa_tree_crypto_file(mode, path)
end

-- 磁盘通道：提示密码 → crypto.exe 以文件为输入输出 → 写回原文件
assa_tree_crypto_file = function(mode, path)
  if crypto_busy then status_info("加解密进行中，请稍候") return end
  local base = USERDIR .. PATHSEP .. "crypto_tmpf"
  local inf, pwf, outf, codef = base .. "_in.tmp", base .. "_pwd.tmp", base .. "_out.tmp", base .. "_out.tmp.code"
  local orig = nil
  local rf = io.open(path, "rb")
  if not rf then status_info("加解密：文件不可读") return end
  orig = rf:read("*a")
  rf:close()
  -- 头行 CRLF 归一同文档通道（crypto.exe 死匹配 \n 会 bad header）
  local norm_head = function(s)
    return (s:gsub("^GSPRO%-LUA%-ENC%-1\r?\n", "GSPRO-LUA-ENC-1\n", 1))
  end
  if mode == "dec" then orig = norm_head(orig) end

  local function run_backend(pwd)
    if crypto_busy then status_info("加解密进行中，请稍候") return end
    local f = io.open(inf, "wb")
    if not f then status_info("加解密：临时文件不可写") return end
    f:write(orig)
    f:close()
    f = io.open(pwf, "wb")
    f:write(pwd)
    f:close()
    os.remove(outf)
    os.remove(codef)
    local cmd = '"' .. crypto_exe .. '" ' .. mode .. ' "' .. inf .. '" "' .. outf .. '" "' .. pwf .. '"'
    local okc, proc = pcall(function() return process.start(cmd) end)
    if not okc or not proc then
      os.remove(inf)
      os.remove(pwf)
      status_info("加解密：无法启动 crypto.exe（被杀毒软件拦截？）")
      flog("crypto_path: launch failed: " .. tostring(proc))
      return
    end
    crypto_busy = true
    status_info(mode == "enc" and "加密中…（后台运行，界面不冻结）"
      or "解密中…（后台运行，界面不冻结）")
    local t0 = system.get_time()
    core.add_thread(function()
      while true do
        -- 排空子进程管道(默认仅 2KB 缓冲, 写满会把后端卡死); proc 持引用防 GC 杀
        pcall(proc.read_stdout, proc)
        pcall(proc.read_stderr, proc)
        local cf = io.open(codef, "rb")
        local cv = cf and cf:read("*a")
        if cf then cf:close() end
        if cv and #cv > 0 then
          local ok = (cv:sub(1, 1) == "0")
          local out = nil
          if ok then
            local rf2 = io.open(outf, "rb")
            out = rf2 and rf2:read("*a")
            if rf2 then rf2:close() end
          end
          os.remove(inf)
          os.remove(pwf)
          os.remove(outf)
          os.remove(codef)
          crypto_busy = false
          if not ok then
            local msg = cv:match("^1%s*(.*)") or ""
            if mode == "dec" and (msg == "bad mac" or msg == "") then
              status_info("解密失败：密码错误或内容损坏")
            elseif mode == "dec" then
              status_info("解密失败：" .. msg)
            else
              status_info("加密失败：" .. (msg ~= "" and msg or "后端错误"))
            end
          elseif not out or out == "" then
            status_info("后端异常：未产出结果")
          else
            local wf = io.open(path, "wb")
            if not wf then
              status_info("完成，但原文件被占用，写回失败")
            else
              wf:write(out)
              wf:close()
              -- 文档同步：该文件已打开且内容与操作前一致 → 替换并保存
              local dv2 = core.active_view
              if dv2 and dv2.doc then
                local p = dv2.doc.abs_filename
                if type(p) == "function" then
                  local ok2, v = pcall(p, dv2.doc)
                  p = ok2 and v or nil
                end
                if p == path then
                  local now = dv2.doc:get_text(1, 1, #dv2.doc.lines + 1, 1)
                  if norm_head(now) == orig then
                    replace_buffer(dv2, out)
                    save_doc_quiet(dv2)
                    status_info((mode == "enc" and "已加密，明文密码见日志页签" or "已解密")
                      .. "，已同步打开的文档")
                  else
                    status_info("完成，但脚本内容已被编辑，未替换（请重新操作）")
                  end
                  return
                end
              end
              if mode == "enc" then
                core.log("%s", "[加解密] 加密完成，明文密码（务必另行保存，丢失将无法查看源码）：见输入")
              end
              status_info(mode == "enc" and "已加密，明文密码见日志页签" or "已解密")
            end
          end
          return
        end
        if system.get_time() - t0 > CRYPTO_TIMEOUT then
          os.remove(inf)
          os.remove(pwf)
          os.remove(outf)
          os.remove(codef)
          crypto_busy = false
          flog("crypto_path: timeout mode=" .. mode)
          status_info("加解密超时（120 秒），已放弃")
          return
        end
        coroutine.yield(0.05)
      end
    end)
  end

  if mode == "enc" then
    if not has_crypto_exe() then
      status_info("加密需要 crypto.exe（缺失，可能被杀毒软件隔离）")
      return
    end
    core.command_view:enter("加密密码（6～15 位）", {
      show_suggestions = false,
      submit = function(pwd)
        -- 按字符计数（中英文各算1位），与文档通道同规则
        local n = 0
        local okc = pcall(function()
          for _ in utf8.codes(pwd) do n = n + 1 end
        end)
        if not okc then n = #pwd end
        if n < 6 or n > 15 then
          status_info("密码需 6～15 位（按字符计，中英文均可）")
          return
        end
        run_backend(pwd)
      end,
    })
  else
    core.command_view:enter("解密密码", {
      show_suggestions = false,
      submit = function(pwd)
        run_backend(pwd)
      end,
    })
  end
end
-- ---------------------------------------------------------------------------
local MODE_BTNS = {
  { t = "lua", mode = "lua" },
  { t = "asc", mode = "asc" },
  { t = "运行", cmd = "assa:run-script" },
  { t = "停止", cmd = "assa:stop-script" },
}

-- 运行/停止用语义色键（暗色系专用色调）
local BTN_COLORS = {
  ["assa:run-script"] = {
    bg = { 40, 116, 62, 255 }, fg = { 235, 255, 238, 255 }, bd = { 88, 176, 108, 255 },
  },
  ["assa:stop-script"] = {
    bg = { 152, 50, 46, 255 }, fg = { 255, 236, 234, 255 }, bd = { 212, 104, 94, 255 },
  },
}

-- lua / asc 各配一种前景色：选中（on）与未选（off）两档
local MODE_COLORS = {
  lua = {
    on  = { bg = { 36, 86, 156, 255 }, fg = { 232, 242, 255, 255 }, bd = { 96, 148, 226, 255 } },
    off = { bg = { 30, 46, 70, 255 },  fg = { 152, 176, 210, 255 }, bd = { 70, 100, 150, 255 } },
  },
  asc = {
    on  = { bg = { 116, 74, 156, 255 }, fg = { 246, 236, 255, 255 }, bd = { 176, 128, 224, 255 } },
    off = { bg = { 58, 44, 74, 255 },   fg = { 176, 156, 200, 255 }, bd = { 110, 85, 145, 255 } },
  },
}

local ModeStripView = View:extend()

function ModeStripView:get_name() return "语言" end

function ModeStripView:new()
  ModeStripView.super.new(self)
  self.target_y = 32 * SCALE
  self.size.y = 32 * SCALE
  self.hover = nil
end

function ModeStripView:set_target_size(axis, value)
  if axis == "y" then
    self.target_y = math.floor(value)
    self.size.y = self.target_y
  end
  return true
end

function ModeStripView:on_scale_change(new, prev)
  if prev and prev > 0 then
    self.target_y = self.target_y / prev * new
    self.size.y = self.size.y / prev * new
  end
end

function ModeStripView:update()
  self:move_towards(self.size, "y", self.target_y)
  ModeStripView.super.update(self)
end

function ModeStripView:get_rects()
  local font = btn_font()
  local h = font:get_height() + 8 * SCALE
  local y = self.position.y + (self.size.y - h) / 2
  local pad = 8 * SCALE
  local gap = 6 * SCALE
  local out = {}
  -- [lua][asc] 左起
  local x = self.position.x + pad
  for i = 1, 2 do
    local b = MODE_BTNS[i]
    local w = font:get_width(b.t) + 16 * SCALE
    out[i] = { x = x, y = y, w = w, h = h }
    x = x + w + gap
  end
  -- [运行][停止] 靠本行最右
  local w3 = font:get_width(MODE_BTNS[3].t) + 16 * SCALE
  local w4 = font:get_width(MODE_BTNS[4].t) + 16 * SCALE
  local xr = self.position.x + self.size.x - pad - w4 - gap - w3
  out[3] = { x = xr, y = y, w = w3, h = h }
  out[4] = { x = xr + w3 + gap, y = y, w = w4, h = h }
  return out
end

function ModeStripView:on_mouse_pressed(button, x, y, clicks)
  if ModeStripView.super.on_mouse_pressed(self, button, x, y, clicks) then
    return true
  end
  if button ~= "left" then return false end
  for i, r in ipairs(self:get_rects()) do
    if x >= r.x and x < r.x + r.w and y >= r.y and y < r.y + r.h then
      local b = MODE_BTNS[i]
      if b.mode then
        if script_mode ~= b.mode then switch_mode(b.mode) end
      elseif b.cmd then
        command.perform(b.cmd)
      end
      core.redraw = true
      return true
    end
  end
  return false
end

function ModeStripView:on_mouse_moved(x, y, dx, dy)
  ModeStripView.super.on_mouse_moved(self, x, y, dx, dy)
  local h = nil
  for i, r in ipairs(self:get_rects()) do
    if x >= r.x and x < r.x + r.w and y >= r.y and y < r.y + r.h then
      h = i
      break
    end
  end
  if h ~= self.hover then
    self.hover = h
    core.redraw = true
  end
end

function ModeStripView:on_mouse_left()
  ModeStripView.super.on_mouse_left(self)
  self.hover = nil
end

function ModeStripView:draw()
  self:draw_background(style.background2) -- 与上方工具栏同色，视觉连成一体
  local font = btn_font()
  local fh = font:get_height()
  for i, r in ipairs(self:get_rects()) do
    local b = MODE_BTNS[i]
    local active = b.mode and (script_mode == b.mode)
    local hovered = (self.hover == i)
    local bc = color_btn_on and b.cmd and BTN_COLORS[b.cmd] or nil
    local mc = color_btn_on and b.mode and MODE_COLORS[b.mode] or nil
    local pal = nil
    if mc then
      pal = (active or hovered) and mc.on or mc.off
    elseif bc then
      pal = bc
    end
    if b.cmd and pal then
      -- 运行/停止：菜色开=语义色（绿运行/红停止），关=中性暗色
      draw_round_rect(r.x - 1, r.y - 1, r.w + 2, r.h + 2, 5 * SCALE, pal.bd)
      draw_round_rect(r.x, r.y, r.w, r.h, 4 * SCALE, pal.bg)
    elseif b.cmd then
      -- 中性暗色（白边白字，悬停深底）
      if hovered then
        draw_round_rect(r.x, r.y, r.w, r.h, 4 * SCALE, style.selection)
      else
        draw_round_rect(r.x - 1, r.y - 1, r.w + 2, r.h + 2, 5 * SCALE, style.line)
        draw_round_rect(r.x, r.y, r.w, r.h, 4 * SCALE, style.background3)
      end
    elseif pal then
      draw_round_rect(r.x - 1, r.y - 1, r.w + 2, r.h + 2, 5 * SCALE, pal.bd)
      draw_round_rect(r.x, r.y, r.w, r.h, 4 * SCALE, pal.bg)
    elseif active then
      draw_round_rect(r.x, r.y, r.w, r.h, 4 * SCALE, style.selection)
    else
      draw_round_rect(r.x - 1, r.y - 1, r.w + 2, r.h + 2, 5 * SCALE, style.line)
      draw_round_rect(r.x, r.y, r.w, r.h, 4 * SCALE,
        hovered and style.background3 or style.background2)
    end
    local tw = font:get_width(b.t)
    local color = (pal and pal.fg)
      or (b.cmd and style.text)
      or ((active or hovered) and style.text or style.dim)
    renderer.draw_text(font, b.t, r.x + (r.w - tw) / 2, r.y + (r.h - fh) / 2, color)
  end
end

-- ---------------------------------------------------------------------------
-- 顶部：菜单条视图（点击标签弹下拉，浮层走 defer_draw 压最上层）
-- ---------------------------------------------------------------------------
local MenuBarView = View:extend()

function MenuBarView:get_name() return "菜单" end

function MenuBarView:new()
  MenuBarView.super.new(self)
  self.open_idx = nil
  self.hover_idx = nil
  self.dbg_hover = nil
  self.size.y = style.font:get_height() + style.padding.y * 2
end

function MenuBarView:on_scale_change(new, prev)
  if prev and prev > 0 then
    self.size.y = self.size.y / prev * new
  end
end

function MenuBarView:update()
  -- 悬停自动下拉：指在标签上 0.2s 后开启（放 update 里，鼠标停着不动也能触发）
  if not self.open_idx and self.hover_open_i then
    if system.get_time() - self.hover_open_t >= 0.2 then
      self:open_menu(self.hover_open_i)
      self.hover_open_i, self.hover_open_t = nil, nil
    end
  end
  self:move_towards(self.size, "y", style.font:get_height() + style.padding.y * 2)
  MenuBarView.super.update(self)
end

function MenuBarView:get_label_rects()
  local font = style.font
  local x = self.position.x + 8 * SCALE
  local y, h = self.position.y, self.size.y
  local rects = {}
  for i, m in ipairs(menus) do
    local w = font:get_width(m.label) + 16 * SCALE
    rects[i] = { x = x, y = y, w = w, h = h }
    x = x + w
  end
  return rects
end

function MenuBarView:label_at(px, py)
  if py < self.position.y or py >= self.position.y + self.size.y then return nil end
  local rects = self:get_label_rects()
  for i = 1, #rects do
    local r = rects[i]
    if px >= r.x and px < r.x + r.w then return i end
  end
  return nil
end

-- 菜单行开关宽度（供 get_debug_rects 与 draw_menu_switch 共用）
local function menu_switch_w(font, label)
  local sq = font:get_height() * 0.7
  return 5 * SCALE + sq + 4 * SCALE + font:get_width(label) + 5 * SCALE
end

function MenuBarView:get_debug_rects()
  local font = btn_font()
  local rects = {}
  local labels = self:get_label_rects()
  local x = self.position.x
  if #labels > 0 then
    local lr = labels[#labels]
    -- 与菜单标签隔开一段（原 2 字基准），再整体右移 5 个中文字（按正文字号字宽）
    local cwb = style.font:get_width("字")
    -- 2026-10-20：调试 6 件套整体左移两个标准按钮的宽度（用户要求）
    local btn_w = font:get_width("运行") + 14 * SCALE
    x = lr.x + lr.w + 24 * SCALE + cwb * 7 - btn_w * 2
  end
  local h = font:get_height() + 6 * SCALE
  local y = self.position.y + (self.size.y - h) / 2
  for i, b in ipairs(DEBUG_BTNS) do
    local w
    if i == 1 then
      w = menu_switch_w(font, "调试") -- 钮1=开关样式: 方块+文字
    else
      w = font:get_width(b.t) + 14 * SCALE
    end
    rects[i] = { x = x, y = y, w = w, h = h }
    -- 2026-10-20：按钮间距与右上角开关组一致（8px，原来是"5px + 一个中文字宽"）
    x = x + w + 8 * SCALE
  end
  return rects
end

function MenuBarView:debug_at(px, py)
  local rects = self:get_debug_rects()
  for i = 1, #rects do
    local r = rects[i]
    if px >= r.x and px < r.x + r.w and py >= r.y and py < r.y + r.h then
      return i
    end
  end
  return nil
end

-- ---------------------------------------------------------------------------
-- 菜单行开关（菜色 / 缩进参考）：共用命中与绘制，样式完全一致——
-- 钮体两态恒暗（悬停提亮）、方块 0.7 字高居中不出界、点亮=方块填强调色、
-- 熄灭=方块描边镂空；字体与方块亮度永久高亮（用户 2026-10-16 定稿）。
-- ---------------------------------------------------------------------------

-- 菜色开关按钮：固定在整个菜单行最右端（与调试组同高、垂直居中）
function MenuBarView:get_colorbtn_rect()
  local font = btn_font()
  local w = menu_switch_w(font, "菜色")
  local h = font:get_height() + 6 * SCALE
  local y = self.position.y + (self.size.y - h) / 2
  local x = self.position.x + self.size.x - w - 8 * SCALE
  return { x = x, y = y, w = w, h = h }
end

-- 缩进参考开关：紧贴菜色左侧（同高、同规格，间距与右缘一致）
function MenuBarView:get_guidesbtn_rect()
  local cr = self:get_colorbtn_rect()
  if not cr then return nil end
  local font = btn_font()
  local w = menu_switch_w(font, "参考")
  return { x = cr.x - 8 * SCALE - w, y = cr.y, w = w, h = cr.h }
end

-- 悬浮开关：紧贴缩进参考左侧（同高、同规格）
function MenuBarView:get_hoverbtn_rect()
  local gr = self:get_guidesbtn_rect()
  if not gr then return nil end
  local font = btn_font()
  local w = menu_switch_w(font, "悬浮")
  return { x = gr.x - 8 * SCALE - w, y = gr.y, w = w, h = gr.h }
end

function MenuBarView:switchbtn_at(r, px, py)
  if r and px >= r.x and px < r.x + r.w and py >= r.y and py < r.y + r.h then
    return true
  end
  return false
end

function MenuBarView:colorbtn_at(px, py)
  return self:switchbtn_at(self:get_colorbtn_rect(), px, py)
end

function MenuBarView:guidesbtn_at(px, py)
  return self:switchbtn_at(self:get_guidesbtn_rect(), px, py)
end

function MenuBarView:hoverbtn_at(px, py)
  return self:switchbtn_at(self:get_hoverbtn_rect(), px, py)
end

-- 缩进参考当前开关态（code_fold 经 config 挂出；未加载时按关处理）
local function guides_enabled()
  if config.assa_guides_enabled then
    local ok, v = pcall(config.assa_guides_enabled)
    if ok then return not not v end
  end
  return false
end

-- 单个开关的完整绘制（r=矩形 label=文字 on=开关态 hovered=悬停）
-- local 版供工具栏三面板开关复用；方法壳保留给菜单条原有调用
local function draw_menu_switch(r, label, on, hovered)
  if not r then return end
  draw_round_rect(r.x - 1, r.y - 1, r.w + 2, r.h + 2, 5 * SCALE,
    hovered and style.text or style.line)
  draw_round_rect(r.x, r.y, r.w, r.h, 4 * SCALE,
    hovered and style.selection or style.background3)
  local cfont = btn_font()
  local fh = cfont:get_height()
  local sq = fh * 0.7
  local sx = r.x + 5 * SCALE
  local sy = r.y + (r.h - sq) / 2
  if on then
    renderer.draw_rect(sx, sy, sq, sq, style.accent)
  else
    -- 描边永久高亮（不随悬停变化）
    renderer.draw_rect(sx, sy, sq, sq, style.text)
    renderer.draw_rect(sx + SCALE, sy + SCALE, sq - 2 * SCALE, sq - 2 * SCALE,
      hovered and style.selection or style.background3)
  end
  -- 字体亮度永久高亮（不随开/关、悬停变暗）
  renderer.draw_text(cfont, label, sx + sq + 4 * SCALE,
    r.y + (r.h - fh) / 2, style.text)
end

function MenuBarView:draw_menu_switch(r, label, on, hovered)
  draw_menu_switch(r, label, on, hovered)
end

function MenuBarView:open_menu(i)
  local r = self:get_label_rects()[i]
  self.open_idx = i
  self.leave_t = nil
  if not menubar_menu:show(r.x, r.y + r.h) then
    self.open_idx = nil
  end
  core.redraw = true
end

function MenuBarView:close_menu()
  if self.open_idx then
    self.open_idx = nil
    self.leave_t = nil
    menubar_menu:hide()
    core.redraw = true
  end
end

function MenuBarView:on_mouse_pressed(button, x, y, clicks)
  if MenuBarView.super.on_mouse_pressed(self, button, x, y, clicks) then
    return true
  end
  if button ~= "left" then return false end
  local i = self:label_at(x, y)
  if i then
    if self.open_idx == i then
      self:close_menu()
      self.hover_block = true -- 手动点关：鼠标还停在该标签上，别被悬停计时重开
    else
      self:open_menu(i)
    end
    return true
  end
  local d = self:debug_at(x, y)
  if d then
    command.perform(DEBUG_BTNS[d].c)
    return true
  end
  if self:colorbtn_at(x, y) then
    command.perform("assa:color-btn-toggle")
    return true
  end
  if self:guidesbtn_at(x, y) then
    if command.is_valid("guides:toggle") then
      command.perform("guides:toggle")
    end
    return true
  end
  if self:hoverbtn_at(x, y) then
    command.perform("assa:hover-toggle")
    return true
  end
  return false
end

function MenuBarView:on_mouse_moved(x, y, dx, dy)
  MenuBarView.super.on_mouse_moved(self, x, y, dx, dy)
  local i = self:label_at(x, y)
  local d = (i == nil) and self:debug_at(x, y) or nil
  local cb = (i == nil and d == nil) and self:colorbtn_at(x, y) or false
  local gb = (i == nil and d == nil and not cb) and self:guidesbtn_at(x, y) or false
  local hb = (i == nil and d == nil and not cb and not gb)
    and self:hoverbtn_at(x, y) or false
  if i ~= self.hover_idx or d ~= self.dbg_hover or cb ~= self.cb_hover
      or gb ~= self.gb_hover or hb ~= self.hb_hover then
    self.hover_idx = i
    self.dbg_hover = d
    self.cb_hover = cb
    self.gb_hover = gb
    self.hb_hover = hb
    core.redraw = true
  end
  -- 顶部按钮悬浮说明（菜单标签 i 不管 —— 用户只给按钮/开关加）
  local tip = nil
  if d then
    local b = DEBUG_BTNS[d]
    tip = b and tip_of(b.c, BTN_TIPS[b.c]) or nil
  elseif hb then
    tip = BTN_TIPS["__hover"]
  elseif gb then
    tip = BTN_TIPS["__guides"]
  elseif cb then
    tip = BTN_TIPS["__color"]
  end
  set_tip("menubar", tip, x, y)
  -- 自动下拉：已开 → 鼠标滑到其它标签立即切换（旧收新开）；未开 → 悬停 0.2s 计时
  if self.open_idx then
    self.hover_open_i, self.hover_open_t = nil, nil
    if i and i ~= self.open_idx then
      self:open_menu(i)
    end
  elseif i then
    if self.hover_block then return end
    if self.hover_open_i ~= i then
      self.hover_open_i = i
      self.hover_open_t = system.get_time()
    end
  else
    self.hover_open_i, self.hover_open_t = nil, nil
    self.hover_block = nil -- 离开标签后解除“手动关闭”封锁
  end
end

function MenuBarView:on_mouse_left()
  MenuBarView.super.on_mouse_left(self)
  self.hover_idx = nil
  self.cb_hover = nil
  self.gb_hover = nil
  self.hb_hover = nil
  self.hover_open_i, self.hover_open_t = nil, nil
  self.hover_block = nil
end

function MenuBarView:draw()
  self:draw_background(style.background)
  local font = style.font
  local fh = font:get_height()
  for i, r in ipairs(self:get_label_rects()) do
    if self.open_idx == i then
      renderer.draw_rect(r.x, r.y, r.w, r.h, style.selection)
    elseif self.hover_idx == i then
      renderer.draw_rect(r.x, r.y, r.w, r.h, style.background3)
    end
    renderer.draw_text(font, menus[i].label, r.x + 8 * SCALE,
      r.y + (r.h - fh) * 0.5, style.text)
  end
  -- 右侧调试按钮组：钮1=调试开关用 draw_menu_switch 同款(方块+文字)，
  -- 钮2-6=彩色/中性按钮
  for i, b in ipairs(self:get_debug_rects()) do
    local hovered = (self.dbg_hover == i)
    local bfont = btn_font()
    local bfh = bfont:get_height()
    local label = DEBUG_BTNS[i].t
    local tw = bfont:get_width(label)
    if i == 1 then
      -- 钮1 = 调试总开关：参考同款样式(小方块指示灯+文字)
      local on = (label == "调试·开")
      self:draw_menu_switch(b, "调试", on, hovered)
    else
    local pal = color_btn_on and DEBUG_BTNS[i].col or nil
    if pal then
      draw_round_rect(b.x - 1, b.y - 1, b.w + 2, b.h + 2, 5 * SCALE,
        hovered and style.text or pal.bd)
      draw_round_rect(b.x, b.y, b.w, b.h, 4 * SCALE, pal.bg)
      renderer.draw_text(bfont, label, b.x + (b.w - tw) / 2,
        b.y + (b.h - bfh) / 2, pal.fg)
    else
      if hovered then
        draw_round_rect(b.x, b.y, b.w, b.h, 4 * SCALE, style.selection)
      else
        draw_round_rect(b.x - 1, b.y - 1, b.w + 2, b.h + 2, 5 * SCALE, style.line)
        draw_round_rect(b.x, b.y, b.w, b.h, 4 * SCALE, style.background3)
      end
      renderer.draw_text(bfont, label, b.x + (b.w - tw) / 2,
        b.y + (b.h - bfh) / 2, style.text)
    end
    end -- i==1 调试开关 else 彩色按钮
  end
  -- 开关组（悬浮 / 缩进参考在左、菜色在右）：共用 draw_menu_switch，同款同大小，
  -- 点亮=仅小方块填充强调色（钮体保持暗色），熄灭=方块描边镂空。
  self:draw_menu_switch(self:get_hoverbtn_rect(), "悬浮",
    hover_btn_on, self.hb_hover)
  self:draw_menu_switch(self:get_guidesbtn_rect(), "参考",
    guides_enabled(), self.gb_hover)
  self:draw_menu_switch(self:get_colorbtn_rect(), "菜色",
    color_btn_on, self.cb_hover)
  menubar_menu:draw()
end

-- ---------------------------------------------------------------------------
-- 左上：命令树视图
-- ---------------------------------------------------------------------------
-- 过滤框配色：随主题明暗自适应（暗色主题深框内嵌，亮色主题白底浅线）
local function filter_box_colors()
  local tb = style.background or { 24, 24, 24, 255 }
  local dark = (tb[1] * 0.299 + tb[2] * 0.587 + tb[3] * 0.114) < 128
  if dark then
    return { common.color "#171717" }, { common.color "#2E2E2E" }
  end
  return { common.color "#FFFFFF" }, { common.color "#DDDDDD" }
end

local CmdTreeView = View:extend()

function CmdTreeView:get_name() return "命令" end

function CmdTreeView:new()
  CmdTreeView.super.new(self)
  self.scrollable = true
  self.size.x = 250 * SCALE
  self.rows = nil
  self.hover = nil
  self.filter = ""
  self.filter_focus = false
  self.ime_text = ""
end

function CmdTreeView:set_target_size(axis, value)
  if axis == "x" then self.size.x = math.floor(value) end
  return true
end

function CmdTreeView:on_scale_change(new, prev)
  self.rows = nil
  if prev and prev > 0 then
    self.size.x = self.size.x / prev * new
  end
end

function CmdTreeView:filter_bar_height()
  return style.font:get_height() + style.padding.y * 2
end

function CmdTreeView:set_filter(s)
  if s == self.filter then return end
  self.filter = s
  self.rows = nil
  self.scroll.to.y = 0
  self.scroll.y = 0
  core.redraw = true
end

function CmdTreeView:on_text_input(text)
  if not text or text == "" then return end
  self.filter_focus = true
  self.ime_text = ""
  self:set_filter(self.filter .. text)
end

function CmdTreeView:on_ime_text_editing(text)
  self.ime_text = text or ""
  core.redraw = true
end

function CmdTreeView:draw_filter_bar(nitems)
  local font = style.font
  local x, y, w, h = self.position.x, self.position.y, self.size.x,
                     self:filter_bar_height()
  local box_bg, box_line = filter_box_colors()
  renderer.draw_rect(x, y, w, h, box_bg)
  renderer.draw_rect(x, y + h - 1, w, 1, box_line)
  local pad = 8 * SCALE
  local iy = y + (h - font:get_height()) * 0.5
  local text = self.filter ~= "" and self.filter or "输入以过滤…"
  local color = self.filter ~= "" and style.text or style.dim
  local avail = w - pad * 2 - 4 * SCALE
  while #text > 0 and font:get_width(text) > avail do
    local ok2, p = pcall(utf8.offset, text, 2)
    text = (ok2 and p) and text:sub(p) or text:sub(2)
  end
  renderer.draw_text(font, text, x + pad, iy, color)
  local tx = x + pad + font:get_width(text)
  if self.ime_text and self.ime_text ~= "" then
    renderer.draw_text(font, self.ime_text, tx, iy, style.accent)
    tx = tx + font:get_width(self.ime_text)
  end
  if self.filter_focus then
    renderer.draw_rect(tx + 2 * SCALE, y + pad * 0.5, 1, h - pad, style.text)
  end
  if self.filter ~= "" then
    local cnt = string.format("%d/%d 项", nitems or 0, self.total_items or 0)
    renderer.draw_text(font, cnt, x + w - pad - font:get_width(cnt), iy,
                       style.dim)
  end
end

function CmdTreeView:get_rows()
  if not self.rows then
    self.rows = build_rows(self.filter)
    local n = 0
    for _, r in ipairs(self.rows) do
      if r.kind == "item" then n = n + 1 end
    end
    self.shown_items = n
    local t = 0
    for _, g in ipairs(groups) do t = t + #g.items end
    self.total_items = t
  end
  return self.rows
end

function CmdTreeView:get_scrollable_size()
  local total = 6 * SCALE + self:filter_bar_height()
  local rows = self:get_rows()
  for i = 1, #rows do total = total + rows[i].h end
  return math.max(total, self.size.y)
end

function CmdTreeView:get_row_at(x, y)
  if x < self.position.x or x >= self.position.x + self.size.x
     or y < self.position.y or y >= self.position.y + self.size.y then
    return nil
  end
  if y < self.position.y + self:filter_bar_height() then return nil end
  local yy = self.position.y - self.scroll.y + 4 * SCALE
      + self:filter_bar_height()
  for _, row in ipairs(self:get_rows()) do
    if y >= yy and y < yy + row.h then return row end
    yy = yy + row.h
  end
  return nil
end

function CmdTreeView:on_mouse_pressed(button, x, y, clicks)
  if CmdTreeView.super.on_mouse_pressed(self, button, x, y, clicks) then
    return true
  end
  local bh = self:filter_bar_height()
  if x >= self.position.x and x < self.position.x + self.size.x
     and y >= self.position.y and y < self.position.y + bh then
    self.filter_focus = true
    core.redraw = true
    return true
  end
  if button ~= "left" then return false end
  local row = self:get_row_at(x, y)
  if not row then return false end
  if row.kind == "group" then
    if self.filter == "" then -- 过滤时组保持展开，折叠点击不生效
      row.g.collapsed = not row.g.collapsed
      self.rows = nil
    end
  else
    sel.g, sel.it = row.g, row.it
    if clicks == 2 then
      if row.it.cmd then
        pcall(command.perform, row.it.cmd)
      elseif row.it.ins then
        local av = core.last_active_view
        if av and av.doc and av:is(DocView) then
          local ok = pcall(function()
            local l1, c1 = av.doc:get_selection()
            av.doc:insert(l1, c1, row.it.ins)
          end)
          status_info(ok and "已插入示例到编辑器" or "插入失败")
        else
          status_info("先在编辑器打开一个脚本，再双击插入")
        end
      end
    end
  end
  core.redraw = true
  return true
end

function CmdTreeView:on_mouse_moved(x, y, dx, dy)
  CmdTreeView.super.on_mouse_moved(self, x, y, dx, dy)
  self.mx, self.my = x, y -- 悬停提示框定位用
  local in_bar = y >= self.position.y
    and y < self.position.y + self:filter_bar_height()
  local cur = in_bar and "ibeam" or "arrow"
  if self.cursor ~= cur then
    self.cursor = cur
    core.request_cursor(cur)
  end
  local row = in_bar and nil or self:get_row_at(x, y)
  if row ~= self.hover then
    self.hover = row
    core.redraw = true
  end
end

function CmdTreeView:on_mouse_left()
  CmdTreeView.super.on_mouse_left(self)
  self.hover = nil
end

function CmdTreeView:draw()
  self:draw_background(style.background2)
  local font = style.font
  local fh = font:get_height()
  local pad = 8 * SCALE
  local x0, y0 = self:get_content_offset()
  local top, bottom = self.position.y, self.position.y + self.size.y
  local y = y0 + 4 * SCALE + self:filter_bar_height()
  local nitems = 0
  for _, row in ipairs(self:get_rows()) do
    if row.kind == "item" then nitems = nitems + 1 end
    if y + row.h > top and y < bottom then
      local cy = y + (row.h - fh) * 0.5
      if row.kind == "group" then
        if self.hover == row then
          renderer.draw_rect(self.position.x, y, self.size.x, row.h, style.background3)
        end
        renderer.draw_text(font, row.label, x0 + pad, cy, style.accent)
      else
        local is_sel = (sel.it == row.it)
        if is_sel then
          renderer.draw_rect(self.position.x, y, self.size.x, row.h, style.selection)
        elseif self.hover == row then
          renderer.draw_rect(self.position.x, y, self.size.x, row.h, style.background3)
        end
        local name = row.it.name
        local nfl = self.filter:lower()
        local nx = x0 + pad + 16 * SCALE
        if nfl ~= "" and name:lower():sub(1, #nfl) == nfl then
          -- 命中前缀用强调色标出（输入的字符 = 结果的首字符）
          local pre = name:sub(1, #nfl)
          renderer.draw_text(font, pre, nx, cy, style.accent)
          renderer.draw_text(font, name:sub(#nfl + 1),
            nx + font:get_width(pre), cy, style.text)
        else
          renderer.draw_text(font, name, nx, cy, style.text)
        end
      end
    end
    y = y + row.h
  end
  self:draw_scrollbar()
  self:draw_filter_bar(nitems)
  if self.filter ~= "" and nitems == 0 then
    local msg = "无匹配项"
    renderer.draw_text(font, msg,
      self.position.x + (self.size.x - font:get_width(msg)) * 0.5,
      self.position.y + self:filter_bar_height() + 10 * SCALE, style.dim)
  end
end

-- ---------------------------------------------------------------------------
-- 指令树悬停提示：鼠标指向指令条目时浮出介绍（分类+示例+说明+操作提示），
-- 替代原左下命令解释框。在 RootView:draw 末尾绘制（避开节点裁剪）。
-- ---------------------------------------------------------------------------
function CmdTreeView:draw_hover_tooltip()
  if not hover_btn_on then return end -- 悬浮总开关：关=树悬停提示一并不画
  local row = self.hover
  if not row or row.kind ~= "item" then return end
  local mx, my = self.mx, self.my
  if not mx then return end
  local it = row.it
  local font = style.font
  local pad = 8 * SCALE
  local maxw = 380 * SCALE
  local lines = {}
  lines[#lines + 1] = { "(" .. tostring(row.g and row.g.name or "") .. ") "
    .. tostring(it.name or ""), style.accent }
  if it.ins and it.ins ~= "" then
    for _, seg in ipairs(wrap_text(it.ins, maxw, font)) do
      lines[#lines + 1] = { seg, style.text }
    end
  end
  if it.desc and it.desc ~= "" then
    for _, seg in ipairs(wrap_text(it.desc, maxw, font)) do
      lines[#lines + 1] = { seg, style.text }
    end
  end
  local hint
  if it.cmd and command.map[it.cmd] then
    hint = "双击执行该命令"
  elseif it.ins and it.ins ~= "" then
    hint = "双击插入到代码"
  end
  if hint then lines[#lines + 1] = { hint, style.dim } end
  local lh = font:get_height() + 4 * SCALE
  local w, h = 0, #lines * lh + pad * 2
  for _, r in ipairs(lines) do
    local rw = font:get_width(r[1])
    if rw > w then w = rw end
  end
  w = w + pad * 2
  local x, y = mx + 14 * SCALE, my + 20 * SCALE
  local sw, sh = renderer.get_size()
  if x + w > sw - 6 then x = mx - 14 * SCALE - w end   -- 右缘翻到左侧
  if y + h > sh - 6 then y = my - 20 * SCALE - h end    -- 下缘翻到上方
  if x < 6 then x = 6 end
  if y < 6 then y = 6 end
  renderer.draw_rect(x, y, w, h, style.background3)
  local bc = style.line_number
  renderer.draw_rect(x, y, w, 1, bc)
  renderer.draw_rect(x, y + h - 1, w, 1, bc)
  renderer.draw_rect(x, y, 1, h, bc)
  renderer.draw_rect(x + w - 1, y, 1, h, bc)
  local ty = y + pad
  for _, r in ipairs(lines) do
    if r[1] ~= "" then renderer.draw_text(font, r[1], x + pad, ty, r[2]) end
    ty = ty + lh
  end
end

-- ---------------------------------------------------------------------------
-- ---------------------------------------------------------------------------
-- 底部：变量面板（步骤5）——左侧竖排 系统/用户 子页，右侧三列表格
-- ---------------------------------------------------------------------------
local WatchView = View:extend()

local SIDEBAR_W   = 70
local DIV_HIT      = 4   -- 分割线命中半宽（像素）
local COL_MIN      = 30  -- 列最小宽度
local SB_WIDTH     = 8   -- 变量页滚动条常态宽度（px）：全局主题 4px 太细易看漏
local SB_WIDTH_EXP = 16  -- 悬停展开宽度（px）：原生是 12px，这里给得更宽更好抓

function WatchView:get_name() return "变量" end

function WatchView:new()
  WatchView.super.new(self)
  self.scrollable = true
  -- 变量页专属滚动条粗细：只改本视图，不动全局主题（日志/编辑器/树照旧 4px）
  -- 常态 8px（不用悬停也看得见），悬停展开 16px（原生是 4→12）
  self.v_scrollbar.contracted_size = SB_WIDTH * SCALE
  self.v_scrollbar.expanded_size   = SB_WIDTH_EXP * SCALE
  self.tab = "usr"       -- "sys"=系统 / "usr"=用户
  self.expanded = {}     -- path → true（已展开）
  self.rows = {}         -- 当前页签的渲染行
  self.cols = { 80, 180, 100 } -- 作用域/变量名/类型 列宽（1.0 字号基准，值列占剩余）；缩放时 col_autoscale 按倍率换算
  self.drag_col = nil     -- 正在拖拽的列索引（1~3）
  self.drag_dx = 0        -- 拖拽起始偏移
end

-- 界面缩放时同步滚动条粗细（SCALE 变了，px 宽度要跟着变）
function WatchView:on_scale_change(new, prev)
  self.v_scrollbar.contracted_size = SB_WIDTH * SCALE
  self.v_scrollbar.expanded_size   = SB_WIDTH_EXP * SCALE
end

-- 列宽随 G2 字号等比缩放：默认列宽 {80,180,100} 是按 1.0 字号定的基准，
-- 字号放大后文字变宽、列边界不动会四列压叠（重到一起）。
-- 首次按当前倍率从基准换算；此后字号再变则按字体高度比例缩放当前列宽
-- （保住用户拖拽出的相对比例）。
function WatchView:col_autoscale()
  local f = self.assa_font or style.font
  local h = f:get_height()
  if h == self.font_h then return end
  local k
  if self.font_h and self.font_h > 0 then
    k = h / self.font_h
  else
    k = FONTS.g2_scale or 1
  end
  if k ~= 1 then
    for i = 1, #self.cols do
      self.cols[i] = math.max(COL_MIN, math.floor(self.cols[i] * k + 0.5))
    end
  end
  self.font_h = h
end

-- 各列左边界 x（表格区内，相对 tx），返回 {作用域左, 变量名左, 类型左, 值左}
function WatchView:col_xs()
  self:col_autoscale()
  local c = self.cols
  local pad = 4 * SCALE
  return pad, pad + c[1]*SCALE, pad + c[1]*SCALE + c[2]*SCALE, pad + c[1]*SCALE + c[2]*SCALE + c[3]*SCALE
end

-- 分割线 x（表格区内，相对 tx）：作用域|变量名、变量名|类型、类型|值
function WatchView:div_xs()
  self:col_autoscale()
  local c = self.cols
  local pad = 4 * SCALE
  return { pad + c[1]*SCALE, pad + c[1]*SCALE + c[2]*SCALE, pad + c[1]*SCALE + c[2]*SCALE + c[3]*SCALE }
end

function WatchView:rebuild()
  -- 2026-10-20 CPU 优化：数据没变就别重建行。
  -- 原来每帧都把整张变量表重新展开成行（调试时几百个变量 = 每帧几百个
  -- table 分配），变量页又是每帧都画 → 白烧 CPU。
  -- 用 core.assa_vars_ver 版本戳判断：只有数据真的换了才重建。
  local ver = core.assa_vars_ver or 0
  if self.rows and self.rows_ver == ver and self.rows_tab == self.tab then
    return self.rows
  end
  local v = core.assa_vars or { sys = {}, usr = {}, exp = {} }
  self.rows = {}
  local list = self.tab == "sys" and v.sys or v.usr
  -- 递归展开：多维表（表中表/数组套表）任意深度，已展开的层逐层铺开
  local function push(row)
    self.rows[#self.rows+1] = row
    if row.is_table and self.expanded[row.path] and v.exp[row.path] then
      for _, ch in ipairs(v.exp[row.path]) do
        local key = tostring(ch.key)
        -- C 端数字键自带方括号（如 [1]）：路径直接拼（C 端按 [idx] 走整数取值）；
        -- 字符串键用 "." 连
        local cp = (key:sub(1, 1) == "[") and (row.path .. key) or (row.path .. "." .. key)
        push({
          name = key, type = ch.type, scope = "—", value = ch.value,
          is_table = (ch.type == "table"), path = cp, indent = row.indent + 1,
        })
      end
    end
  end
  for _, var in ipairs(list) do
    push({
      name = var.name, type = var.type, scope = var.scope, value = var.value,
      is_table = (var.type == "table"),
      path = (var.scope == "local" and "local:" or "global:") .. var.name,
      indent = 0,
    })
  end
  -- 记下本次版本戳/页签：数据没变时下次直接返回缓存行（2026-10-20 CPU 优化）
  self.rows_ver = core.assa_vars_ver or 0
  self.rows_tab = self.tab
end

function WatchView:get_row_height()
  -- 用面板自身字体（assa_font）：draw 处于 font_swap 内 style.font 被置为
  -- assa_font，点击/滚动在 swap 外仍是原字体——两处必须同一把尺子，
  -- 否则行高不一致、点击行号随行数线性错位（+ 号越点越偏）。
  local f = self.assa_font or style.font
  return f:get_height() + 4 * SCALE
end

-- 子页按钮高度随字体缩放：固定 30*SCALE 时，G2 字号放大后文字会挤出
-- 按钮、叠到下一页签上（字重到一起）
function WatchView:tab_h()
  local f = self.assa_font or style.font
  return math.max(30 * SCALE, f:get_height() + 10 * SCALE)
end

function WatchView:get_scrollable_size()
  self:rebuild()
  -- +1 行 = 固定表头：行内容从表头下开始滚，把表头也计入可滚总量——
  -- 否则按"总高-视口高"夹紧时，最后一行永远差一个表头高滚不进来
  return (#self.rows + 1) * self:get_row_height()
end

function WatchView:draw()
  self:draw_background(style.background)
  self:rebuild()
  local font = style.font
  local fh = font:get_height()
  local rh = self:get_row_height()
  local x0, y0 = self.position.x, self.position.y
  local w, h = self.size.x, self.size.y
  local sw = SIDEBAR_W * SCALE

  -- 左侧子页栏（从表头下一行开始）
  renderer.draw_rect(x0, y0, sw, h, style.background2)
  local tabs = { {id="sys", label="系统"}, {id="usr", label="用户"} }
  local th = self:tab_h()
  for i, tab in ipairs(tabs) do
    local ty = y0 + rh + (i - 1) * th
    local active = (self.tab == tab.id)
    if active then
      -- 选中态=暗色底（深色主题下 style.accent 是亮色块 #76BCFF，刺眼）。
      -- 取 style.selection —— 它就是"选中"的语义色，且本身是暗色：
      --   focus 主题 = #1C4449（深青绿，用户指定要的效果）
      --   vscode-dark = #264F78（深蓝，同为暗色选中态）
      -- 不用 background3：多个深色主题里它与 background2 同值，等于没选中。
      local sel = style.selection
      renderer.draw_rect(x0, ty, sw, th, sel)
      -- 左侧亮色标记条：整体保持暗色的同时，一眼看出选了哪个子页
      renderer.draw_rect(x0, ty, 3 * SCALE, th, style.accent)
    end
    local tw2 = font:get_width(tab.label)
    renderer.draw_text(font, tab.label,
      x0 + (sw - tw2) / 2, ty + (th - fh) / 2,
      active and style.text or style.dim)
  end

  -- 右侧表格
  local tx = x0 + sw
  local tw = w - sw
  local cols = { {"作用域", 0}, {"变量名", 0}, {"类型", 0}, {"值", 0} }
  local c1, c2, c3, c4 = self:col_xs()   -- 各列左边界（相对 tx）

  -- 数据行
  local sy = self.scroll.to.y
  for i, row in ipairs(self.rows) do
    local ry = y0 + rh + (i - 1) * rh - sy
    if ry + rh > y0 + rh and ry < y0 + h then
      if i % 2 == 0 then
        renderer.draw_rect(tx, ry, tw, rh, { 255, 255, 255, 8 })
      end
      local name = row.name
      if row.is_table then
        name = (self.expanded[row.path] and "[-] " or "[+] ") .. name
      end
      local ry2 = ry + 2 * SCALE
      renderer.draw_text(font, row.scope, tx + c1, ry2, style.dim)
      renderer.draw_text(font, name,      tx + c2 + (row.indent or 0) * 16 * SCALE, ry2, style.text)
      renderer.draw_text(font, row.type,  tx + c3, ry2, style.dim)
      renderer.draw_text(font, row.value, tx + c4, ry2, style.accent)
    end
  end

  -- 表头（行之后画：半行滚入表头区时被不透明表头盖住，行不越界）
  renderer.draw_rect(tx, y0, tw, rh, style.background2)
  for i, col in ipairs(cols) do
    local cxs = ({c1, c2, c3, c4})[i]
    renderer.draw_text(font, col[1], tx + cxs, y0 + 2 * SCALE, style.dim)
  end

  -- 列分割线（贯穿表头+数据区；在斑马行之后画，偶数行底色压不住它）
  local dxs = self:div_xs()
  for _, dx in ipairs(dxs) do
    renderer.draw_rect(tx + dx - 1, y0, 1, h, { 255, 255, 255, 30 })
  end

  -- 空状态
  if #self.rows == 0 then
    local msg = "暂停后显示变量"
    local mw = font:get_width(msg)
    renderer.draw_text(font, msg, tx + (tw - mw) / 2, y0 + (h - fh) / 2, style.dim)
  end

  -- 右缘滚动条（内容不满一屏自动隐藏；滑块/轨道/拖拽全在 View 基类）
  self:draw_vars_scrollbar()
end

-- 变量页专属滚动条绘制：8px 常态宽度 + 底轨常驻可见。
-- 框架原生：常态 4px 细条、轨道未悬停不画——变量页表格窄、条目密，4px
-- 极易看漏（实测用户判别不出来），故此处自绘：底轨恒显 + 8px 滑块，
-- 悬停时滑块提亮。几何仍取基类的 get_track_rect/get_thumb_rect，
-- 与命中判定/拖拽逻辑共用同一套坐标，不会错位。
function WatchView:draw_vars_scrollbar()
  local sb = self.v_scrollbar
  if not sb then return end
  local _, _, _, sh = sb:get_thumb_rect()   -- 滑块高 0 = 内容不满一屏 → 不画
  if sh == 0 then return end
  local tx, ty, tw, th = sb:get_track_rect()
  if th == 0 then return end
  local hovering = sb.hovering.thumb or sb.hovering.track or sb.dragging
  -- 底轨：常驻淡色
  local tc = style.scrollbar_track or style.scrollbar
  local track = { tc[1], tc[2], tc[3], math.floor((tc[4] or 255) * 0.45) }
  renderer.draw_rect(tx, ty, tw, th, track)
  -- 滑块：常态用 scrollbar 色，悬停用 scrollbar2（更亮）
  local sc = hovering and (style.scrollbar2 or style.scrollbar) or style.scrollbar
  local sx, sy, sw, sth = sb:get_thumb_rect()
  renderer.draw_rect(sx, sy, sw, sth, sc)
end

function WatchView:on_mouse_pressed(button, x, y, clicks)
  -- 滚动条优先：滑块/轨道的点击与拖拽交基类（返回真 = 事件已被滚动条吃掉）
  local sb = WatchView.super.on_mouse_pressed(self, button, x, y, clicks)
  if sb then return sb end
  if button ~= "left" then return end
  local x0, y0 = self.position.x, self.position.y
  local sw = SIDEBAR_W * SCALE

  -- 左侧子页点击
  if x >= x0 and x < x0 + sw then
    local rh = self:get_row_height()
    local idx = math.floor((y - y0 - rh) / self:tab_h()) + 1
    if idx == 1 then self.tab = "sys" elseif idx == 2 then self.tab = "usr" end
    core.redraw = true
    return true
  end

  -- 分割线拖拽：命中任一分割线 → 进入拖拽
  local tx = x0 + sw
  local dxs = self:div_xs()
  for i, dx in ipairs(dxs) do
    if math.abs(x - (tx + dx)) <= DIV_HIT * SCALE then
      self.drag_col = i
      self.drag_dx = x
      core.request_cursor("sizeh")
      return true
    end
  end

  -- 行点击（展开/折叠表）
  local rh = self:get_row_height()
  local row_idx = math.floor((y - y0 - rh + self.scroll.to.y) / rh) + 1
  if row_idx >= 1 and row_idx <= #self.rows then
    local row = self.rows[row_idx]
    if row.is_table then
      if self.expanded[row.path] then
        self.expanded[row.path] = nil
      elseif core.assa_expand_var and core.assa_expand_var(row.path) then
        -- 请求被受理才标记展开（被 busy 拒绝时保持 [+]，下次点击重试）
        self.expanded[row.path] = true
      end
      -- 展开/收起改变了行数 → 版本戳递增，强制重建行
      -- （否则上一处加的"数据没变就不重建"缓存会让 +/- 点了不刷新）
      core.assa_vars_ver = (core.assa_vars_ver or 0) + 1
      core.redraw = true
    end
    return true
  end

  return WatchView.super.on_mouse_pressed(self, button, x, y)
end

function WatchView:on_mouse_moved(px, py, ...)
  if self.drag_col then
    local dx = px - self.drag_dx
    self.drag_dx = px
    local i = self.drag_col
    self.cols[i] = math.max(COL_MIN, self.cols[i] + dx / SCALE)
    core.redraw = true
    return true
  end
  return WatchView.super.on_mouse_moved(self, px, py, ...)
end

function WatchView:on_mouse_released(button, x, y)
  if self.drag_col then
    self.drag_col = nil
    core.request_cursor(nil)
    core.redraw = true
    return true
  end
  return WatchView.super.on_mouse_released(self, button, x, y)
end

-- 滚轮滚动：基类 on_mouse_wheel 是空实现，不覆写则事件落到 keymap 的
-- 全局滚轮命令（滚的是编辑器）——鼠标停在变量页上就该滚变量页。
-- 但 ctrl 按住时必须放行（返回 false → init 接着跑 keymap.on_mouse_wheel，
-- 命中 ctrl+wheelup → assa:font-wheel-*，按光标处分组缩放本页 G2 字体；
-- 之前无条件 return true 把缩放事件吞了，变量页 Ctrl+滚轮因此失效）。
-- shift 同样放行给全局横向滚动。delta 正 = 向上；步长 3 行。
function WatchView:on_mouse_wheel(y, x)
  local mk = keymap.modkeys
  if mk and (mk["ctrl"] or mk["shift"]) then
    return false
  end
  self.scroll.to.y = self.scroll.to.y - y * 3 * self:get_row_height()
  self:clamp_scroll_position()
  core.redraw = true
  return true
end

-- ---------------------------------------------------------------------------
-- 底部：输出面板 + 断点面板（2026-10-23）
--   输出 = 游戏内 con() / log.* 的专属页（从"日志"里分出来，日志只剩插件消息）
--   断点 = 持久记录 user/bp_state.lua 的可视化（跨重启，含未打开的文件）
-- ---------------------------------------------------------------------------

-- 跳转口：断点页双击用。文件没打开就按记录里的路径打开它。
core.assa_goto_bp = function(key, line, doc)
  line = tonumber(line)
  if not line then return end
  if type(doc) ~= "table" and type(key) == "string" then
    local ok, d = pcall(core.open_doc, key)
    if ok and type(d) == "table" then doc = d end
  end
  if type(doc) ~= "table" or type(doc.lines) ~= "table" then return end
  if line < 1 or line > #doc.lines then return end
  local ok, view = pcall(core.root_view.open_doc, core.root_view, doc)
  if not ok or not view then return end
  local node = core.root_view:get_active_node()
  if node then node:set_active_view(view) end
  doc:set_selection(line, 1, line, 1)
  if view.scroll and view.get_line_height then
    local lh = view:get_line_height()
    view.scroll.to.y = math.max(0, (line - 5) * lh)
    view.scroll.to.x = 0
  end
  core.redraw = true
end

local OUT_MAX = 2000 -- 输出页行数上限

-- 输出页数据（旧 → 新；数组尾是最新的一条）
core.assa_output_lines = {}
core.assa_output_push = function(line)
  if type(line) ~= "string" or line == "" then return end
  local t = core.assa_output_lines
  t[#t + 1] = line
  if #t > OUT_MAX then -- 超限才整批挪走（每条都 remove(1) 是 O(n)）
    local drop = #t - OUT_MAX
    local nt = {}
    for i = drop + 1, #t do nt[#nt + 1] = t[i] end
    core.assa_output_lines = nt
  end
  core.redraw = true
end

-- 输出行的语义色：沿用日志面板的 style.log[级别].color（颜色=严重度）；
-- con 不属于级别，用强调色表示"来自游戏脚本"。
local function out_color(tag)
  local lg = tag and style.log and style.log[tag:upper()]
  if lg and lg.color then return lg.color end
  if tag == "con" then return style.accent or style.text end
  return style.text
end

local OutputView = View:extend()

function OutputView:get_name() return "输出" end

function OutputView:new()
  OutputView.super.new(self)
  self.scrollable = true
  self.v_scrollbar.contracted_size = SB_WIDTH * SCALE
  self.v_scrollbar.expanded_size   = SB_WIDTH_EXP * SCALE
end

function OutputView:on_scale_change(new, prev)
  self.v_scrollbar.contracted_size = SB_WIDTH * SCALE
  self.v_scrollbar.expanded_size   = SB_WIDTH_EXP * SCALE
end

function OutputView:get_row_height()
  local f = self.assa_font or style.font
  return f:get_height() + 2 * SCALE
end

function OutputView:get_scrollable_size()
  return #core.assa_output_lines * self:get_row_height()
end

function OutputView:draw()
  self:draw_background(style.background)
  local font = self.assa_font or style.font
  local rh = self:get_row_height()
  local x0, y0 = self.position.x, self.position.y
  local pad = 6 * SCALE
  local t = core.assa_output_lines
  local n = #t
  if n == 0 then
    renderer.draw_text(font, "暂无输出 —— 脚本里的 con() / log.* 会显示在这里",
      x0 + pad, y0 + pad, style.dim)
    return
  end
  -- 最新在最上：存旧→新，取第 n-k+1 条画在第 k 行
  local first = math.floor(self.scroll.to.y / rh) + 1
  local vis = math.ceil(self.size.y / rh) + 1
  for k = first, math.min(first + vis, n) do
    local text = t[n - k + 1]
    if text then
      renderer.draw_text(font, text,
        x0 + pad, y0 + (k - 1) * rh - self.scroll.to.y,
        out_color(text:match("^%[(%a+)%]")))
    end
  end
end

function OutputView:on_mouse_wheel(y, x)
  local mk = keymap.modkeys
  if mk and (mk["ctrl"] or mk["shift"]) then return false end -- 放行给字号缩放
  self.scroll.to.y = self.scroll.to.y - y * 3 * self:get_row_height()
  self:clamp_scroll_position()
  core.redraw = true
  return true
end

local BreakView = View:extend()

function BreakView:get_name() return "断点" end

function BreakView:new()
  BreakView.super.new(self)
  self.scrollable = true
  self.v_scrollbar.contracted_size = SB_WIDTH * SCALE
  self.v_scrollbar.expanded_size   = SB_WIDTH_EXP * SCALE
end

function BreakView:on_scale_change(new, prev)
  self.v_scrollbar.contracted_size = SB_WIDTH * SCALE
  self.v_scrollbar.expanded_size   = SB_WIDTH_EXP * SCALE
end

function BreakView:get_row_height()
  local f = self.assa_font or style.font
  return f:get_height() + 2 * SCALE
end

-- 行数据来自 code_fold 的持久记录；版本戳变了才重建（同 WatchView 的套路）。
-- 缓存键额外带文档数：开关文档会改变"文件是否已打开"，但断点版本戳不变。
function BreakView:rows()
  local ver = core.assa_bp_ver or 0
  local ndocs = #core.docs
  if self._rows and self._ver == ver and self._ndocs == ndocs then
    return self._rows
  end
  self._rows = (config.assa_bp_list and config.assa_bp_list()) or {}
  self._ver = ver
  self._ndocs = ndocs
  return self._rows
end

function BreakView:get_scrollable_size()
  return #self:rows() * self:get_row_height()
end

local function bp_xz() return 20 * SCALE end -- [x] 热区宽度

function BreakView:draw()
  self:draw_background(style.background)
  self:rows()
  local font = self.assa_font or style.font
  local rh = self:get_row_height()
  local x0, y0 = self.position.x, self.position.y
  local pad = 6 * SCALE
  local xz = bp_xz()
  local rows = self._rows
  -- 选中行高亮（画在文字之前；Node 会负责裁剪，超出可视区不用管）
  local sel = self.assa_sel
  if sel and rows[sel] then
    renderer.draw_rect(x0, y0 + (sel - 1) * rh - self.scroll.to.y,
                       self.size.x, rh, style.selection)
  end
  if #rows == 0 then
    renderer.draw_text(font, "暂无断点 —— 点行号区加断点，会记进 bp_state.lua",
      x0 + pad, y0 + pad, style.dim)
    return
  end
  local first = math.floor(self.scroll.to.y / rh) + 1
  local vis = math.ceil(self.size.y / rh) + 1
  local last = math.min(first + vis, #rows)
  -- 行号列宽 = 可见范围内最宽的行号（免得固定宽度浪费或不够）
  local lw = 0
  for i = first, last do
    local r = rows[i]
    if r and r.line then
      local w = font:get_width(tostring(r.line))
      if w > lw then lw = w end
    end
  end
  lw = lw + 8 * SCALE
  local lnx = x0 + xz + pad + lw -- 源码文本起点
  local xmid = (xz - font:get_width("x")) / 2
  for i = first, last do
    local r = rows[i]
    if r then
      local y = y0 + (i - 1) * rh - self.scroll.to.y
      local lns = tostring(r.line)
      local xc = (self.hover == i) and (style.log.ERROR.color or style.text) or style.dim
      renderer.draw_text(font, "×", x0 + xmid, y, xc)
      local col = r.on and style.accent or style.dim
      renderer.draw_text(font, lns, x0 + xz + pad + (lw - 8 * SCALE - font:get_width(lns)) / 2, y, col)
      -- [文件名] 行内容
      local ftxt = "[" .. (r.file or "?") .. "]"
      renderer.draw_text(font, ftxt, lnx, y, col)
      local tx = lnx + font:get_width(ftxt) + 5 * SCALE
      if r.on then
        renderer.draw_text(font, r.text or "", tx, y, style.text)
      else
        renderer.draw_text(font, r.doc and "断点已失效 · 文件改过" or "文件未打开", tx, y, style.dim)
      end
    end
  end
end

function BreakView:on_mouse_moved(px, py, ...)
  local rows = self:rows()
  local rh = self:get_row_height()
  local idx = math.floor((py - self.position.y + self.scroll.to.y) / rh) + 1
  local r = rows[idx]
  local hov = (r and r.on and px >= self.position.x
               and px < self.position.x + bp_xz()) and idx or nil
  if hov ~= self.hover then
    self.hover = hov
    core.redraw = true
  end
  return BreakView.super.on_mouse_moved(self, px, py, ...)
end

function BreakView:on_mouse_pressed(button, x, y, clicks)
  local sb = BreakView.super.on_mouse_pressed(self, button, x, y, clicks)
  if sb then return sb end
  if button ~= "left" then return end
  local rows = self:rows()
  local rh = self:get_row_height()
  local idx = math.floor((y - self.position.y + self.scroll.to.y) / rh) + 1
  local r = rows[idx]
  if not r then return BreakView.super.on_mouse_pressed(self, button, x, y) end
  -- 点 [x] = 删记录（文件开着则顺带取消该行活断点）
  if x >= self.position.x and x < self.position.x + bp_xz() then
    if config.assa_bp_remove then config.assa_bp_remove(r.key, r.line) end
    self.hover = nil
    core.redraw = true
    return true
  end
  -- 双击行 = 代码区跳到该行（文件没开就先打开）
  if clicks >= 2 then
    self.assa_sel = idx
    if core.assa_goto_bp then core.assa_goto_bp(r.key, r.line, r.doc) end
    core.redraw = true
    return true
  end
  -- 单击行 = 选中高亮
  if self.assa_sel ~= idx then
    self.assa_sel = idx
    core.redraw = true
  end
  return true
end

function BreakView:on_mouse_wheel(y, x)
  local mk = keymap.modkeys
  if mk and (mk["ctrl"] or mk["shift"]) then return false end
  self.scroll.to.y = self.scroll.to.y - y * 3 * self:get_row_height()
  self:clamp_scroll_position()
  core.redraw = true
  return true
end

-- ---------------------------------------------------------------------------
-- 分组字体注入：调用原方法前把 FONTS.gX 临时顶替 style.font，
-- 视图内部所有 style.font 读取即按组缩放（原生/自写统一处理）
-- ---------------------------------------------------------------------------
local function font_swap(cls, names, getf)
  for _, name in ipairs(names) do
    local orig = cls[name]
    if type(orig) == "function" then
      cls[name] = function(self, ...)
        local f = getf(self)
        if not f or f == style.font then return orig(self, ...) end
        local saved = style.font
        style.font = f
        local ok, r = pcall(orig, self, ...)
        style.font = saved
        if not ok then error(r, 0) end
        return r
      end
    end
  end
end

do -- 文件树（G1）
  local ok, inst = pcall(require, "plugins.treeview")
  if ok and type(inst) == "table" and getmetatable(inst) then
    font_swap(getmetatable(inst), {
      "update", "draw", "on_mouse_pressed", "on_mouse_moved",
      "get_item_height", "get_text_bounding_box", "get_scrollable_size",
      "draw_tooltip",
    }, function(v) return v.assa_font end)
  end
end

font_swap(LogView, { -- 日志（G2）
  "update", "draw", "on_mouse_pressed", "on_mouse_moved",
  "get_scrollable_size", "each_item",
}, function(v) return v.assa_font end)

font_swap(CmdTreeView, { -- 指令树（G1）
  "update", "draw", "on_mouse_pressed", "on_mouse_moved",
  "get_rows", "get_row_at", "get_scrollable_size",
  "draw_hover_tooltip",
}, function(v) return v.assa_font end)

-- 指令树悬停提示画在 RootView 层：树视图宽仅 ~250，浮框会伸出节点边界，
-- 节点内绘制会被裁剪；RootView 层在全部节点之后、无裁剪（与子菜单同层）。
local raw_rv_draw = RootView.draw
function RootView:draw(...)
  raw_rv_draw(self, ...)
  if cmdtree_view and cmdtree_view.draw_hover_tooltip then
    cmdtree_view:draw_hover_tooltip()
  end
  draw_btn_tip() -- 顶部按钮悬浮提示（浮在鼠标旁）
end

font_swap(WatchView, { -- 变量（G2）
  "update", "draw", "on_mouse_pressed", "on_mouse_moved",
  "on_mouse_released", "get_scrollable_size",
}, function(v) return v.assa_font end)

font_swap(OutputView, { -- 输出（G2）
  "update", "draw", "on_mouse_pressed", "on_mouse_moved",
  "get_scrollable_size", "get_row_height",
}, function(v) return v.assa_font end)

font_swap(BreakView, { -- 断点（G2）
  "update", "draw", "on_mouse_pressed", "on_mouse_moved",
  "get_scrollable_size", "get_row_height",
}, function(v) return v.assa_font end)

font_swap(ModeStripView, { -- 模式条（G1，与树一体）
  "update", "draw", "on_mouse_pressed", "on_mouse_moved", "get_rects",
}, function(v) return v.assa_font end)

font_swap(FindBarView, { -- 查找栏（G4，随代码区）
  "update", "draw", "on_mouse_pressed", "on_mouse_moved",
  "get_rects", "open", "live", "step", "backspace", "on_text_input",
}, function(v) return v.assa_font end)

-- ---------------------------------------------------------------------------
-- 文件树右键菜单汉化：弹出前把 treeview:* 命令项的英文文案换成中文
-- ---------------------------------------------------------------------------
local TV_MENU_ZH = {
  ["treeview:open-in-system"]           = "在系统中打开",
  ["treeview:rename"]                   = "重命名",
  ["treeview:delete"]                   = "删除",
  ["treeview:new-file"]                 = "新建文件",
  ["treeview:new-folder"]               = "新建文件夹",
  ["treeview:search-in-directory"]      = "在目录中查找",
  ["treeview:remove-project-directory"] = "移除项目目录",
}

-- 文件树右键「加密文件/解密文件」：仅 .lua 文件；已加密只显解密、未加密只显加密
-- （定义必须在 ContextMenu:show 补丁之前，否则闭包按全局查找被 strict 拦下）
local function assa_file_is_encrypted(path)
  local f = io.open(path, "rb")
  if not f then return false end
  local head = f:read(15)
  f:close()
  return head == "GSPRO-LUA-ENC-1"
end

local function assa_menu_recalc_width(items)
  local w = 0
  for _, it in ipairs(items) do
    if it ~= ContextMenu.DIVIDER then
      local tw = style.font:get_width(it.text)
      if it.info then tw = tw + style.padding.x + style.font:get_width(it.info) end
      if tw > w then w = tw end
    end
  end
  items.width = w + style.padding.x * 2
end

local function assa_append_tree_crypto_items(itemsets)
  local oktv, tv = pcall(require, "plugins.treeview")
  if not (oktv and type(tv) == "table") then return end
  -- 每帧先摘掉上一轮追加的（items 数组是持久注册表，不摘会越堆越多）
  for _, itemset in ipairs(itemsets) do
    local items = itemset.items
    if type(items) ~= "table" then
      -- 某些插件注册的项集可能没有 items 字段，跳过
    else
      for i = #items, 1, -1 do
        local it = items[i]
        if it and it.__assa_crypto then
          table.remove(items, i)
          if i > 1 and items[i-1] == ContextMenu.DIVIDER then
            table.remove(items, i - 1)
          end
        end
      end
    end
  end
  local item = tv.hovered_item or tv.selected_item
  if not item or item.type ~= "file" then return end
  local path = item.abs_filename
  if not path or path:sub(-4):lower() ~= ".lua" then return end
  local cmd = assa_file_is_encrypted(path) and "assa:tree-decrypt" or "assa:tree-encrypt"
  for _, itemset in ipairs(itemsets) do
    local items = itemset.items
    if type(items) ~= "table" then return end
    local has_tv = false
    for _, it in ipairs(items) do
      if it and it.command and it.command:find("^treeview:") then has_tv = true break end
    end
    if has_tv then
      items[#items + 1] = ContextMenu.DIVIDER
      items[#items + 1] = {
        text = (cmd == "assa:tree-decrypt" and "解密文件" or "加密文件"),
        command = cmd, __assa_crypto = true,
      }
      assa_menu_recalc_width(items)
      return
    end
  end
end

do
  local raw_show = ContextMenu.show
  function ContextMenu:show(x, y)
    for _, itemset in ipairs(self.itemset) do
      local items = itemset.items
      local changed = false
      for _, item in ipairs(items) do
        local zh = item.command and TV_MENU_ZH[item.command]
        if zh and item.text ~= zh then
          item.text = zh
          changed = true
        end
      end
      if changed then
        -- 汉化后文字宽度变了，重算缓存宽度（同主题菜单的做法）
        local w = 0
        for _, item in ipairs(items) do
          if item ~= ContextMenu.DIVIDER then
            local tw = style.font:get_width(item.text)
            if item.info then tw = tw + style.padding.x + style.font:get_width(item.info) end
            if tw > w then w = tw end
          end
        end
        items.width = w + style.padding.x * 2
      end
    end
    -- 文件树加解密：给含 treeview:* 的项集追加（项集每帧重建，不会重复堆积）
    assa_append_tree_crypto_items(self.itemset)
    return raw_show(self, x, y)
  end
end

-- ---------------------------------------------------------------------------
-- 根目录管理：右键文件树 → 添加/替换根目录；持久化 user/assa_roots.lua
-- 公用脚本编辑器：可同时挂一个或多个根目录
-- ---------------------------------------------------------------------------
local ROOTS_FILE = USERDIR .. PATHSEP .. "assa_roots.lua"

local function assa_save_roots()
  local f = io.open(ROOTS_FILE, "wb")
  if not f then return end
  f:write("-- ASSA 编辑器根目录列表（自动生成，可手改后重启生效）\nreturn {\n")
  for _, dir in ipairs(core.project_directories) do
    f:write(("  %q,\n"):format(dir.name))
  end
  f:write("}\n")
  f:close()
end

local function assa_resolve_dir(text)
  local path = common.home_expand(text)
  local abs = system.absolute_path(path)
  if not abs then return nil end
  abs = common.normalize_volume((abs:gsub("[/\\]+$", "")))
  if not system.list_dir(abs) then return nil end
  return abs
end

local function assa_dir_listed(abs)
  for _, dir in ipairs(core.project_directories) do
    if dir.name == abs then return true end
  end
  return false
end

local function assa_recent_suggest()
  local items = {}
  for _, p in ipairs(core.recent_projects or {}) do
    items[#items + 1] = common.home_encode(p)
  end
  return items
end

local function assa_treeview()
  local ok, tv = pcall(require, "plugins.treeview")
  if ok and type(tv) == "table" then return tv end
end

-- 当前右键/选中的根目录项（depth==0 且属于 project_directories）
local function assa_tree_root_item()
  local tv = assa_treeview()
  if not tv then return nil end
  local item = tv.hovered_item or tv.selected_item
  if not item or item.depth ~= 0 then return nil end
  for _, dir in ipairs(core.project_directories) do
    if dir.name == item.abs_filename then return item end
  end
  return nil
end

local function assa_root_index(path)
  for i, dir in ipairs(core.project_directories) do
    if dir.name == path then return i end
  end
end

command.add(nil, {
  ["assa:root-add"] = function()
    core.command_view:enter("添加根目录（保留现有，追加）", {
      text = common.home_encode(core.project_dir) .. PATHSEP,
      submit = function(text)
        local abs = assa_resolve_dir(text)
        if not abs then
          core.error("无法打开目录 %q", text)
          return
        end
        if assa_dir_listed(abs) then
          core.status_view:show_message("i", style.text, "该目录已在文件树中")
          return
        end
        core.add_project_directory(abs)
        assa_save_roots()
        status_info("已添加根目录：" .. abs)
      end,
      suggest = assa_recent_suggest,
    })
  end,

  -- 替换：右键原始根=整体换项目(保留其余根)；右键后加根=只换这一个
  ["assa:root-replace"] = function()
    local target = assa_tree_root_item() -- 进入命令面板前先捕获右键目标
    local old = target and target.abs_filename
    local is_primary = old and assa_root_index(old) == 1
    local hint = old
      and (is_primary and "替换原始根目录（整项目切换，保留其余根）"
        or "替换该根目录（仅换右键的这个）")
      or "替换根目录（关闭现有全部根，换成）"
    core.command_view:enter(hint, {
      text = common.home_encode(old or core.project_dir) .. PATHSEP,
      submit = function(text)
        local abs = assa_resolve_dir(text)
        if not abs then
          core.error("无法打开目录 %q", text)
          return
        end
        local keep = {}
        for i = 2, #core.project_directories do
          keep[#keep + 1] = core.project_directories[i].name
        end
        local function full_replace()
          core.confirm_close_docs(core.docs, function(dirpath)
            core.open_folder_project(dirpath)
            for _, k in ipairs(keep) do
              if k ~= dirpath then core.add_project_directory(k) end
            end
            assa_save_roots()
            status_info("已替换原始根目录：" .. dirpath)
          end, abs)
        end
        if not old then -- 无右键目标（命令面板）：整体替换
          full_replace()
          return
        end
        local idx = assa_root_index(old)
        if not idx then
          core.status_view:show_message("i", style.text, "目标根目录已不存在")
          return
        end
        if idx == 1 then
          full_replace()
          return
        end
        if assa_dir_listed(abs) then -- 新目录已存在：只需移除旧的
          core.remove_project_directory(old)
          assa_save_roots()
          status_info("新目录原已在文件树中，已移除旧根：" .. old)
          return
        end
        -- 后加的根：原位换成新目录
        core.remove_project_directory(old)
        core.add_project_directory(abs)
        local last = #core.project_directories
        if idx < last then
          local nd = table.remove(core.project_directories)
          table.insert(core.project_directories, idx, nd)
        end
        assa_save_roots()
        status_info("已替换根目录：" .. abs)
      end,
      suggest = assa_recent_suggest,
    })
  end,
})

do -- 移除根目录（treeview 原生命令）后同步持久化
  local raw_remove_root = core.remove_project_directory
  core.remove_project_directory = function(path)
    local ok = raw_remove_root(path)
    if ok then assa_save_roots() end
    return ok
  end
end

do -- 文件树右键菜单追加 根目录管理（首次弹出时注入一次）
  local raw_show2 = ContextMenu.show
  function ContextMenu:show(x, y)
    if not self.assa_roots_items then
      for _, itemset in ipairs(self.itemset) do
        for _, item in ipairs(itemset.items) do
          if item.command and item.command:find("^treeview:") then
            local extra = {
              ContextMenu.DIVIDER,
              { text = "添加根目录…", command = "assa:root-add" },
              { text = "替换根目录…", command = "assa:root-replace" },
            }
            self.assa_roots_items = extra
            -- 谓词：只有右键落在文件树内才显示（否则会污染编辑区等其它右键菜单）
            table.insert(self.itemset, {
              predicate = function(x, y)
                local tv = assa_treeview()
                if not tv or tv.visible == false then return false end
                if core.active_view == tv then return true end
                local p, s = tv.position, tv.size
                return p and s and x >= p.x and x < p.x + s.x
                  and y >= p.y and y < p.y + s.y
              end,
              items = extra,
            })
            break
          end
        end
        if self.assa_roots_items then break end
      end
      -- “移除项目目录”挪到菜单最底部（本两项之后）
      for ridx, rset in ipairs(self.itemset) do
        local has_remove = false
        for _, rit in ipairs(rset.items) do
          if rit.command == "treeview:remove-project-directory" then
            has_remove = true
            break
          end
        end
        if has_remove then
          table.remove(self.itemset, ridx)
          table.insert(self.itemset, rset)
          break
        end
      end
      -- 权限：原始根(索引1)只可替换不可移除；后加根可移除
      for _, rset in ipairs(self.itemset) do
        if not rset.assa_no_remove_prim then
          for _, rit in ipairs(rset.items) do
            if rit.command == "treeview:remove-project-directory" then
              rset.assa_no_remove_prim = true
              local raw_pred = rset.predicate
              rset.predicate = function(...)
                local ok = raw_pred(...)
                if not ok then return false end
                local tv = assa_treeview()
                local item = tv and (tv.hovered_item or tv.selected_item)
                if item and item.depth == 0 and core.project_directories[1]
                  and item.abs_filename == core.project_directories[1].name then
                  return false -- 原始根：隐藏“移除项目目录”
                end
                return true
              end
              break
            end
          end
        end
      end
    end
    if self.assa_roots_items then
      -- 每次弹出按当前字号重算宽度（防止字号切换后截断）
      local extra = self.assa_roots_items
      local w = 0
      for _, it in ipairs(extra) do
        if it ~= ContextMenu.DIVIDER then
          local tw = style.font:get_width(it.text)
          if it.info then tw = tw + style.padding.x + style.font:get_width(it.info) end
          if tw > w then w = tw end
        end
      end
      extra.width = w + style.padding.x * 2
      extra.height = (style.font:get_height() + style.padding.y) * #extra
    end
    return raw_show2(self, x, y)
  end
end

do -- 启动时恢复持久化的根目录（轮询自愈：防止后续项目加载把列表清空后丢失）
  core.add_thread(function()
    local ok, list = pcall(dofile, ROOTS_FILE)
    if not ok or type(list) ~= "table" then return end
    local last_pass = 0
    local done = 0
    for pass = 1, 40 do
      last_pass = pass
      if core.project_directories[1] then
        local all = true
        for _, p in ipairs(list) do
          local abs = assa_resolve_dir(p)
          if not abs then
            all = false
          elseif not assa_dir_listed(abs) then
            core.add_project_directory(abs)
            all = false
          end
        end
        done = all and (done + 1) or 0
        if done >= 2 then break end
      end
      coroutine.yield(0.5)
    end
    -- 状态写盘（自查恢复是否生效）
    local f = io.open(USERDIR .. PATHSEP .. "roots_state.txt", "wb")
    if f then
      f:write("pass=", tostring(last_pass), " all_done=", tostring(done >= 2), "\n")
      f:write("saved_list=", tostring(#list), "\n")
      for _, p in ipairs(list) do f:write("  ", p, "\n") end
      f:write("current_dirs=", tostring(#core.project_directories), "\n")
      for _, dir in ipairs(core.project_directories) do f:write("  ", dir.name, "\n") end
      f:close()
    end
  end)
end

-- ---------------------------------------------------------------------------
-- 日志栏右键菜单：复制本行 / 复制全文 / 清空日志（附带选行高亮 + Ctrl+C）
-- ---------------------------------------------------------------------------
local log_menu = ContextMenu()
log_menu:register("core.logview", {
  { text = "复制选中", command = "log:copy-selection" },
  { text = "复制本行", command = "log:copy-entry" },
  { text = "复制全文", command = "log:copy-all" },
  ContextMenu.DIVIDER,
  { text = "清空日志", command = "log:clear" },
})

command.add(function() return true end, {
  ["log:clear"] = function()
    core.log_items = {}
    local v = core.active_view
    if v and v.assa_sel then v.assa_sel = nil end
    core.redraw = true
    core.status_view:show_message("i", style.text, "日志已清空")
  end,
})

-- 日志条目转文本（与内置 ctrl+click 复制同一格式）
local function log_entry_text(item)
  return core.get_log(item)
end

-- 右键时记录被点中的日志视图（命令执行时用它，避免依赖 core.active_view）
local log_rc_view = nil

-- 收集所有日志视图（用于命令谓词：只要有日志视图就让复制项有效）
-- Node:get_children() 返回扁平的视图列表，直接判定即可，无需递归
local function any_logview()
  for _, v in ipairs(core.root_view.root_node:get_children()) do
    if v:is(LogView) then return true end
  end
  return false
end

-- 选区/右键目标 -> 文本
local function log_sel_text(v)
  local sel = v and v.assa_sel
  if not sel then return nil end
  local a, b = math.min(sel.a, sel.b), math.max(sel.a, sel.b)
  local t = {}
  for i = a, b do
    local item = core.log_items[i]
    if item then t[#t + 1] = log_entry_text(item) end
  end
  if #t == 0 then return nil end
  return table.concat(t, "\n")
end

-- 复制选中的实现（菜单项与键盘命令共用一份）
local function copy_selection_impl()
  local v = core.active_view
  local txt = log_sel_text(v) or log_sel_text(log_rc_view)
  if txt then
    system.set_clipboard(txt)
    status_info("已复制选中的日志行")
  else
    status_info("复制：先左键选一行日志")
  end
end

command.add(any_logview, {
  ["log:copy-entry"] = function()
    local v = log_rc_view or core.active_view
    local i = v and (v.assa_rc_idx or (v.assa_sel and v.assa_sel.a))
    local item = i and core.log_items[i]
    if item then
      system.set_clipboard(log_entry_text(item))
      status_info("已复制日志行")
    else
      status_info("复制：请右键点在日志行上")
    end
  end,
  ["log:copy-all"] = function()
    local t = {}
    for i = 1, #core.log_items do
      t[#t + 1] = log_entry_text(core.log_items[i])
    end
    if #t == 0 then
      status_info("复制：日志是空的")
    else
      system.set_clipboard(table.concat(t, "\n"))
      status_info(string.format("已复制全部日志（%d 条）", #t))
    end
  end,
  ["log:copy-selection"] = copy_selection_impl,
})

-- 键盘版谓词收紧（焦点必须在日志视图），与 doc:copy 组成有序命令列表：
-- 本版 keymap.add 第二参数是 overwrite 布尔、没有按视图作用域机制，
-- 区分视图只能靠"谓词不过就顺延到下一个命令"（on_key_pressed 按序尝试）
command.add(function()
  local v = core.active_view
  return v ~= nil and v:is(LogView)
end, {
  ["log:copy-selection-active"] = copy_selection_impl,
})

keymap.add { ["ctrl+c"] = { "log:copy-selection-active", "doc:copy" } }

do -- 把 log_menu 挂到 RootView 事件链（与核心/文件树菜单共存）
  local prev_ovmp = RootView.on_view_mouse_pressed
  function RootView.on_view_mouse_pressed(button, x, y, clicks)
    local handled = log_menu:on_mouse_pressed(button, x, y, clicks)
    return handled or prev_ovmp(button, x, y, clicks)
  end
  local prev_mm = RootView.on_mouse_moved
  function RootView:on_mouse_moved(px, py, ...)
    if log_menu.show_context_menu then
      log_menu:on_mouse_moved(px, py)
    end
    prev_mm(self, px, py, ...)
  end
  local prev_update = RootView.update
  function RootView:update(...)
    prev_update(self, ...)
    log_menu:update()
  end
  local prev_draw = RootView.draw
  function RootView:draw(...)
    prev_draw(self, ...)
    log_menu:draw()
  end
end

do -- 日志栏：左键选行 / 拖动多选 / Shift 扩选 + 选区高亮 + 右键菜单
  local function index_at(self, px, py)
    for i, item, x, y, w, h in self:each_item() do
      if px >= x and py >= y and px < x + w and py < y + h then
        return i
      end
    end
    return nil
  end

  -- 选区高亮：画在背景之后、条目文字之前
  local orig_bg = LogView.draw_background
  function LogView:draw_background(...)
    orig_bg(self, ...)
    local sel = self.assa_sel
    if sel then
      local lo, hi = math.min(sel.a, sel.b), math.max(sel.a, sel.b)
      for i, item, x, y, w, h in self:each_item() do
        if i >= lo and i <= hi then
          renderer.draw_rect(x, y, w, h, style.selection)
        end
      end
    end
  end

  local orig_mouse = LogView.on_mouse_pressed
  function LogView:on_mouse_pressed(button, px, py, clicks)
    if button == "right" then
      log_rc_view = self -- 记住被右键的日志视图，供复制命令取行
      self.assa_rc_idx = index_at(self, px, py) -- 复制本行的定位
      log_menu:show(self.position.x + px, self.position.y + py)
      return true
    end
    if button == "left" then
      local i = index_at(self, px, py)
      if i then
        if keymap.modkeys["shift"] and self.assa_sel then
          self.assa_sel.b = i
        else
          self.assa_sel = { a = i, b = i }
        end
        self.assa_drag = true
        core.redraw = true
      end
    end
    return orig_mouse(self, button, px, py, clicks)
  end

  local orig_move = LogView.on_mouse_moved
  function LogView:on_mouse_moved(px, py, dx, dy)
    orig_move(self, px, py, dx, dy)
    if self.assa_drag and self.assa_sel then
      local i = index_at(self, px, py)
      if i and i ~= self.assa_sel.b then
        self.assa_sel.b = i
        core.redraw = true
      end
    end
  end

  local orig_rel = LogView.on_mouse_released
  function LogView:on_mouse_released(button, px, py, clicks)
    self.assa_drag = false
    return orig_rel(self, button, px, py, clicks)
  end

  local orig_left = LogView.on_mouse_left
  function LogView:on_mouse_left(...)
    self.assa_drag = false
    return orig_left(self, ...)
  end
end

-- ---------------------------------------------------------------------------
-- 输出页右键菜单：全选 / 复制 / 复制行 / 清空（附带选行高亮 + Ctrl+C）
--   与上面日志栏同一套做法：类定义留在 OutputView 段，这里补丁加交互。
--   行号约定：数据存旧→新，显示时第 k 行 = t[#t-k+1]（最新在最上），
--             所以 assa_sel 的 a/b 都用**显示行号**（1 = 最上面那条最新）。
-- ---------------------------------------------------------------------------
local out_menu = ContextMenu()
local out_rc_view = nil -- 右键点中的输出视图（命令执行时用它，不依赖 active_view）

local function out_lines() return core.assa_output_lines or {} end

-- 显示行号 k -> 文本
local function out_line_text(k)
  local t = out_lines()
  return t[#t - k + 1]
end

-- 选区 -> 文本（按显示顺序，最新在前）
local function out_sel_text(v)
  local sel = v and v.assa_sel
  if not sel then return nil end
  local t, n = out_lines(), #out_lines()
  local a, b = math.min(sel.a, sel.b), math.max(sel.a, sel.b)
  local r = {}
  for k = a, b do
    local s = t[n - k + 1]
    if s then r[#r + 1] = s end
  end
  if #r == 0 then return nil end
  return table.concat(r, "\n")
end

local function out_target()
  return out_rc_view or core.active_view
end

local function out_copy_selection()
  local v = out_target()
  local txt = out_sel_text(v)
  if not txt then
    status_info("复制：先左键选一行输出")
    return
  end
  system.set_clipboard(txt)
  local sel = v.assa_sel
  local a, b = math.min(sel.a, sel.b), math.max(sel.a, sel.b)
  status_info(string.format("已复制选中的 %d 行", b - a + 1))
end

command.add(function()
  local v = core.active_view
  return (v and v:is(OutputView)) or out_rc_view ~= nil
end, {
  ["out:select-all"] = function()
    local v, n = out_target(), #out_lines()
    if v and n > 0 then
      v.assa_sel = { a = 1, b = n }
      core.redraw = true
      status_info(string.format("已全选 %d 行", n))
    end
  end,
  ["out:copy-selection"] = out_copy_selection,
  ["out:copy-entry"] = function()
    local v = out_target()
    local s = v and v.assa_rc_idx and out_line_text(v.assa_rc_idx)
    if s then
      system.set_clipboard(s)
      status_info("已复制这一行输出")
    else
      status_info("复制：请右键点在输出行上")
    end
  end,
  ["out:copy-all"] = function()
    local t, n = out_lines(), #out_lines()
    if n == 0 then
      status_info("复制：输出是空的")
      return
    end
    local r = {}
    for k = 1, n do r[k] = t[n - k + 1] end -- 显示顺序
    system.set_clipboard(table.concat(r, "\n"))
    status_info(string.format("已复制全部输出（%d 行）", n))
  end,
  ["out:clear"] = function()
    core.assa_output_lines = {}
    local v = out_target()
    if v then v.assa_sel, v.assa_rc_idx = nil, nil end
    core.redraw = true
    status_info("输出已清空")
  end,
})

-- 谓词只能是函数：OutputView 是 assa_layout 的局部类，没有可 require 的模块名。
-- 这个 menu 实例只在 OutputView 右键时 show()，所以判 out_rc_view 即可。
out_menu:register(function() return out_rc_view ~= nil end, {
  { text = "全选",   command = "out:select-all" },
  { text = "复制",   command = "out:copy-selection" },
  { text = "复制行", command = "out:copy-entry" },
  ContextMenu.DIVIDER,
  { text = "清空",   command = "out:clear" },
})

-- 键盘版：焦点必须真在输出视图上（与 doc:copy 组成有序命令列表，谓词不过自动顺延）
command.add(function()
  local v = core.active_view
  return v ~= nil and v:is(OutputView)
end, {
  ["out:copy-selection-active"] = out_copy_selection,
})

keymap.add { ["ctrl+c"] = { "out:copy-selection-active" } }

do -- 把 out_menu 挂到 RootView 事件链（与核心/文件树/日志菜单共存）
  -- 注意 rootview.lua:162 是 `self.on_view_mouse_pressed(...) or active_view:on_mouse_pressed(...)`,
  -- 本函数一返回 true 视图就拿不到这次点击了。所以这里只接管"菜单已经开着"的情形,
  -- 其余一律放行,让 OutputView 自己去选行/弹菜单。
  local prev_ovmp = RootView.on_view_mouse_pressed
  function RootView.on_view_mouse_pressed(button, x, y, clicks)
    if not out_menu.show_context_menu then
      return prev_ovmp(button, x, y, clicks)
    end
    if button == "right" then
      -- 菜单开着时再右键：关掉菜单后放行，视图会重新选行并把菜单挪到新位置
      out_menu:hide()
      return prev_ovmp(button, x, y, clicks)
    end
    -- 左键：交给菜单（点中项就执行，点空白就收起），这次点击不该再落到视图上
    return out_menu:on_mouse_pressed(button, x, y, clicks)
  end
  local prev_mm = RootView.on_mouse_moved
  function RootView:on_mouse_moved(px, py, ...)
    if out_menu.show_context_menu then
      out_menu:on_mouse_moved(px, py)
    end
    prev_mm(self, px, py, ...)
  end
  local prev_update = RootView.update
  function RootView:update(...)
    prev_update(self, ...)
    out_menu:update()
  end
  local prev_draw = RootView.draw
  function RootView:draw(...)
    prev_draw(self, ...)
    out_menu:draw()
  end
end

do -- 输出页：左键选行 / 拖动多选 / Shift 扩选 + 选区高亮 + 右键菜单
  local function out_index_at(self, px, py)
    local rh = self:get_row_height()
    local k = math.floor((py - self.position.y + self.scroll.to.y) / rh) + 1
    if k >= 1 and k <= #out_lines() then return k end
    return nil
  end

  -- 选区高亮：画在背景之后、文字之前
  local orig_bg = OutputView.draw_background
  function OutputView:draw_background(...)
    orig_bg(self, ...)
    local sel = self.assa_sel
    local n = #out_lines()
    if sel and n > 0 then
      local rh = self:get_row_height()
      local lo = math.max(1, math.min(sel.a, sel.b))
      local hi = math.min(math.max(sel.a, sel.b), n)
      local x0, y0 = self.position.x, self.position.y
      for k = lo, hi do
        renderer.draw_rect(x0, y0 + (k - 1) * rh - self.scroll.to.y,
                           self.size.x, rh, style.selection)
      end
    end
  end

  local orig_mouse = OutputView.on_mouse_pressed
  function OutputView:on_mouse_pressed(button, px, py, clicks)
    if button == "right" then
      out_rc_view = self                       -- 记住被右键的视图，命令取行用
      local k = out_index_at(self, px, py)
      self.assa_rc_idx = k                     -- 复制行的定位
      -- 高亮跟随右键；但已有框选（多行）时不动选区，免得「复制」把整块选中冲掉
      local sel = self.assa_sel
      if k and not (sel and sel.a ~= sel.b) then
        self.assa_sel = { a = k, b = k }
        core.redraw = true
      end
      out_menu:show(px, py) -- px/py 已是窗口坐标，不能再加 position（否则菜单跑到别处）
      return true
    end
    if button == "left" then
      local k = out_index_at(self, px, py)
      if k then
        if keymap.modkeys["shift"] and self.assa_sel then
          self.assa_sel.b = k
        else
          self.assa_sel = { a = k, b = k }
        end
        self.assa_drag = true
        core.redraw = true
      elseif self.assa_sel then
        self.assa_sel = nil -- 点空白处取消选区
        core.redraw = true
      end
    end
    return orig_mouse(self, button, px, py, clicks)
  end

  local orig_move = OutputView.on_mouse_moved
  function OutputView:on_mouse_moved(px, py, dx, dy)
    orig_move(self, px, py, dx, dy)
    if self.assa_drag and self.assa_sel then
      local k = out_index_at(self, px, py)
      if k and k ~= self.assa_sel.b then
        self.assa_sel.b = k
        core.redraw = true
      end
    end
  end

  local orig_rel = OutputView.on_mouse_released
  function OutputView:on_mouse_released(button, px, py, clicks)
    self.assa_drag = false
    return orig_rel(self, button, px, py, clicks)
  end

  local orig_left = OutputView.on_mouse_left
  function OutputView:on_mouse_left(...)
    self.assa_drag = false
    return orig_left(self, ...)
  end
end

-- ---------------------------------------------------------------------------
-- Ctrl+滚轮四组缩放：光标在哪个区就缩放哪组（顶栏/菜单=G3，代码=G4）
-- ---------------------------------------------------------------------------
local function group_at(mx, my)
  local node = core.root_view.root_node:get_child_overlapping_point(mx, my)
  if not node or node.type ~= "leaf" then return nil end
  local v = node.active_view
  if not v then return nil end
  if v.assa_group then return v.assa_group end
  if v == menubar_view or v == toolbar_view_ref then return 3 end
  if v == findbar_view then return 4 end
  if v.doc then return 4 end
  return nil
end

command.add(nil, {
  ["assa:font-wheel-up"] = function()
    local g = group_at(last_mx, last_my)
    if g then bump_font(g, 0.1) end
  end,
  ["assa:font-wheel-down"] = function()
    local g = group_at(last_mx, last_my)
    if g then bump_font(g, -0.1) end
  end,
})
keymap.add {
  ["ctrl+wheelup"] = "assa:font-wheel-up",
  ["ctrl+wheeldown"] = "assa:font-wheel-down",
}

-- 调试快捷键（覆盖 f5/f10/f11 原有绑定；f9/f12 无冲突）
keymap.add({
  ["f5"]  = "assa:pause",
  ["f9"]  = "assa:step-over",
  ["f10"] = "assa:step-in",
  ["f11"] = "assa:step-out",
  ["f12"] = "assa:stop-script",
}, true)

-- ---------------------------------------------------------------------------
-- 布局搭建
-- ---------------------------------------------------------------------------
local function collect_leaves(node, out)
  if node.type == "leaf" then
    out[#out + 1] = node
  else
    collect_leaves(node.a, out)
    collect_leaves(node.b, out)
  end
  return out
end

local function contains_view(node, view)
  if node.type == "leaf" then
    if node.active_view == view then return true end
    for _, v in ipairs(node.views or {}) do
      if v == view then return true end
    end
    return false
  end
  return contains_view(node.a, view) or contains_view(node.b, view)
end

-- 从根向下找最深的“b 分支含命令面板”的 vsplit，即主内容区节点
local function find_main(node)
  if node.type == "leaf" then return nil end
  if node.b and contains_view(node.b, core.command_view) then
    return find_main(node.b) or node
  end
  return find_main(node.a) or find_main(node.b)
end

local function build()
  local prev = core.active_view -- capture before any add_view() steals focus
  local root = core.root_view.root_node
  local main = find_main(root)
  if not main then error("assa_layout: 找不到主布局节点") end

  -- 主编辑区叶子（带 is_primary_node 标记；找不到时按排除法）
  local tvview = nil
  local ok_tv, tvmod = pcall(require, "plugins.treeview")
  if ok_tv and type(tvmod) == "table" then
    tvview = tvmod
    tvview.assa_font = FONTS.g1
    tvview.assa_group = 1
    if saved_layout and saved_layout.filetree and saved_layout.filetree > 0 then
      tvview.target_size = math.floor(saved_layout.filetree * SCALE)
    end
  end

  local doc_node = nil
  for _, lf in ipairs(collect_leaves(main.a, {})) do
    if lf.is_primary_node then doc_node = lf break end
  end
  if not doc_node then
    for _, lf in ipairs(collect_leaves(main.a, {})) do
      local v = lf.active_view or lf.views[1]
      if v and v ~= tvview then doc_node = lf break end
    end
  end
  if not doc_node then error("assa_layout: 找不到编辑区节点") end

  -- 已搭建过则不重复（模块热重载保护）
  local cur = doc_node
  while cur and cur ~= main do
    if cur.assa_layout or cur.assa_mid then return end
    cur = cur:get_parent_node(root)
  end

  -- 文件树节点：应与编辑区同级（h1 的另一个子节点）
  local h1 = doc_node:get_parent_node(root)
  local tvcol = nil
  if h1 and h1 ~= main then
    if (tvview and h1.a == tvview.node) or (tvview and h1.b == tvview.node) then
      tvcol = tvview.node
    else
      error("assa_layout: 文件树节点未就位")
    end
  end

  -- 顶部两行（仿 editer/VSCode）：菜单条 + 工具栏。工具栏原本挂在文件树列
  -- 下方，这里拆出来放窗口顶部整宽；结构不符时至少保证菜单条就位。
  local y_parent = main:get_parent_node(root)
  if y_parent and y_parent.type == "vsplit" and y_parent.b == main then
    local tree_leaf, tb
    if tvcol and tvcol.type == "vsplit" then
      tree_leaf, tb = tvcol.a, tvcol.b
    end

    local bottom = main
    if tb then
      local tbwrap = Node("vsplit")
      tbwrap.a = tb
      tbwrap.b = main
      bottom = tbwrap
    end

    local menu_node = Node()
    menubar_view = MenuBarView()
    menu_node:add_view(menubar_view)
    menu_node.locked = { y = true }

    local mwrap = Node("vsplit")
    mwrap.a = menu_node
    mwrap.b = bottom
    y_parent.b = mwrap

    if tree_leaf then
      tvcol = tree_leaf
      if tvview then tvview.node = tvcol end
    end
  end

  -- 工具栏按钮：统一 4 字宽、正文字体、圆角底（draw 补丁绘制）
  local tbview = tvview and tvview.toolbar
  if tbview and type(tbview.toolbar_commands) == "table" then
    toolbar_view_ref = tbview
    tbview.toolbar_font = tb_font()
    local function ensure_tb(label, cmd)
      for _, it in ipairs(tbview.toolbar_commands) do
        if it.command == cmd then return end
      end
      tbview.toolbar_commands[#tbview.toolbar_commands + 1] = { symbol = label, command = cmd }
    end
    -- 工具栏去掉：查找文件 / 命令面板 / 重新加载（用户 2026-10-16 要求，勿再追加）
    ensure_tb("加密", "assa:encrypt")
    ensure_tb("解密", "assa:decrypt")
    ensure_tb("格式", "code:format")
    -- 折叠单按钮（追加最后=最右）：文字由 draw 实时注入状态，点击翻转全折/全展
    ensure_tb("折叠", "assa:fold-toggle-all")
    -- 2026-10-20：工具栏按钮一律 2 字（原来 4 字太宽）
    local labels = {
      ["core:new-doc"] = "新建",
      ["core:open-file"] = "打开",
      ["doc:save"] = "保存",
      ["core:open-user-module"] = "配置",
      ["assa:encrypt"] = "加密",
      ["assa:decrypt"] = "解密",
    }
    for _, it in ipairs(tbview.toolbar_commands) do
      if labels[it.command] then it.symbol = labels[it.command] end
    end
  end

  -- 左栏：命令树（宽度锁定；原下方命令解释框已移除，介绍改用悬停提示）
  local cmdtree_node = Node()
  local ctv = CmdTreeView()
  if saved_layout and saved_layout.cmdtree and saved_layout.cmdtree > 0 then
    ctv.size.x = math.floor(saved_layout.cmdtree * SCALE)
  end
  ctv.assa_font = FONTS.g1
  ctv.assa_group = 1
  cmdtree_node:add_view(ctv)
  cmdtree_view = ctv
  cmdtree_node.locked = { x = true }
  cmdtree_node.resizable = true

  -- 顶部 [lua][asc] 切换条（高度锁定；设 resizable 让下方分隔链全部可拖）
  local mode_node = Node()
  mode_strip_view = ModeStripView()
  if saved_layout and saved_layout.mode and saved_layout.mode > 0 then
    mode_strip_view.size.y = math.floor(saved_layout.mode * SCALE)
    mode_strip_view.target_y = mode_strip_view.size.y
  end
  mode_strip_view.assa_font = FONTS.g1
  mode_strip_view.assa_group = 1
  mode_node:add_view(mode_strip_view)
  mode_node.locked = { y = true }
  mode_node.resizable = true

  local left = Node("vsplit")
  left.a = mode_node
  left.b = cmdtree_node
  left.divider = 0.08

  -- 中栏底部：日志 + 变量 页签 —— 像素锁定 140（同 editer），可拖拽，
  -- assa_tabs 让锁定节点照常显示页签（补丁见文件头）
  local lognode = Node()
  local log = LogView()
  log.get_name = function() return "日志" end
  log.assa_font = FONTS.g2
  log.assa_group = 2
  lognode:add_view(log)
  local wv = WatchView()
  wv.assa_font = FONTS.g2
  wv.assa_group = 2
  core.assa_expanded_paths = function() -- 暂停保鲜链用：当前已展开的全部路径
    local t = {}
    for k in pairs(wv.expanded) do t[#t+1] = k end
    return t
  end
  lognode:add_view(wv)
  local ov = OutputView()  -- 输出：游戏内 con()/log.* 专属页
  ov.assa_font = FONTS.g2
  ov.assa_group = 2
  lognode:add_view(ov)
  local bv = BreakView()   -- 断点：持久记录页（bp_state.lua）
  bv.assa_font = FONTS.g2
  bv.assa_group = 2
  lognode:add_view(bv)
  lognode:set_active_view(log) -- 默认页签：日志
  logpanel_views = { log, wv, ov, bv } -- 面板开关隐藏/恢复用
  lognode.locked = { y = true }
  lognode.resizable = true
  lognode.assa_tabs = true
  local _, _, _, tab_h = lognode:get_tab_rect(1)
  local log_base_y = 140 * SCALE - (tab_h or 0)
  if saved_layout and saved_layout.log and saved_layout.log > 0 then
    log_base_y = math.floor(saved_layout.log * SCALE)
  end
  for _, v in ipairs(lognode.views) do
    v.size.y = log_base_y
    v.set_target_size = function(self, axis, value)
      if axis == "y" then self.size.y = math.floor(value) end
      return true
    end
  end
  pcall(core.status_view.show_message, core.status_view, "i", style.text, "")

  -- 代码区上方的查找/替换栏（收起时高度 0；与左侧 [lua][asc] 同一行起）
  findbar_view = FindBarView()
  findbar_view.assa_font = FONTS.g4
  findbar_view.assa_group = 4
  findbar_node = Node()
  findbar_node:add_view(findbar_view)
  findbar_node.locked = { y = true }
  findbar_node.resizable = true
  local fwrap = Node("vsplit")
  fwrap.a = findbar_node
  fwrap.b = doc_node
  fwrap.divider = 0

  -- 查找/替换相关命令改道到这根查找栏
  command.add(nil, {
    ["find-replace:find"] = function()
      if findbar_view then findbar_view:open("find") end
    end,
    ["find-replace:replace"] = function()
      if findbar_view then findbar_view:open("replace") end
    end,
    ["find-replace:repeat-find"] = function()
      if findbar_view then findbar_view:step(false) end
    end,
    ["find-replace:previous-find"] = function()
      if findbar_view then findbar_view:step(true) end
    end,
  })

  -- 组装：左(切换+指令树+说明) | (查找栏+编辑 | 文件树)，日志满宽垫底（仿 editer）
  local cols = Node("hsplit")
  cols.a = left
  cols.assa_layout = true
  if tvcol then
    local mid = Node("hsplit")
    mid.a = fwrap
    mid.b = tvcol
    mid.divider = 0.5
    mid.assa_mid = true
    cols.b = mid
  else
    cols.b = fwrap
  end
  cols.divider = 0.18

  local band = Node("vsplit")
  band.a = cols
  band.b = lognode
  band.divider = 0.82 -- 兜底；日志高度走锁定 140px

  main.a = band

  -- 启动默认 Lua 模式：数据集同步生效；目录切换延到第一帧
  -- （避开 core.run 在插件加载后又执行一次 add_project_directory）
  apply_dataset("lua")
  core.add_thread(function()
    switch_mode("lua")
  end)

  rebuild_fonts() -- 应用已保存的四组字号（style.font / code_font / 组字体）

  -- 防覆盖兜底：user/init.lua 若在插件之后执行，会用未缩放的 style.code_font
  -- 把代码区覆盖回小字。等全部初始化结束后首帧再补一次，启动即为记录字号。
  core.add_thread(function()
    for _ = 1, 5 do coroutine.yield() end
    rebuild_fonts()
  end)

  -- 记录各锁定视图引用，供尺寸持久化读写
  layout_refs = { ctv = ctv, tv = tvview, log = log, mode = mode_strip_view }

  if prev then core.set_active_view(prev) end
end

local function on_error(msg)
  local tb = debug.traceback(msg, 2)
  local f = io.open(USERDIR .. PATHSEP .. "layout_error.txt", "w")
  if f then f:write(tb) f:close() end
  pcall(function() core.log.error("assa_layout: " .. tostring(msg)) end)
  return tb
end

local ok, err = xpcall(build, on_error)
if not ok then
  pcall(function()
    core.status_view:show_message("e", style.text, "布局插件加载失败，详见 user/layout_error.txt")
  end)
end

-- ---------------------------------------------------------------------------
-- 面板开关落地：按持久化状态应用隐藏（须在 build 完成、视图入树之后）
-- ---------------------------------------------------------------------------
if ok then
  for _, p in ipairs(panels) do
    if p.kind ~= "inline" and not panels_on[p.kind] then panel_apply(p.kind, false) end
  end
end

-- ---------------------------------------------------------------------------
-- 工具栏右端三面板开关（同款方块开关样式；工具栏整宽，右缘=窗口最右）：
--   命中优先于按钮判定；悬停走状态栏 tooltip；绘制在按钮之后（后画盖先画）
-- ---------------------------------------------------------------------------
if ok and toolbar_view_ref then
  local tb = toolbar_view_ref
  local tb_switch_hover = nil -- 当前悬停的面板 kind

  local function tb_switch_rects()
    local font = btn_font()
    local h = font:get_height() + 6 * SCALE
    local y = tb.position.y + (tb.size.y - h) / 2
    local rects = {}
    local x = tb.position.x + tb.size.x - 8 * SCALE
    for i = #panels, 1, -1 do -- 自右缘向左排 → 视觉左→右：指令 文件 日志
      local p = panels[i]
      local w = 5 * SCALE + font:get_height() * 0.7 + 4 * SCALE
        + font:get_width(p.label) + 5 * SCALE
      x = x - w
      rects[i] = { p = p, r = { x = x, y = y, w = w, h = h } }
      x = x - 8 * SCALE
    end
    return rects
  end

  local function tb_switch_at(px, py)
    if not tb.visible or tb.size.y <= 0 then return nil end
    for _, it in ipairs(tb_switch_rects()) do
      local r = it.r
      if px >= r.x and px < r.x + r.w and py >= r.y and py < r.y + r.h then
        return it
      end
    end
  end

  local raw_pressed = tb.on_mouse_pressed
  function tb:on_mouse_pressed(button, x, y, clicks)
    local it = tb_switch_at(x, y)
    if it then
      command.perform(it.p.cmd)
      return true
    end
    return raw_pressed(self, button, x, y, clicks)
  end

  local raw_moved = tb.on_mouse_moved
  function tb:on_mouse_moved(px, py, ...)
    raw_moved(self, px, py, ...) -- 先走原逻辑（清按钮 hover、移除按钮 tooltip）
    local it = tb_switch_at(px, py)
    local k = it and it.p.kind or nil
    if k ~= tb_switch_hover then
      tb_switch_hover = k
      core.redraw = true
    end
    if it then
      set_tip("switches", tip_of(it.p.cmd, it.p.desc ..
        (it.p.kind == "inline" and "：开/关" or "：显示/隐藏")), px, py)
      self.tooltip = true
    else
      set_tip("switches", nil, px, py)
    end
  end
  local raw_draw = tb.draw
  function tb:draw(...)
    raw_draw(self, ...)
    if not self.visible then return end
    for _, it in ipairs(tb_switch_rects()) do
      draw_menu_switch(it.r, it.p.label, panel_switch_on(it.p),
        tb_switch_hover == it.p.kind)
    end
  end
end

-- 布局尺寸持久化：尺寸一变就写盘（1 秒节流），退出时再兜底写一次
if ok and layout_refs then
  local last_sig = nil
  local function layout_sig()
    local r = layout_refs
    if not r then return nil end
    return string.format("%.1f|%.1f|%.1f|%.1f",
      r.ctv.size.x, (r.tv and (r.tv.target_size or r.tv.size.x) or -1),
      r.log.size.y, (r.mode and r.mode.size.y or -1))
  end
  core.add_thread(function()
    while true do
      coroutine.yield(1)
      local sig = layout_sig()
      if sig and sig ~= last_sig then
        last_sig = sig
        save_layout()
      end
    end
  end)
  local orig_quit = core.quit
  function core.quit(...)
    save_layout()
    return orig_quit(...)
  end
end

-- ---------------------------------------------------------------------------
-- 标题栏：默认无边框自绘（Win10 无法改系统标题栏颜色），配色随主题明暗：
--   暗主题 -> 固定 #181825；亮主题 -> 主题自身背景色
-- 查看菜单"无边框标题栏"可切回系统标题栏。
-- ---------------------------------------------------------------------------
do
  pcall(function()
    config.borderless = true
    core.configure_borderless_window()
  end)
  local tv = core.title_view
  if tv and not tv.assa_tb_patched then
    tv.assa_tb_patched = true
    local orig_draw = tv.draw
    function tv:draw(...)
      local bg = style.background
      local luma = bg[1] * 0.299 + bg[2] * 0.587 + bg[3] * 0.114
      if luma < 128 then
        local saved = style.background2
        style.background2 = { common.color "#181825" }
        orig_draw(self, ...)
        style.background2 = saved
      else
        orig_draw(self, ...)
      end
    end
  end
end

-- ---------------------------------------------------------------------------
-- 窗口标题：恒显示当前脚本全路径，且不加" - Lite XL"后缀。
-- 系统标题(OS/任务栏/Alt+Tab)与无边框自绘标题栏都汇聚到 compose_window_title，
-- 包掉这一个函数即可全覆盖。顶栏(菜单条/工具栏/按钮)点击抢走焦点时，
-- 传入值会变成"菜单"等——直接无视，永远用最近聚焦文档的 abs_filename
-- (doc.filename 是相对工程目录的，全路径必须用 abs_filename)。
-- ---------------------------------------------------------------------------
do
  local last_doc_view = nil

  local raw_csav = core.set_active_view
  function core.set_active_view(view)
    if view and view:is(DocView) then
      last_doc_view = view
    end
    return raw_csav(view)
  end

  local raw_cwt = core.compose_window_title
  function core.compose_window_title(title)
    local v = last_doc_view
    if v and v.doc and v.doc.abs_filename and v.doc.abs_filename ~= "" then
      return v.doc.abs_filename
    end
    return title or "" -- 尚无已跟踪文档（启动瞬间/未保存新文档）：用原值但绝不带后缀
  end
end

-- ---------------------------------------------------------------------------
-- 无边框窗口·边缘拖拽（左/右/下 实时缩放，Lua 接管）：
--   原生存量 hit_test 边角分支残缺（上直边/右直边/右下角无命中、下边缘"上拖
--   实时、下拖松手"异常），titleview 已将 resize_border 置 0 关掉原生，
--   左/右/下按贴边 5px 逻辑圈接管：贴边给缩放光标、按住拖动实时 set_window_size。
--   标题栏（含顶边）保留原生 HTCAPTION 专职移动窗口（用户定稿：顶边不做缩放）；
--   最大化/全屏、系统标题栏（borderless 关）模式不启用。
-- ---------------------------------------------------------------------------
do
  local EDGE = 5                       -- 贴边命中宽度（逻辑像素）
  local MIN_W, MIN_H = 480, 320
  local HCUR = { left = true, right = true, topleft = true, topright = true,
                 bottomleft = true, bottomright = true } -- 含横向/斜向 → sizeh

  local function edge_at(lx, ly)
    if not config.borderless then return nil end
    if system.get_window_mode() ~= "normal" then return nil end
    local rv = core.root_view
    local w, h = rv.size.x, rv.size.y
    if ly < EDGE then
      if lx < EDGE then return "topleft" end
      if lx >= w - EDGE then return "topright" end
      return "top"
    elseif ly >= h - EDGE then
      if lx < EDGE then return "bottomleft" end
      if lx >= w - EDGE then return "bottomright" end
      return "bottom"
    end
    if lx <= EDGE then return "left" end
    if lx >= w - EDGE then return "right" end
    return nil
  end

  local drag = nil -- { mode, w0, h0, x0, y0, sx0, sy0, cx, cy }

  local raw_moved = RootView.on_mouse_moved
  function RootView:on_mouse_moved(x, y, dx, dy)
    if drag then
      local m = drag.mode
      -- 屏幕物理坐标 = 当前窗口左上 + 客户坐标 × SCALE
      local sx = drag.cx + x * SCALE
      local sy = drag.cy + y * SCALE
      local dxp, dyp = sx - drag.sx0, sy - drag.sy0
      local w, h = drag.w0, drag.h0
      if m == "right" or m == "topright" or m == "bottomright" then w = w + dxp end
      if m == "left" or m == "topleft" or m == "bottomleft" then w = w - dxp end
      if m == "bottom" or m == "bottomleft" or m == "bottomright" then h = h + dyp end
      if m == "top" or m == "topleft" or m == "topright" then h = h - dyp end
      w = math.max(w, MIN_W)
      h = math.max(h, MIN_H)
      local nx, ny = drag.x0, drag.y0
      if m == "left" or m == "topleft" or m == "bottomleft" then
        nx = drag.x0 + (drag.w0 - w) -- 左缘：钉住右边界
      end
      if m == "top" or m == "topleft" or m == "topright" then
        ny = drag.y0 + (drag.h0 - h) -- 上缘：钉住下边界
      end
      system.set_window_size(w, h, nx, ny)
      drag.cx, drag.cy = nx, ny
      core.request_cursor(HCUR[m] and "sizeh" or "sizev")
      core.redraw = true
      return true
    end
    local e = edge_at(x, y)
    if e then
      core.request_cursor(HCUR[e] and "sizeh" or "sizev")
      return true
    end
    return raw_moved(self, x, y, dx, dy)
  end

  local raw_pressed = RootView.on_mouse_pressed
  function RootView:on_mouse_pressed(button, x, y, clicks)
    if button == "left" then
      local e = edge_at(x, y)
      if e then
        local ok, w, h, wx, wy = pcall(system.get_window_size)
        if ok and w and h and wx and wy then
          drag = { mode = e, w0 = w, h0 = h, x0 = wx, y0 = wy,
                   sx0 = wx + x * SCALE, sy0 = wy + y * SCALE,
                   cx = wx, cy = wy }
          core.request_cursor(HCUR[e] and "sizeh" or "sizev")
          return true
        end
      end
    end
    return raw_pressed(self, button, x, y, clicks)
  end

  local raw_released = RootView.on_mouse_released
  function RootView:on_mouse_released(button, x, y, ...)
    if drag then
      drag = nil
      return true
    end
    return raw_released(self, button, x, y, ...)
  end
end
