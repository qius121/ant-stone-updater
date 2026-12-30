-- code_fold.lua — 代码区折叠（if / for / while / function 等块，按缩进判定）
-- priority:150
-- mod-version:3
-- 只给 DocView 打补丁，不改核心文件；命令面板可搜 fold:* / guides:*；行号槽点三角开合；
-- 行号区点击开关断点（红点顶替行号显示；暂为本地标记，联动调试器=二期）
-- 缩进参考线：VSCode 式、外层最亮向里渐暗（guides:toggle 开关，默认开，持久化 user/guides.lua）
local core = require "core"
local style = require "core.style"
local config = require "core.config"
local command = require "core.command"
local keymap = require "core.keymap"
local DocView = require "core.docview"
local Doc = require "core.doc"
local common = require "core.common"

-- ---------------------------------------------------------------------------
-- 每文档折叠状态：{ folds={起=止}, collapsed={起=止}, fold_list={起...排序}, rows, row_of, dirty }
-- ---------------------------------------------------------------------------
local state = setmetatable({}, { __mode = "k" })

-- 折叠以关键字配对为准（end/until），不依赖缩进；详见 compute_folds 注释

local function line_indent(s, tab)
  if s:match("^%s*$") then return -1 end -- 空行
  local n = 0
  for c in (s:match("^[ \t]*") or ""):gmatch(".") do
    n = n + ((c == "\t") and tab or 1)
  end
  return n
end

-- 折叠判定（四层）：
-- ⓪ 跨行 [[ ]] 长串一趟识别：产出掩码行（串内容剔除，供 ①② 使用，
--    顺带修掉"跨行长串内关键字误配对"旧局限）+ 长串本身折叠（开行 → ]] 行）
-- ① 关键字配对：Lua 块结构的权威依据，不依赖缩进 ——
--    function / if / for / while / 独立 do → 配对 end；repeat → 配对 until。
--    for/while 语句自带的 do 属于该语句本身，不另开块；注释/引号串先剥离再扫词。
-- ② 花括号配对的表折叠（{} 跨行的表，从含未闭合 { 的行到配对 } 行）。
-- ③ 连续行注释 ≥3 行 → 整块折叠（长串内的伪注释行跳过）。
local function compute_folds(doc)
  local lines = doc.lines
  local _, tab = doc:get_indent_info()
  tab = tab or 2
  local ind = {}
  for i = 1, #lines do ind[i] = line_indent(lines[i], tab) end

  local folds = {}

  -- ⓪ 掩码 + 跨行 [[ ]] 长串折叠
  local masked, long_in = {}, {}
  local long_open = nil -- [[所在行；非 nil 表示其后各行在串内
  for i = 1, #lines do
    local s = lines[i]
    if long_open then
      long_in[i] = true -- 含闭合行（行首确在串内，③ 跳过）
      local close = s:find("]]", 1, true)
      if close then
        local st = long_open
        long_open = nil
        if st < i and not folds[st] then folds[st] = i end
        masked[i] = s:sub(close + 2) -- ]] 之后恢复正常扫描
      else
        masked[i] = "" -- 整行在串内
      end
    else
      long_in[i] = false
      local out, j, n = {}, 1, #s
      while j <= n do
        local c = s:sub(j, j)
        if c == "-" and s:sub(j+1, j+1) == "-" then
          break -- 行注释，后面全丢
        elseif c == '"' or c == "'" then
          local q, k = c, j + 1
          while k <= n do
            local d = s:sub(k, k)
            if d == "\\" then k = k + 2
            elseif d == q then k = k + 1 break
            else k = k + 1 end
          end
          j = k -- 串内容整个跳过（串里的括号不算）
        elseif c == "[" and s:sub(j+1, j+1) == "[" then
          local close = s:find("]]", j + 2, true)
          if close then
            j = close + 2 -- 同行闭合的 [[ ]]：整段剔除
          else
            long_open = i -- 跨行开始：[[ 之后（含）都在串内
            break
          end
        else
          out[#out+1] = c
          j = j + 1
        end
      end
      masked[i] = table.concat(out)
    end
  end

  -- ① 关键字配对扫描（扫的是剥离后的词，整词匹配，'weekend' 不会误判为 'end'）
  local stack = {} -- { line=, await_do= }
  for i = 1, #lines do
    local s = masked[i]
    for w in s:gmatch("[%a_]+") do
      if w == "end" or w == "until" then
        local top = table.remove(stack)
        if top and top.line < i and not folds[top.line] then
          folds[top.line] = i
        end
      elseif w == "do" then
        local top = stack[#stack]
        if top and top.await_do then
          top.await_do = nil -- for/while 的 do：不另开块
        else
          stack[#stack + 1] = { line = i } -- 独立 do 块
        end
      elseif w == "function" or w == "if" or w == "for"
          or w == "while" or w == "repeat" then
        stack[#stack + 1] = { line = i, await_do = (w == "for" or w == "while") }
      end
    end
  end

  -- ② 花括号配对扫描：跨行的表才折叠，且该行还不是关键字折叠点（避免覆盖）
  local bstack = {}
  for i = 1, #lines do
    if ind[i] >= 0 then
      local s = masked[i]
      for j = 1, #s do
        local c = s:sub(j, j)
        if c == "{" then
          bstack[#bstack+1] = i
        elseif c == "}" then
          local open = table.remove(bstack)
          if open and open < i and not folds[open] then
            folds[open] = i
          end
        end
      end
    end
  end

  -- ③ 连续行注释 ≥3 行 → 整块折叠
  local run = nil
  for i = 1, #lines + 1 do
    local is_c = i <= #lines and not long_in[i] and lines[i]:match("^%s*%-%-") ~= nil
    if is_c then
      run = run or i
    elseif run then
      if i - run >= 3 and not folds[run] then folds[run] = i - 1 end
      run = nil
    end
  end

  return folds
end

local function build_rows(doc, st)
  local rows, row_of = {}, {}
  local collapsed = st.collapsed
  local i = 1
  local n = #doc.lines
  while i <= n do
    rows[#rows + 1] = i
    row_of[i] = #rows
    local e = collapsed[i]
    if e then
      e = math.min(e, n)
      for k = i + 1, e do row_of[k] = #rows end -- 隐藏行映射到折叠行所在行位
      i = e + 1
    else
      i = i + 1
    end
  end
  st.rows, st.row_of = rows, row_of
end

-- ---------------------------------------------------------------------------
-- 折叠持久化（2026-10-16 定稿）：只记「点工具栏按钮」的折叠/展开——
-- 折叠→写入 user/fold_state.lua，展开→踢出；手动三角折叠=用户临时操作，不记录。
-- 条目 = 归一化路径 + 字节/行数指纹 + 折叠点行号；无记录的文件默认未折叠。
-- 指纹不符（文件改过/换行差异）→ 放弃恢复，宁缺勿错。断点有意不入记录。
-- ---------------------------------------------------------------------------
local FOLD_STATE_FILE = USERDIR .. "/fold_state.lua"
local FOLD_REC_MAX = 200
local REC, SEQ = {}, 0
do
  local f = loadfile(FOLD_STATE_FILE)
  if f then
    local ok, t = pcall(f)
    if ok and type(t) == "table" then
      REC = t
      for _, v in pairs(REC) do
        if type(v) == "table" and type(v.id) == "number" and v.id > SEQ then SEQ = v.id end
      end
    end
  end
end

-- 路径归一化（正斜杠+小写，Windows 不分大小写）；无路径（新缓冲）不入记录
local function doc_path(doc)
  local p = doc.abs_filename
  if type(p) == "function" then
    local ok, v = pcall(p, doc)
    p = ok and v or nil
  end
  if type(p) ~= "string" or p == "" then
    p = doc.filename
    if type(p) == "string" and p ~= "" and not p:match("^%a:[/\\]") and not p:match("^[/\\]") then
      p = ((core and core.project_dir) or "") .. "/" .. p
    end
  end
  if type(p) ~= "string" or p == "" then return nil end
  return (p:gsub("\\", "/"):lower())
end

local function doc_fingerprint(doc)
  local sz, ln = 0, #doc.lines
  for i = 1, ln do sz = sz + #doc.lines[i] end
  return sz, ln
end

local function fold_record_write()
  pcall(function()
    local keys = {}
    for k in pairs(REC) do keys[#keys + 1] = k end
    for _, k in ipairs(keys) do -- 剔除磁盘上已不存在的文件
      local probe = io.open(k, "rb")
      if probe then probe:close() else REC[k] = nil end
    end
    keys = {}
    for k in pairs(REC) do keys[#keys + 1] = k end
    if #keys > FOLD_REC_MAX then -- 超上限按最近按钮操作淘汰
      table.sort(keys, function(a, b) return (REC[a].id or 0) < (REC[b].id or 0) end)
      for i = 1, #keys - FOLD_REC_MAX do REC[keys[i]] = nil end
    end
    local buf = { "return {\n" }
    for k, v in pairs(REC) do
      buf[#buf + 1] = string.format("  [%q] = { sz = %d, ln = %d, id = %d, f = { %s } },\n",
        k, v.sz or 0, v.ln or 0, v.id or 0, table.concat(v.f or {}, ","))
    end
    buf[#buf + 1] = "}\n"
    local out = io.open(FOLD_STATE_FILE, "wb")
    if out then out:write(table.concat(buf)) out:close() end
  end)
end

-- 按钮专用：把该文档当前折叠状态落盘（有折→写入，无折→踢出条目）。
-- 全文件唯一写盘口挂在 config.assa_fold_record（assa 折叠按钮调用），手动路径不碰。
local function save_fold_record(doc)
  local key = doc_path(doc)
  if not key then return end
  local st = state[doc]
  local f = {}
  if st then
    for s in pairs(st.collapsed) do f[#f + 1] = s end
    table.sort(f)
  end
  if #f == 0 then
    if REC[key] then REC[key] = nil fold_record_write() end
    return
  end
  local sz, ln = doc_fingerprint(doc)
  SEQ = SEQ + 1
  REC[key] = { sz = sz, ln = ln, id = SEQ, f = f }
  fold_record_write()
end

-- 打开时恢复：只回填「指纹相符」的记录行号（须在 folds 算好、build_rows 之前）
local function try_restore(doc, st)
  local key = doc_path(doc)
  local rec = key and REC[key]
  if not rec or type(rec.f) ~= "table" then return 0 end
  local sz, ln = doc_fingerprint(doc)
  if rec.sz ~= sz or rec.ln ~= ln then return 0 end
  local n = 0
  for _, s in ipairs(rec.f) do
    if type(s) == "number" and st.folds[s] and not st.collapsed[s] then
      st.collapsed[s] = st.folds[s]
      n = n + 1
    end
  end
  if n > 0 then st.rows_dirty = true end
  return n
end

-- ---------------------------------------------------------------------------
-- 断点持久化（2026-10-23）：专门记录断点的文件 user/bp_state.lua
--   与折叠记录同一套思路（归一化路径 + 指纹 + 行号），但**独立成文件**——
--   fold_state.lua 有意不收断点（见上方 180 行注释），两份各存各的。
--   条目 = [归一化路径] = { sz, ln, b = { 行号... } }。
--   落盘口只有两处：行号区点击切换、断点页点 [x]，两者都走 bp_sync。
-- ---------------------------------------------------------------------------
local BP_STATE_FILE = USERDIR .. "/bp_state.lua"
local BP_REC = {}
do
  local f = loadfile(BP_STATE_FILE)
  if f then
    local ok, t = pcall(f)
    if ok and type(t) == "table" then BP_REC = t end
  end
end

local function bp_write()
  pcall(function()
    local buf = { "return {\n" }
    for k, v in pairs(BP_REC) do
      buf[#buf+1] = string.format("  [%q] = { sz = %d, ln = %d, b = { %s } },\n",
        k, v.sz or 0, v.ln or 0, table.concat(v.b or {}, ","))
    end
    buf[#buf+1] = "}\n"
    local out = io.open(BP_STATE_FILE, "wb")
    if out then out:write(table.concat(buf)) out:close() end
  end)
end

-- 把该文档此刻的活断点落盘（全无则踢掉整条）—— gutter 点击 / 断点页 [x] 共用
local function bp_sync(doc)
  local key = doc_path(doc)
  if not key then return end
  local st = state[doc]
  local b = {}
  if st then
    for l, on in pairs(st.bps) do
      if on then b[#b+1] = l end
    end
    table.sort(b)
  end
  if #b == 0 then
    if BP_REC[key] then BP_REC[key] = nil bp_write() end
    return
  end
  local sz, ln = doc_fingerprint(doc)
  BP_REC[key] = { sz = sz, ln = ln, b = b }
  bp_write()
end

-- 打开文档时恢复断点：只回填「指纹相符」的行号（宁缺勿错，同折叠）
local function try_restore_bp(doc, st)
  local key = doc_path(doc)
  local rec = key and BP_REC[key]
  if not rec or type(rec.b) ~= "table" then return 0 end
  local sz, ln = doc_fingerprint(doc)
  if (rec.sz or -1) ~= sz or (rec.ln or -1) ~= ln then return 0 end
  local n = 0
  for _, l in ipairs(rec.b) do
    if type(l) == "number" and l >= 1 and l <= #doc.lines and not st.bps[l] then
      st.bps[l] = true
      n = n + 1
    end
  end
  if n > 0 then
    -- 回填成功 = 记录里的 doc 此刻才有活断点，通知断点页重建
    --（不递增的话，页面若在文档打开前缓存过行，会一直显示"文件未打开"）
    core.assa_bp_ver = (core.assa_bp_ver or 0) + 1
  end
  return n
end

local function ensure(doc)
  local st = state[doc]
  if not st then
    st = { folds = {}, collapsed = {}, fold_list = {}, bps = {}, dirty = true, rows_dirty = true }
    state[doc] = st
  end
  if st.rows and st.rows[#st.rows] ~= #doc.lines then
    st.dirty, st.rows_dirty = true, true -- 行表与文档行数漂移（异常时序）：自愈重算，防 tokenizer 收到 nil
  end
  if st.dirty then
    st.folds = compute_folds(doc)
    st.fold_list = {}
    for s in pairs(st.folds) do st.fold_list[#st.fold_list + 1] = s end
    table.sort(st.fold_list)
    for s in pairs(st.collapsed) do
      if not st.folds[s] then st.collapsed[s] = nil end -- 编辑后不再是折叠点了，丢弃
    end
    st.dirty = false
    st.rows_dirty = true
  end
  if not st.restored then
    st.restored = true
    local n = try_restore(doc, st)
    if n > 0 then
      pcall(core.status_view.show_message, core.status_view, "i", style.text,
        ("已恢复 %d 处折叠"):format(n))
    end
    try_restore_bp(doc, st) -- 断点：指纹相符才回填（bp_state.lua）
  end
  if st.rows_dirty then
    build_rows(doc, st)
    st.rows_dirty = false
  end
  return st
end

local function mark_dirty(doc)
  local st = state[doc]
  if st then st.dirty, st.rows_dirty = true, true end
end

-- 文本变化 → 折叠结构失效（懒重算）
local raw_insert, raw_remove = Doc.insert, Doc.remove
Doc.insert = function(self, ...) mark_dirty(self) return raw_insert(self, ...) end
Doc.remove = function(self, ...) mark_dirty(self) return raw_remove(self, ...) end

-- 取 caret/指定行所在（或包含它的）折叠起点
local function find_fold_start(st, line)
  if st.collapsed[line] then return line end
  if st.folds[line] then return line end
  for _, s in ipairs(st.fold_list) do
    if s <= line and st.folds[s] >= line then return s end
  end
  return nil
end

local function toggle_fold(doc, start)
  local st = ensure(doc)
  if not st.folds[start] then return false end
  if st.collapsed[start] then
    st.collapsed[start] = nil
  else
    st.collapsed[start] = st.folds[start]
    -- 光标在块内则提到块首，避免光标掉进隐藏区
    local l1, c1, l2, c2 = doc:get_selection()
    local e = st.folds[start]
    if (l1 > start and l1 <= e) or (l2 > start and l2 <= e) then
      doc:set_selection(start, 1, start, 1)
    end
  end
  st.rows_dirty = true
  core.redraw = true
  return true
end

local function visible_row_range(dv)
  local _, y, _, y2 = dv:get_content_bounds()
  local lh = dv:get_line_height()
  local st = ensure(dv.doc)
  local n = #st.rows
  local minrow = math.max(1, math.floor((y - style.padding.y) / lh) + 1)
  local maxrow = math.min(n, math.floor((y2 - style.padding.y) / lh) + 1)
  return minrow, maxrow
end

-- ---------------------------------------------------------------------------
-- DocView 补丁
-- ---------------------------------------------------------------------------
local raw_gutter_width = DocView.get_gutter_width
function DocView:get_gutter_width()
  local gw, gpad = raw_gutter_width(self)
  return gw + 26 * SCALE, gpad -- 折叠三角条；行号区随位数自动加宽，不额外预留
end

function DocView:get_line_screen_position(line, col)
  local x, y = self:get_content_offset()
  local lh = self:get_line_height()
  local gw = self:get_gutter_width()
  local st = ensure(self.doc)
  local row = st.row_of[line] or math.max(1, math.min(line, #st.rows))
  y = y + (row - 1) * lh + style.padding.y
  if col then
    return x + gw + self:get_col_x_offset(line, col), y
  else
    return x + gw, y
  end
end

function DocView:get_visible_line_range()
  local minrow, maxrow = visible_row_range(self)
  local st = ensure(self.doc)
  return st.rows[minrow] or 1, st.rows[maxrow] or #self.doc.lines
end

function DocView:get_scrollable_size()
  local st = ensure(self.doc)
  local n = #st.rows
  if not config.scroll_past_end then
    local _, _, _, h_scroll = self.h_scrollbar:get_track_rect()
    return self:get_line_height() * n + style.padding.y * 2 + h_scroll
  end
  return self:get_line_height() * (n - 1) + self.size.y
end

function DocView:resolve_screen_position(x, y)
  local ox, oy = self:get_line_screen_position(1)
  local st = ensure(self.doc)
  local row = math.floor((y - oy) / self:get_line_height()) + 1
  row = math.max(1, math.min(row, #st.rows))
  local line = st.rows[row]
  local col = self:get_x_offset_col(line, x - ox)
  return line, col
end

-- 三角（矩形堆叠画法，不依赖字体字形）
local function draw_tri(cx, cy, size, down, color)
  -- 实心等腰三角，每行加粗 rh 像素（随 SCALE 缩放）
  local rh = math.max(1, math.floor(SCALE))
  if down then
    local y0 = cy - size * rh / 2
    for k = 0, size - 1 do
      local w = (size - k) * 2
      renderer.draw_rect(cx - size + k, y0 + k * rh, w, rh, color)
    end
  else
    local y0 = cy - size * rh
    for k = -size, size - 1 do
      local w = size - math.abs(k)
      renderer.draw_rect(cx, y0 + (k + size) * rh, w * 2, rh, color)
    end
  end
end

-- 断点红点（圆点用横条堆叠画，不依赖字体字形）
-- !! 颜色必须走 common.color（返回 0~255 整数）。此前手写 0~1 浮点
--    {0.902,0,0.071}，renderer 按 0~255 解释 → 实际渲染成近黑（用户报"看到黑圈"）。
--    common.color 返回 4 个独立数值，须用花括号包成 table（与主题写法一致）。
local BP_COLOR = { common.color("#E60012") } -- 中国红 #E60012
-- cx/cy = 圆心；r = 半径(px)
local function draw_dot(cx, cy, r, color)
  local rh = math.max(1, math.floor(SCALE))
  -- 横条堆叠：draw_rect 的 y 是顶边，故整体上移半个条高，圆心才真正落在 cy
  for k = -r, r do
    local w = math.floor(math.sqrt(r * r - k * k) + 0.5)
    if w > 0 then
      renderer.draw_rect(cx - w, cy + k * rh - rh / 2, w * 2, rh, color)
    end
  end
end

local raw_draw_line_gutter = DocView.draw_line_gutter
function DocView:draw_line_gutter(line, x, y, width)
  local st = state[self.doc]
  local h
  if st and st.bps[line] then
    -- 断点行：行号让位给红点（与大写 O 同尺寸；折叠三角照画）
    -- 位置：与行号【右对齐】——行号是右对齐在行号区右缘，红点右缘取同一位置，
    -- 才真正落在"数字原本所在的那一格"上。
    -- 旧算法取"行号区中心"，点会偏到数字右边（用户反馈：圈跑到数字羊面去了）。
    h = self:get_line_height()
    local font = self:get_font()
    local zone = font:get_width(#self.doc.lines)      -- 行号区（数字）总宽
    local r = math.max(4, math.floor(font:get_height() * 0.33))
    local cx = x + 26 * SCALE + (zone + style.padding.x) - r  -- 右缘对齐行号区右缘
    draw_dot(cx, y + h / 2, r, BP_COLOR)
  else
    h = raw_draw_line_gutter(self, line, x, y, width)
  end
  if st then
    local sz = math.max(3, math.floor(SCALE * 4))
    local cx, cy = x + 20 * SCALE, y + h / 2 -- 三角中心离左缘 20px（用户定）
    if st.collapsed[line] then
      draw_tri(cx, cy, sz, false, style.line_number)
    elseif st.folds[line] then
      draw_tri(cx, cy, sz, true, style.line_number)
    end
  end
  return h
end

-- ---------------------------------------------------------------------------
-- 缩进参考线（VSCode 式、层级深浅交替；先画于文本下层，随折叠行映射）
-- ---------------------------------------------------------------------------
local GUIDES_FILE = USERDIR .. "/guides.lua"
local guides_on = true
do
  local f = loadfile(GUIDES_FILE)
  if f then
    local ok, v = pcall(f)
    if ok and type(v) == "table" and v.on ~= nil then guides_on = not not v.on end
  end
end

local function save_guides()
  local f = io.open(GUIDES_FILE, "w")
  if f then f:write("return { on = ", tostring(guides_on), " }\n") f:close() end
end

-- 对外状态口：给 assa_layout 菜单条「缩进参考」开关实时取值（挂 config 表，
-- 避开跨插件 require 的加载顺序/命名问题；无论从菜单还是开关切换，绘制即刻同步）
config.assa_guides_enabled = function() return guides_on end

-- 行首缩进的层级数（tab 按缩进宽推进=1级；空格满缩进宽折1级）
local function guide_levels(s, iw)
  local lv, col = 0, 0
  for c in (s:match("^[ \t]*") or ""):gmatch(".") do
    if c == "\t" then
      lv = math.floor(col / iw) + 1
      col = lv * iw
    else
      col = col + 1
      lv = math.floor(col / iw)
    end
  end
  return lv
end

-- 亮度分层：最外层(k=0)最亮，向里逐级渐暗（指数衰减、有下限），随主题行号色走；带缓存
local g_cache, g_src, g_c1
local function guide_color(k)
  local src = style.line_number
  if g_src ~= src or g_c1 ~= src[1] then
    g_src, g_c1 = src, src[1]
    g_cache = {}
  end
  local c = g_cache[k]
  if not c then
    local f = 0.35 + 0.65 * (0.78 ^ k)
    c = { src[1] * f, src[2] * f, src[3] * f, src[4] }
    g_cache[k] = c
  end
  return c
end

-- 折叠行末尾加 "⋯ N 行" 提示
local raw_draw_line_body = DocView.draw_line_body
function DocView:draw_line_body(line, x, y)
  -- 缩进参考线：先画（垫在文本下层）；网格 = 缩进宽，最外层最亮、向里渐暗
  if guides_on then
    local _, iw = self.doc:get_indent_info()
    iw = iw or 2
    local lv = guide_levels(self.doc.lines[line], iw)
    if lv > 0 then
      local cw = self:get_font():get_width(" ")
      local lh = self:get_line_height()
      for k = 0, lv - 1 do
        renderer.draw_rect(x + k * iw * cw, y, 1, lh, guide_color(k))
      end
    end
  end
  local h = raw_draw_line_body(self, line, x, y)
  local st = state[self.doc]
  if st and st.collapsed[line] then
    local font = self:get_font()
    local label = ("⋯ %d 行"):format(math.max(0, st.collapsed[line] - line))
    local tx = x + self:get_col_x_offset(line, #self.doc.lines[line]) + font:get_width(" ")
    renderer.draw_text(font, label, tx, y + self:get_line_text_y_offset(), style.dim)
  end
  return h
end

-- 重写 draw：只遍历可见行位
function DocView:draw()
  self:draw_background(style.background)
  local _, indent_size = self.doc:get_indent_info()
  self:get_font():set_tab_size(indent_size)

  local st = ensure(self.doc)
  local minrow, maxrow = visible_row_range(self)
  local lh = self:get_line_height()
  local gw, gpad = self:get_gutter_width()

  local x, y0 = self:get_content_offset()
  local ybase = y0 + style.padding.y + (minrow - 1) * lh

  local y = ybase
  for r = minrow, maxrow do
    local i = st.rows[r]
    y = y + (self:draw_line_gutter(i, self.position.x, y, gpad and gw - gpad or gw) or lh)
  end

  local pos = self.position
  core.push_clip_rect(pos.x + gw, pos.y, self.size.x - gw, self.size.y)
  x = x + gw
  y = ybase
  for r = minrow, maxrow do
    local i = st.rows[r]
    y = y + (self:draw_line_body(i, x, y) or lh)
  end
  self:draw_overlay()
  core.pop_clip_rect()

  self:draw_scrollbar()
  -- 定制 2026-10-18: 滚动条悬停提示——本函数整体重写了 DocView:draw(按折叠行号遍历)且不回调原 draw,
  -- 因此提示调用必须在此补上;函数体定义在 data/core/docview.lua 的 DocView:draw_scrollbar_tooltip()
  self:draw_scrollbar_tooltip()
end

-- gutter 点击开合（只接管三角区，其余 gutter 行为照旧）
local raw_mouse_pressed = DocView.on_mouse_pressed
function DocView:on_mouse_pressed(button, x, y, clicks)
  if button == "left" and self.hovering_gutter then
    local gw = self:get_gutter_width()
    if x > self.position.x + 28 * SCALE and x < self.position.x + gw then
      -- 行号区点击 = 断点开关（再点一次取消）
      local line = self:resolve_screen_position(x, y)
      local st = ensure(self.doc)
      st.bps[line] = not st.bps[line] or nil
      bp_sync(self.doc)  -- 变更即落盘 bp_state.lua（断点页跨重启用）
      core.assa_bp_ver = (core.assa_bp_ver or 0) + 1 -- 通知断点页重建
      core.redraw = true
      return true
    end
    local st = ensure(self.doc)
    local line = self:resolve_screen_position(x, y)
    local start = find_fold_start(st, line)
    if start and x <= self.position.x + 28 * SCALE then -- 热区随三角右移加宽（20→28），右半尖也可点
      toggle_fold(self.doc, start)
      return true
    end
  end
  return raw_mouse_pressed(self, button, x, y, clicks)
end

-- 上下移动跳过隐藏行
local raw_prev_line = DocView.translate.previous_line
local raw_next_line = DocView.translate.next_line
DocView.translate.previous_line = function(doc, line, col, dv)
  local st = dv and state[doc]
  if not st or not st.row_of[line] then return raw_prev_line(doc, line, col, dv) end
  local row = st.row_of[line]
  if row <= 1 then return 1, 1 end
  local target = st.rows[row - 1]
  return target, math.min(col, #doc.lines[target])
end
DocView.translate.next_line = function(doc, line, col, dv)
  local st = dv and state[doc]
  if not st or not st.row_of[line] then return raw_next_line(doc, line, col, dv) end
  local row = st.row_of[line]
  if row >= #st.rows then return #doc.lines, math.huge end
  local target = st.rows[row + 1]
  return target, math.min(col, #doc.lines[target])
end

-- ---------------------------------------------------------------------------
-- 命令
-- ---------------------------------------------------------------------------
command.add(nil, {
  ["guides:toggle"] = function()
    guides_on = not guides_on
    save_guides()
    core.redraw = true
    core.status_view:show_message("i", style.text,
      guides_on and "缩进参考线：开" or "缩进参考线：关")
  end,
  ["fold:toggle"] = function()
    local dv = core.active_view
    if not (dv and dv.doc and dv:is(DocView)) then return end
    local st = ensure(dv.doc)
    local line = dv.doc:get_selection()
    local start = find_fold_start(st, line)
    if start then
      toggle_fold(dv.doc, start)
    else
      core.status_view:show_message("i", style.text, "此处没有可折叠的块")
    end
  end,
  ["fold:collapse-all"] = function()
    local dv = core.active_view
    if not (dv and dv.doc and dv:is(DocView)) then return end
    local st = ensure(dv.doc)
    for s, e in pairs(st.folds) do st.collapsed[s] = e end
    st.rows_dirty = true
    core.redraw = true
  end,
  ["fold:expand-all"] = function()
    local dv = core.active_view
    if not (dv and dv.doc and dv:is(DocView)) then return end
    local st = ensure(dv.doc)
    st.collapsed = {}
    st.rows_dirty = true
    core.redraw = true
  end,
})
keymap.add {
  ["ctrl+f9"] = "fold:toggle",
}

-- 对外状态口（挂 config，供 assa_layout 工具栏「折叠全文/展开全文」单按钮用）：
-- ① 当前文档有无折叠 —— 绘制时实时决定按钮文字（有→展开全文，无→折叠全文）
-- ② 按钮折叠/展开后落盘 —— 只有按钮触发调用；手动三角=临时操作不入记录
config.assa_any_collapsed = function(doc)
  if type(doc) ~= "table" or type(doc.lines) ~= "table" then return false end
  local st = ensure(doc)
  return next(st.collapsed) ~= nil
end
config.assa_fold_record = function(doc)
  if type(doc) == "table" and type(doc.lines) == "table" then
    save_fold_record(doc)
  end
end
-- 断点表对外口（assa_luna 运行前写 luna_bp.txt 用）
config.assa_get_bps = function(doc)
  if type(doc) ~= "table" or type(doc.lines) ~= "table" then return {} end
  local st = ensure(doc)
  return st.bps
end

-- 断点开关对外口（断点页点 [x] 取消用；与行号区点击同一套存储+落盘）
-- on = true 设断点 / false 或 nil 取消
config.assa_set_bp = function(doc, line, on)
  if type(doc) ~= "table" or type(doc.lines) ~= "table" then return end
  line = tonumber(line)
  if not line or line < 1 or line > #doc.lines then return end
  local st = ensure(doc)
  if on then st.bps[line] = true else st.bps[line] = nil end
  bp_sync(doc)
  core.assa_bp_ver = (core.assa_bp_ver or 0) + 1
  core.redraw = true
end

-- 断点页数据源：把持久记录 bp_state.lua 摊平成行（跨重启，含未打开的文件）
--   每条 { key, file, line, doc, on }
--     doc = 该文件此刻已打开的文档（未打开为 nil → 记录仍在、但无活断点）
--     on  = 此行当前是否有活断点
config.assa_bp_list = function()
  local open = {}
  for _, doc in ipairs(core.docs) do
    if type(doc) == "table" and type(doc.lines) == "table" then
      local k = doc_path(doc)
      if k then open[k] = doc end
    end
  end
  local out = {}
  for key, rec in pairs(BP_REC) do
    if type(rec) == "table" and type(rec.b) == "table" then
      local doc = open[key]
      local st = doc and state[doc]
      for _, l in ipairs(rec.b) do
        out[#out+1] = {
          key = key,
          file = key:match("([^/]+)$") or key,
          line = l,
          doc = doc,
          -- 源码文本（文件没开就取不到，断点页会改显文件名+原因）
          text = (doc and doc.lines[l])
            and tostring(doc.lines[l]):gsub("^%s+", ""):gsub("%s+$", "") or nil,
          on = (st and st.bps[l]) or false,
        }
      end
    end
  end
  table.sort(out, function(a, b)
    if a.key ~= b.key then return a.key < b.key end
    return a.line < b.line
  end)
  return out
end

-- 断点页点 [x]：删一条记录并落盘。文件开着则顺带取消该行活断点。
config.assa_bp_remove = function(key, line)
  if type(key) ~= "string" then return end
  line = tonumber(line)
  local rec = BP_REC[key]
  if rec and type(rec.b) == "table" and line then
    for i = #rec.b, 1, -1 do
      if rec.b[i] == line then table.remove(rec.b, i) end
    end
    if #rec.b == 0 then BP_REC[key] = nil end
    bp_write()
  end
  for _, doc in ipairs(core.docs) do -- 文件开着 → 同步取消活断点
    if type(doc) == "table" and type(doc.lines) == "table" and doc_path(doc) == key then
      local st = state[doc]
      if st and st.bps[line] then st.bps[line] = nil end
    end
  end
  core.assa_bp_ver = (core.assa_bp_ver or 0) + 1
  core.redraw = true
end

core.log("plugin loaded: code_fold（代码折叠：行号槽点三角 / ctrl+f9）")
