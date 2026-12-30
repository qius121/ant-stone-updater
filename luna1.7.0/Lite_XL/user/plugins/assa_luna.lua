-- assa_luna.lua
-- mod-version:3 priority:210
-- editer ↔ luna 对接 第一阶段：运行 / 停止 / 重新加载 / 状态
-- 通过 user/luna_pipe.ps1 与游戏内 luna_core 的命名管道通信
-- priority 210 > assa_layout(200)，后加载覆盖其中的占位命令

local core = require "core"
local command = require "core.command"
local common = require "core.common"
local config = require "core.config"
local keymap = require "core.keymap"
local style = require "core.style"
local StatusView = require "core.statusview"

local PS_PATH      = USERDIR .. PATHSEP .. "luna_pipe.ps1"
local CTL_PATH     = USERDIR .. PATHSEP .. "luna_ctl.exe"
local TARGET_FILE  = USERDIR .. PATHSEP .. "luna_target.txt"
local RESULT_FILE  = USERDIR .. PATHSEP .. "luna_result.txt"
local OUT_FILE     = USERDIR .. PATHSEP .. "luna_out.txt"   -- con/log 转档（游戏内写，这里回读）

-- ★ 行内变量显示开关（2026-10-20）——改这里就能开关
--   true  = 暂停（单步/断点停住）时，在当前行行尾用橙色显示本行变量和值
--   false = 只显示行高亮，不显示行内变量
-- 工具栏"行显"按钮/命令 assa:toggle-inline-vars 也能切（记住到 user\inline_vars.lua）
local INLINE_VARS_ON = true

local luna = {
  pid     = nil,   -- 发现的游戏 PID
  running = false, -- 已知运行状态（缓存）
  busy    = false, -- 有动作进行中
}

-- 调试开关与会话状态（调试步骤1 · 2026-10-19）--------------------------
-- enabled : 调试总开关，user/debug_btn.lua 持久化；开=运行脚本进调试模式
-- session : 本地调试会话态 nil / "running" / "paused"（步骤2 起接共享内存实况）
-- 三处运行入口（工具栏运行 / 命令树双击 / 文件树双击）同一后端，开关只判一处。
local DBG_BTN_FILE = USERDIR .. PATHSEP .. "debug_btn.lua"
local dbg = { enabled = false, session = nil }
local _bp_hit_done = false  -- 断点命中去重（每轮轮询只跳一次）
local dbg_cur_line = nil    -- 当前高亮行（nil=不点亮）
local dbg_cur_paused = false -- true=暂停态（绿） false=运行态（橙）
do
  local ok, t = pcall(dofile, DBG_BTN_FILE)
  if ok and type(t) == "table" and t.enabled ~= nil then dbg.enabled = not not t.enabled end
end
local function save_dbg_btn()
  local f = io.open(DBG_BTN_FILE, "w")
  if f then
    f:write("-- ASSA debug-mode toggle (auto-written). UTF-8, no BOM.\n"
      .. "return { enabled = " .. tostring(dbg.enabled) .. " }\n")
    f:close()
  end
end
core.assa_dbg = dbg                          -- 跨插件状态源（断点下发 / 实况接线读）
config.assa_debug_enabled = function() return dbg.enabled end

-- 调试组按钮同步：钮1 开关态文字/配色；钮2 运行⇄暂停（原暂停钮）--------
local DBTN_GREEN = { bg = { 40, 116, 62, 255 }, fg = { 235, 255, 238, 255 }, bd = { 88, 176, 108, 255 } }
local function sync_debug_btns()
  local bt = core.assa_debug_btns
  if not bt then return end
  local t1 = dbg.enabled and "调试·开" or "调试·关"
  local c1 = dbg.enabled and DBTN_GREEN or nil
  local t2 = (dbg.session == "running") and "暂停"
         or (dbg.session == "paused")  and "继续" or "运行"
  -- 2026-10-20 CPU 优化：只在文字/配色真的变了才重绘。
  -- 原来无条件 core.redraw = true，而 sync_debug_btns() 在每次状态轮询
  -- （0.5s 一拍）都被调 → 每拍一次全窗重绘（指令树 415 条 + 日志 + 变量页），
  -- 跑脚本时 editer CPU 直接到 10~16%。轮询时状态多半没变，文字也没变。
  if bt[1].t == t1 and bt[1].col == c1 and bt[2].t == t2 then return end
  bt[1].t = t1
  bt[1].col = c1
  bt[2].t = t2
  core.redraw = true
end

local function status_info(msg)
  -- 本版 StatusView 无 set_message，用 show_message(icon, icon_color, text)；pcall 防差异
  pcall(core.status_view.show_message, core.status_view, "i", style.accent, msg)
end

-- 错误码 → 中文提示
local ERR_MSG = {
  nogame          = "未发现游戏管道（游戏未启动或 luna 未注入）",
  notarget        = "目标文件未写入",
  nofile          = "目标文件不存在（可能未保存成功）",
  toobig          = "脚本超过 64KB 管道上限",
  connect         = "连接管道失败",
  busy_or_timeout = "未检测到启动（脚本可能已在运行，请先停止）",
  timeout         = "停止确认超时",
  baction         = "未知动作",
  uitimeout       = "助手超时无响应",
  -- ascrun（ASC 脚本走 luna.exe 的 ASC 面板）专用
  busy            = "ASC 脚本正在运行，请先停止",
  noasc           = "未找到 luna 的 ASC 通道（luna 未启动或版本过旧）",
  noext           = "不是 .asc/.txt 脚本，不在 ASC 运行范围",
  enc             = "脚本不是 GBK 编码，已拒绝运行",
  click           = "启动按钮不可用（脚本可能在运行）",
  load            = "脚本载入 ASC 列表失败",
}

local function on_error(out)
  local code = out:match("^err%s+(%S+)$") or out
  status_info("luna：" .. (ERR_MSG[code] or ("错误 " .. code)))
end

-- 结果处理 ------------------------------------------------------

local function on_run_result(out)
  local pid = out:match("^ok%s+(%d+)$")
  if pid then
    luna.pid = tonumber(pid)
    luna.running = true
    _bp_hit_done = false -- 新一轮运行：复位断点去重
    dbg.session = dbg.enabled and "running" or nil -- 开关开=进调试会话，关=纯运行
    sync_debug_btns()
    status_info("luna：脚本已发送 PID=" .. pid .. (dbg.enabled and "（调试模式）" or ""))
    core.log("assa_luna: 运行成功 (PID %s)%s", pid, dbg.enabled and " [调试]" or "")
  else
    on_error(out)
  end
end

-- ASC 脚本（luna.exe 的 ID95 列表 + 启动按钮）结果：只回 ok <pid> / err xxx
local function on_ascrun_result(out)
  local pid = out:match("^ok%s+(%d+)$")
  if pid then
    luna.pid = tonumber(pid)
    luna.running = true
    sync_debug_btns()
    status_info("luna：ASC 脚本已发送运行 PID=" .. pid)
    core.log("assa_luna: ASC 运行成功 (PID %s)", pid)
  else
    on_error(out)
  end
end

local function on_stop_result(out)
  local pid = out:match("^ok%s+(%d+)$")
  if pid then
    luna.pid = tonumber(pid)
    luna.running = false
    _bp_hit_done = false -- 停止：复位断点去重
    dbg.session = nil
    core.assa_vars = { sys = {}, usr = {}, exp = {} } -- 清变量面板
    -- 版本戳递增（2026-10-20 CPU 优化配套）：整表被换掉，变量页必须重建行
    core.assa_vars_ver = (core.assa_vars_ver or 0) + 1
    core.redraw = true
    sync_debug_btns()
    status_info("luna：已停止 PID=" .. pid)
    core.log("assa_luna: 停止成功 (PID %s)", pid)
  else
    on_error(out)
  end
end

local function on_list_result(out)
  local pid = out:match("(%d+)")
  if pid then
    luna.pid = tonumber(pid)
    core.log("assa_luna: 发现游戏 PID %s", pid)
  else
    luna.pid = nil
    luna.running = false
  end
end

-- 断点文件写入（步骤3 · 2026-10-19）----------
local BP_FILE = USERDIR .. PATHSEP .. "luna_bp.txt"
local EXP_FILE = USERDIR .. PATHSEP .. "luna_exp.txt" -- 单步打包：当前展开路径清单（一行一条）

-- 记住最近的文档视图：工具栏按钮点击时 active_view 可能不是 DocView
local last_doc_view

local function write_breakpoints()
  local view = core.active_view
  local doc = view and view.doc
  if not doc then
    view = last_doc_view
    doc = view and view.doc
  end
  if not doc then return end
  -- 从 code_fold 的 st.bps 收集断点行号
  local bps = {}
  if config.assa_get_bps then
    local ok, t = pcall(config.assa_get_bps, doc)
    if ok and type(t) == "table" then
      for line, on in pairs(t) do
        if on then bps[#bps+1] = line end
      end
    end
  end
  table.sort(bps)
  local f = io.open(BP_FILE, "w")
  if not f then return end
  for _, ln in ipairs(bps) do f:write(tostring(ln), "\n") end
  f:close()
end

-- 断点命中跳转（槽4=3 时调用）----------
local function jump_to_bp_line(line)
  local view = core.active_view
  local doc = view and view.doc
  if not doc then
    view = last_doc_view
    doc = view and view.doc
  end
  if not doc then return end
  if line and line > 0 and line <= #doc.lines then
    doc:set_selection(line, 1, line, 1)
    -- 直接设滚动位置（scroll_to_make_visible 在轮询回调里会触发 nil 比较）
    if view.scroll and view.get_line_height then
      local lh = view:get_line_height()
      local target = math.max(0, (line - 5) * lh)
      view.scroll.to.y = target
    end
  end
end

-- 前置声明（step 命令/fetch_vars 在定义前引用；fetch_vars/expand_var 也在 launch 定义前引用它）
local silent_status
local fetch_vars
local write_exp_list
local launch
local expand_var

local function on_status_result(out)
  local pid, found, running, seq, dbgstate, curline = out:match("^st%s+(%-?%d+)%s+(%d)%s+(%-?%d+)%s+(%-?%d+)%s*(%-?%d*)%s*(%-?%d*)")
  if pid and tonumber(pid) > 0 then
    luna.pid = tonumber(pid)
    luna.running = (tonumber(running) == 1)
  else
    luna.pid = nil
    luna.running = false
  end
  -- 手动查状态时顺带校准调试会话；自然结束的自动轮询=步骤6
  local ds = tonumber(dbgstate)
  local sess
  if not luna.running then
    sess = nil
  elseif ds == 3 then
    sess = "paused"
    -- 断点命中：设高亮行 + 跳转（只在首次进入时触发，避免轮询重复）
    if not _bp_hit_done then
      _bp_hit_done = true
      local bp_line = tonumber(curline)
      if bp_line then
        dbg_cur_line = bp_line
        dbg_cur_paused = true
        core.assa_dbg_line = bp_line
        core.redraw = true
        jump_to_bp_line(bp_line)
      end
      status_info("luna：断点命中 第" .. tostring(bp_line) .. "行（点击\"运行\"继续）")
    end
  elseif ds == 2 then
    sess = "paused"
    -- 手动暂停：点亮当前行
    local pl = tonumber(curline)
    if pl and pl > 0 then
      dbg_cur_line = pl
      dbg_cur_paused = true
      core.assa_dbg_line = pl
      core.redraw = true
    end
  elseif ds == 1 and dbg.enabled then
    sess = "running"
    -- 继续运行：清掉暂停高亮
    if dbg_cur_line then
      dbg_cur_line = nil
      dbg_cur_paused = false
      core.assa_dbg_line = nil
      core.redraw = true
    end
  elseif dbg.enabled then
    sess = "running"
  else
    sess = nil
  end
  if sess ~= dbg.session then
    dbg.session = sess
    if sess ~= "paused" then _bp_hit_done = false end -- 离开暂停态=复位，下次断点可再触发
    sync_debug_btns()
    -- 暂停=拉取变量
    -- 2026-10-20：继续在途（ctl 自己会打包回传）时不再重复拉——两条路同时写
    -- 同一个 luna_vars.txt 会互相覆盖，等 ctl 回包即可
    if sess == "paused" and fetch_vars and not dbg.cont_inflight then fetch_vars() end
  end
  -- 运行中实时：调试开+脚本跑着 → 顺带刷全局（用户组实时可见）。
  -- !! match 捕获的是字符串，必须 tonumber——直接 == 数字恒 false（实测陷阱）
  -- 2026-10-20 CPU 优化：变量改由 poll 回包【顺带】带回（一次进程往返拿
  -- 状态+变量），这里不再单独拉 —— 每次单独拉 = 一个 ctl 进程 + 一次
  -- 全窗重绘（变量面板几百行），是 CPU 的第一大头。
  -- 2 秒一次对"运行中变量实时可见"仍然够用（原来也是 1 秒级）。
end

-- 变量面板数据（步骤5）-----------------------------------------------
core.assa_vars = { sys = {}, usr = {}, exp = {} } -- sys=系统 usr=用户 exp=展开缓存
core.assa_vars_ver = 0 -- 数据版本戳：变量页据此判断是否需要重建行（2026-10-20 CPU 优化）

-- 解析 luna_vars.txt 内容 → core.assa_vars（L/G 行 + 打包的 P/E 展开块一起吃）
local function parse_vars(content)
  local v = core.assa_vars
  v.sys, v.usr = {}, {}
  local cur = nil -- P|路径 之后的 E| 行归属
  for line in content:gmatch("[^\r\n]+") do
    if line:match("^L|") then
      -- L|帧|名|类型|作用域|值（帧号暂不显示）
      local _, name, typ, scope, val = line:match("^L|(%d+)|([^|]+)|([^|]+)|([^|]+)|(.+)$")
      if name then v.usr[#v.usr+1] = { name=name, type=typ, scope=scope, value=val } end
    elseif line:match("^G|") then
      -- G|名|类型|作用域|是否系统|值（值放最后：可以含 |，2026-10-19 改序防丢行）
      local name, typ, scope, sysflag, val = line:match("^G|([^|]+)|([^|]+)|([^|]+)|(%d+)|(.+)$")
      if name then
        local row = { name=name, type=typ, scope=scope, value=val }
        if sysflag == "1" then v.sys[#v.sys+1] = row else v.usr[#v.usr+1] = row end
      end
    elseif line:match("^P|") then
      -- P|路径：到此行 = 该展开层整层刷新（打包回传，成员增删即时可见）
      cur = line:match("^P|(.+)$")
      if cur then v.exp[cur] = {} end
    elseif line:match("^E|") and cur then
      -- E|键名|类型|值
      local key, typ, val = line:match("^E|([^|]+)|([^|]+)|(.+)$")
      if key then v.exp[cur][#v.exp[cur]+1] = { key=key, type=typ, value=val } end
    end
  end
  -- 名字 → 变量条目索引（行内变量显示用，2026-10-20）
  -- 只收【局部 + 用户全局】：系统全局（table/string/math 这些标准库）不进索引，
  -- 否则 `table.insert(arr, {})` 这行会显示 "table = table: 0x..."，噪音盖住真变量。
  -- 局部优先：同名时局部覆盖全局（作用域就近原则，和编辑器一致）。
  local map = {}
  for _, row in ipairs(v.usr) do
    if row.scope ~= "local" then map[row.name] = row end
  end
  for _, row in ipairs(v.usr) do
    if row.scope == "local" then map[row.name] = row end
  end
  core.assa_varmap = map
  -- 版本戳递增：变量页据此判断是否重建行（2026-10-20 CPU 优化）
  core.assa_vars_ver = (core.assa_vars_ver or 0) + 1
end

-- 行内变量显示总开关（2026-10-20）：true = 在当前调试行行尾显示本行变量和值
-- 持久化 user/inline_vars.lua（和 debug_btn.lua 同款）；命令 assa:toggle-inline-vars 切换。
-- 关闭后绘制时整段跳过（find_line_vars 都不调）。
local INLINE_VARS_FILE = USERDIR .. PATHSEP .. "inline_vars.lua"
core.assa_inline_vars = INLINE_VARS_ON
do
  local ok, t = pcall(dofile, INLINE_VARS_FILE)
  if ok and type(t) == "table" and t.enabled ~= nil then core.assa_inline_vars = not not t.enabled end
end
local function save_inline_vars()
  local f = io.open(INLINE_VARS_FILE, "w")
  if f then
    f:write("-- ASSA inline-vars toggle (auto-written). UTF-8, no BOM.\n"
      .. "return { enabled = " .. tostring(core.assa_inline_vars) .. " }\n")
    f:close()
  end
end

-- 行内变量显示（VSCode 式 · 2026-10-20）--------------------------------
-- 单步/断点停住时，在当前行行尾用橙色显示"本行涉及的变量 = 值"。
-- 本行变量怎么定：把该行源码里的标识符（去注释/字符串/关键字）拿出来，
-- 到变量表里查——查得到的就是变量，查不到的是函数名/未定义名，忽略。
-- 这样不用改游戏侧导出格式，纯 editer 侧就能做。
local LUA_KW = {
  ["and"]=1, ["break"]=1, ["do"]=1, ["else"]=1, ["elseif"]=1, ["end"]=1,
  ["false"]=1, ["for"]=1, ["function"]=1, ["goto"]=1, ["if"]=1, ["in"]=1,
  ["local"]=1, ["nil"]=1, ["not"]=1, ["or"]=1, ["repeat"]=1, ["return"]=1,
  ["then"]=1, ["true"]=1, ["until"]=1, ["while"]=1, ["self"]=1,
}

-- 去掉注释与字符串字面量（否则注释里的词/字符串内容会被当成变量）
local function strip_code(text)
  local out, i, n = {}, 1, #text
  while i <= n do
    local c = text:sub(i, i)
    local two = text:sub(i, i + 1)
    if two == "--" then
      if text:sub(i + 2, i + 3) == "[[" then       -- 长注释 --[[ ... ]]
        local e = text:find("]]", i + 4, true)
        i = (e and e + 2) or (n + 1)
      else                                          -- 行注释
        i = n + 1
      end
    elseif two == "[[" then                         -- 长字符串 [[ ... ]]
      local e = text:find("]]", i + 2, true)
      i = (e and e + 2) or (n + 1)
    elseif c == '"' or c == "'" then                 -- 普通字符串（处理转义）
      local j = i + 1
      while j <= n do
        local ch = text:sub(j, j)
        if ch == "\\" then j = j + 2
        elseif ch == c then break
        else j = j + 1 end
      end
      out[#out + 1] = " "                            -- 用空格顶替，避免前后词粘连
      i = j + 1
    else
      out[#out + 1] = c
      i = i + 1
    end
  end
  return table.concat(out)
end

-- 取一行里的候选变量名（去重、保序）
local function line_idents(text)
  local ids, seen = {}, {}
  local s = strip_code(text)
  for id in s:gmatch("[%a_][%w_]*") do
    if not LUA_KW[id] and not seen[id] then
      seen[id] = true
      ids[#ids + 1] = id
    end
  end
  return ids
end

-- for 循环的循环变量：for i = 1, n do / for k, v in pairs(t) do
-- 停在 for 那一行时，循环变量还没创建（Lua 语义：进循环体才有），
-- 栈上和变量页里都查不到 → 这里标 ?（此刻无值），不编造初值。
local function for_vars(src)
  local out = {}
  local a, b = src:match("^%s*for%s+([%a_][%w_]*)%s*,%s*([%a_][%w_]*)%s+in%s")
  if a then
    out[#out + 1] = a
    out[#out + 1] = b
    return out
  end
  local c = src:match("^%s*for%s+([%a_][%w_]*)%s*=")
  if c then out[#out + 1] = c end
  return out
end

-- ★ 专用函数：找出"当前行涉及的变量"
--   ① 取该行源码里的标识符（去注释/字符串/关键字）
--   ② 在变量索引里查（局部优先于全局；系统库 table/string/math 不进索引）
--   ③ for 循环变量查不到 → 标"此刻无值"（Lua 语义：进循环体才有真值）
-- 返回：{ {name="x", value="6", known=true}, {name="i", value="?", known=false}, ... }
local function find_line_vars(src)
  local map = core.assa_varmap or {}
  local fvset = {}
  for _, fv in ipairs(for_vars(src)) do fvset[fv] = true end
  local out = {}
  for _, id in ipairs(line_idents(src)) do
    local e = map[id]
    if e then
      out[#out + 1] = { name = id, value = tostring(e.value or ""), known = true }
    elseif fvset[id] then
      out[#out + 1] = { name = id, value = "?", known = false }
    end
  end
  return out
end

-- 变量列表 → 显示文本 "x = 6   i = ?"
local function format_line_vars(list)
  local parts = {}
  for _, it in ipairs(list) do
    local v = it.value
    if #v > 48 then v = v:sub(1, 48) .. "…" end
    parts[#parts + 1] = it.name .. " = " .. v
  end
  return table.concat(parts, "   ")
end

-- 带缓存的组合（draw 每帧都调，不缓存就是白烧 CPU）。
-- 缓存键：行号 + 变量版本戳 + 行源码（改了代码也要重算）
local inline_cache = { line = 0, ver = -1, src = "", text = "" }
local function inline_values(line, src)
  local ver = core.assa_vars_ver or 0
  if inline_cache.line == line and inline_cache.ver == ver and inline_cache.src == src then
    return inline_cache.text
  end
  local t = format_line_vars(find_line_vars(src))
  inline_cache = { line = line, ver = ver, src = src, text = t }
  return t
end

-- 当前打开的文档是不是被调试的那份脚本？
-- 不是就别画行内变量：行号是游戏侧报的，文件对不上会显示成别的行的值（误导）。
local function debug_doc_match(doc)
  local tgt = core.assa_target_path
  if not tgt or not doc then return true end          -- 不知道在跑谁 → 不拦
  local f = doc.abs_filename
  if not f then return false end
  return common.normalize_path(tgt) == common.normalize_path(f)
end

-- 解析展开结果 → core.assa_vars.exp[path]
local function parse_expand(content, path)
  local v = core.assa_vars
  v.exp[path] = {}
  for line in content:gmatch("[^\r\n]+") do
    -- E|键名|类型|值
    local key, typ, val = line:match("^E|([^|]+)|([^|]+)|(.+)$")
    if key then v.exp[path][#v.exp[path]+1] = { key=key, type=typ, value=val } end
  end
  -- 版本戳递增（2026-10-20 CPU 优化配套）：展开成员变了必须让变量页重建行，
  -- 否则缓存行不失效 → 点 + 号看不到成员，得再点一次才出来（实测踩过）。
  core.assa_vars_ver = (core.assa_vars_ver or 0) + 1
end

-- poll 回包：第一行状态，其后是变量正文（一次进程往返拿两样）
-- !! 必须放在 parse_vars 定义之后：它要用 parse_vars，strict 模式下
--    提前引用未定义的局部变量会直接报错（2026-10-20 实测踩过）。
local function on_poll_result(out)
  local nl = out:find("\r?\n")
  local st = nl and out:sub(1, nl - 1) or out
  local body = nl and out:sub(nl + 1) or ""
  on_status_result(st)
  if body ~= "" then
    parse_vars(body)
    core.redraw = true
  end
end

-- 获取全量变量（暂停时调用）。暂停走打包（B 方案同款 · 2026-10-20）：
-- 清单文件一次进程往返带回"全量 + 所有已展开表"——耗时与展开表数量无关，
-- 这是"二次继续间时间"的大头（旧版 N 张表 = N 次串行往返）。清单没写成
-- 或回包里没有打包块（降级助手不认清单）才退老保鲜链，新鲜度两路等价。
-- live=1: 运行中轮询——C 侧只导全局（运行态不安全遍历栈），不发展开链
fetch_vars = function(live)
  -- 运行中轮询：忙=上轮结果还没回，静默跳过下轮再来（不弹"上一个操作还没完成"）
  if live and luna.busy then return end
  if live then
    launch("vars", function(out)
      local body = out:match("^ok\r?\n?(.*)$")
      if body then
        parse_vars(body)
        core.redraw = true
      end
    end)
    return
  end
  -- 暂停：写展开清单 → 打包请求（argv[3] 带清单路径）
  local expfile = (write_exp_list and write_exp_list()) and EXP_FILE or nil
  launch("vars", function(out)
    local body = out:match("^ok\r?\n?(.*)$")
    if body then
      parse_vars(body)
      core.redraw = true
    end
    local paths = core.assa_expanded_paths and core.assa_expanded_paths() or {}
    if #paths == 0 then return end
    -- 回包含 P| 打包块 = 所有展开层已一次刷新，免链
    if expfile and body and (body:match("^P|") or body:find("\nP|", 1, true)) then
      return
    end
    -- 兜底保鲜链：按路径字典序（父在前）串行发，避开 launch 的 busy 互斥
    table.sort(paths)
    local i = 0
    local function next_expand()
      i = i + 1
      if paths[i] then expand_var(paths[i], next_expand) end
    end
    next_expand()
  end, expfile)
end

-- 展开某个表变量（path 形如 "local:tbl" / "local:tbl.a[1]" / "global:mytbl.key"）。
-- 返回是否受理；on_done 在结果回来或被拒时都会调（保鲜链推进用）
expand_var = function(path, on_done)
  if #path > 240 then -- C 端路径缓冲 256：超长直接拒绝，防截断后展开错表
    status_info("luna：路径过深，暂不支持展开")
    if on_done then on_done() end
    return false
  end
  local accepted = launch("vars", function(out)
    local body = out:match("^ok\r?\n?(.*)$")
    if body then
      parse_expand(body, path)
      core.redraw = true
    end
    if on_done then on_done() end
  end, path)
  if not accepted and on_done then on_done() end
  return accepted
end

core.assa_fetch_vars = fetch_vars       -- 跨插件口：暂停时调
core.assa_expand_var = expand_var       -- 跨插件口：展开表时调
core.assa_inline_values = inline_values -- 跨插件口：行内变量文本（调试用/自测）

-- 异步启动 PS 助手：写结果文件，线程轮询取回（不卡 UI）----------
-- 注意：赋值给 183 行前置声明的 launch（不能写 local function launch——
-- 那会另立新局部，fetch_vars/expand_var 里引用的还是全局 nil）

launch = function(action, on_result, extra_arg)
  if luna.busy then
    status_info("luna：上一个操作还没完成")
    return false
  end
  os.remove(RESULT_FILE)
  -- 内置 process API 直连起进程: 不经 cmd.exe。黑窗根因 = io.popen/start 必然生 cmd.exe
  -- (控制台程序, GUI 父进程生它必闪新控制台); luna_ctl.exe 是 GUI 子系统 → 直连零窗口。
  -- 缺 exe 时降级回 PowerShell 助手(同样直连 spawn, 自身窗口用 -WindowStyle Hidden 抑制)。
  local ok, err = pcall(function()
    if system.get_file_info(CTL_PATH) then
      local args = { CTL_PATH, action, RESULT_FILE }
      if extra_arg then args[#args+1] = extra_arg end
      luna._proc = process.start(args)
    else
      local args = {
        "powershell", "-NoProfile", "-WindowStyle", "Hidden", "-ExecutionPolicy", "Bypass",
        "-File", PS_PATH, "-Action", action, "-Result", RESULT_FILE,
      }
      if extra_arg then args[#args+1] = "-Path"; args[#args+1] = extra_arg end
      luna._proc = process.start(args)
    end
  end)
  if not ok then core.log("assa_luna: 启动助手失败 %s", tostring(err)) end
  luna.busy = true
  core.add_thread(function()
    local t = system.get_time()
    while system.get_time() - t < 20 do
      -- 2026-10-20 CPU 优化：0.02→0.05（50次/秒→20次/秒唤醒）。
      -- lite-xl 每次协程唤醒都会走一次 core.step()，有 redraw 时全窗重绘
      -- （指令树 415 条 + 日志 + 变量页），唤醒频率直接等于 CPU 占用。
      -- 回包察觉从 ~20ms 变 ~50ms，无感（ctl 本地起进程 <10ms）。
      local f = io.open(RESULT_FILE, "rb")
      if f then
        local out = (f:read("*a") or ""):gsub("%s+$", "")
        f:close()
        if out ~= "" then
          luna.busy = false
          on_result(out)
          return
        end
      end
      coroutine.yield(0.05)
    end
    luna.busy = false
    on_result("err uitimeout")
  end)
  return true
end

-- con / log.* 转档回读（2026-10-23）--------------------------------------
-- 游戏内脚本的 con() / log.* 由 luna_core 除控制台外，再追加一份写进
-- user/luna_out.txt；这里低频轮询，把新增内容逐行送进日志面板（常开）。
--   · 0.25s 一次，比 launch() 的 0.05s 还慢 —— 纯日志不需要快，而 lite-xl
--     每次协程唤醒都可能触发全窗重绘（2026-10-20 那次 CPU 优化的教训）；
--   · 首次只定位到文件末尾、不回放历史，免得一开 editer 就灌进 512KB 旧日志；
--   · 每次最多读 8KB，再用 out_pending 收着跨次的半行，避免刷屏一次灌爆 UI。
local out_pos, out_pending = nil, ""

core.add_thread(function()
  do -- 首次定位：直接跳到末尾，只收新增
    local f = io.open(OUT_FILE, "rb")
    if f then out_pos = f:seek("end"); f:close() end
  end
  while true do
    coroutine.yield(0.25)
    local f = io.open(OUT_FILE, "rb")
    if f then
      local size = f:seek("end")
      if not out_pos or size < out_pos then out_pos = 0 end  -- 文件被截断重来
      if size > out_pos then
        f:seek("set", out_pos)
        local chunk = f:read(8192)
        f:close()
        if chunk and chunk ~= "" then
          out_pos = out_pos + #chunk
          local data = out_pending .. chunk
          local last = 0
          for nl in data:gmatch("()\r?\n") do last = nl end
          if last > 0 then
            out_pending = data:sub(last + 1)   -- 末尾半行留到下次
            for line in data:sub(1, last):gmatch("[^\r\n]+") do
              -- 进"输出"页（与"日志"分开）；布局插件没加载时退回日志面板
              if core.assa_output_push then
                core.assa_output_push(line)
              else
                core.log("luna: %s", line)
              end
            end
          else
            out_pending = data                  -- 一行都还没收齐
          end
        end
      else
        f:close()
      end
    end
  end
end)

-- 目标文件准备：保存当前文档，把路径写给 PS 助手 ----------------

-- 追踪最近文档视图（last_doc_view 已在断点区声明）
core.add_thread(function()
  while true do
    local v = core.active_view
    if v and v.doc then last_doc_view = v end
    -- 2026-10-20 CPU 优化：0.2→0.5s（唤醒即可能触发全窗重绘）。
    -- 切换标签本来就有事件驱动，这里只是兜底，慢一点无感。
    coroutine.yield(0.5)
  end
end)

-- 断点通知：写 luna_bp.txt + break action（launch 已定义，可安全调用）----------
local function send_breakpoints(on_done)
  write_breakpoints()
  launch("break", on_done or function() end, BP_FILE)
end

-- 前置调试魔串再发运行（三入口统一：先 debug/nodebug 定钩子模式，再 run）----------
local function launch_with_dbg(final_action, final_cb)
  local dbg_action = dbg.enabled and "debug" or "nodebug"
  launch(dbg_action, function()
    if dbg.enabled then
      send_breakpoints(function()
        launch(final_action, final_cb)
      end)
    else
      launch(final_action, final_cb)
    end
  end)
end

-- ASC 脚本目录：<luna>\脚本（与 luna 侧 loader 的路径门禁一致）
-- 该目录下的 .asc / .txt 不走 Lua 管道，改走 luna.exe 的 ASC 面板（ctl ascrun）
local SCRIPT_DIR = common.normalize_path(common.dirname(common.dirname(USERDIR)) .. PATHSEP .. "脚本")

local function is_asc_script(path)
  if not path then return false end
  path = common.normalize_path(path)
  local ext = path:lower():match("%.([^%.\\/]+)$")
  if ext ~= "asc" and ext ~= "txt" then return false end
  local p, root = path:lower(), SCRIPT_DIR:lower()
  if p:sub(1, #root) ~= root then return false end
  local ch = p:sub(#root + 1, #root + 1)
  return ch == "" or ch == "/" or ch == "\\"
end

local function prepare_target()
  local view = core.active_view
  local doc = view and view.doc
  if not doc then
    view = last_doc_view
    doc = view and view.doc
  end
  if not doc then
    status_info("luna：请先在编辑区打开一个脚本文件")
    return false
  end
  -- 本版 Doc: filename=相对工程目录, abs_filename=绝对路径(照 doc/init.lua reset_syntax 的解析)
  local path = doc.abs_filename
  if not path and doc.filename then
    path = core.project_dir .. PATHSEP .. doc.filename
  end
  if not path then
    status_info("luna：当前文件未保存过，请先另存到磁盘")
    return false
  end
  path = common.normalize_path(path)
  if doc:is_dirty() then doc:save() end
  local f = io.open(TARGET_FILE, "wb")
  if not f then
    status_info("luna：无法写入目标文件")
    return false
  end
  f:write(path)
  f:close()
  return path
end

-- 命令：覆盖 assa_layout 的占位实现 --------------------------------

-- 写当前展开路径清单（单步/暂停打包用，一行一条；空=空清单，C 只回全量）
-- 成功返回 true（fetch_vars 据此决定走打包还是退老链）。由 185 行前置声明
-- 承接为局部函数——fetch_vars（定义在本函数之前）体内可安全引用。
write_exp_list = function()
  local paths = core.assa_expanded_paths and core.assa_expanded_paths() or {}
  local f = io.open(EXP_FILE, "wb")
  if not f then return false end
  for _, p in ipairs(paths) do f:write(p, "\n") end
  f:close()
  return true
end

-- 单步公共尾：step 结果自带打包正文（全量 + 所有已展开表的成员，ctl 停住后
-- 一次冻结拍全写完——B 方案 2026-10-19：表内变化即时新鲜且零二次往返）。
-- 有正文直接解析（parse_vars 连 P/E 展开块一起吃）；正文缺失（如脚本已
-- 结束）才回落二次拉取。返回 false = 结果格式不对（交 on_error）。
local function step_result(out)
  local ds, line = out:match("^ok%s+(%d+)%s+(%-?%d+)")
  if not ds then return false end
  local d = tonumber(ds)
  if d == 2 or d == 3 then
    dbg.session = "paused"
    local ln = tonumber(line)
    if ln and ln > 0 then
      dbg_cur_line = ln; dbg_cur_paused = true
      core.assa_dbg_line = ln; core.redraw = true
      jump_to_bp_line(ln)
    end
    local body = out:match("^ok%s+%d+%s+%-?%d+\r?\n?(.*)$")
    if body and body:match("%S") then
      parse_vars(body)
      core.redraw = true
    else
      fetch_vars() -- 兜底回落：结果里没带变量
    end
  else
    dbg.session = "running"
  end
  sync_debug_btns()
  return true
end

command.add(nil, {
  -- 行内变量显示开关（2026-10-20）：开=暂停时在当前行行尾显示本行变量和值
  ["assa:toggle-inline-vars"] = function()
    core.assa_inline_vars = not core.assa_inline_vars
    save_inline_vars()
    status_info(core.assa_inline_vars and "行内变量：开（暂停时行尾显示本行变量）"
      or "行内变量：关")
    core.redraw = true
  end,

  -- 调试开关（调试组钮1）：开=运行脚本进调试模式，关=普通运行 ------------
  ["assa:debug-start"] = function()
    dbg.enabled = not dbg.enabled
    save_dbg_btn()
    if not dbg.enabled then dbg.session = nil end -- 关开关=退出调试语义，按钮复位
    sync_debug_btns()
    status_info(dbg.enabled
      and "调试：开 —— 运行脚本将进入调试模式（遇断点暂停）"
      or  "调试：关 —— 运行脚本为普通运行")
  end,

  -- "运行"钮（原暂停，调试组钮2）：无会话=启动调试运行；
  -- 会话中=暂停⇄继续切换（步骤2 已接通）
  ["assa:pause"] = function()
    if not dbg.enabled then
      status_info("调试：关 —— 请先打开调试开关")
    elseif dbg.session == nil then
      command.perform("assa:run-script")
    elseif dbg.session == "running" then
      status_info("luna：暂停中…")
      launch("pause", function(out)
        if out:match("^ok") then
          dbg.session = "paused"
          sync_debug_btns()
          status_info("luna：已暂停（点击\"运行\"继续）")
        else
          on_error(out)
        end
      end)
    elseif dbg.session == "paused" then
      -- 点继续：立即清高亮+复位断点去重（实测：复位必须在这做——轮询的
      -- "离开暂停才复位"看不到这里的会话变化 → _bp_hit_done 卡 true →
      -- 循环里再遇断点只暂停不点亮）
      _bp_hit_done = false
      if dbg_cur_line then
        dbg_cur_line = nil; dbg_cur_paused = false
        core.assa_dbg_line = nil; core.redraw = true
      end
      status_info("luna：继续中…")
      -- 2026-10-20 F9 同款化：ctl 守到"下一次停住"并顺手打包变量，一次进程
      -- 往返（原版只确认解冻+轮询发现+二次抓变量，且确认逻辑恒超时 2 秒——
      -- 实测每次继续空转 2029/2063ms）。回包与单步同格式 → 直接走
      -- step_result：停住=点亮+跳行+变量全鲜；300ms 内无近期断点则回
      -- "ok 1 <行>"（稳定运行，交给状态轮询）。
      dbg.session = "running" -- 先切运行态：让状态轮询能认出"又一次停住"
      dbg.cont_inflight = true -- 继续在途：轮询别重复拉变量（ctl 自己会打包回传）
      write_exp_list()
      local sent = launch("continue", function(out)
        dbg.cont_inflight = false
        local ds = out:match("^ok%s+(%d+)")
        if not step_result(out) then
          on_error(out)
        elseif ds == "0" then
          dbg.session = nil
          sync_debug_btns()
          status_info("luna：脚本已结束")
        elseif ds == "1" then
          status_info("luna：已继续")
        end
      end, EXP_FILE)
      if not sent then
        -- launch 被 busy 拒绝：回调不会来，在途标记必须手动复位（否则变量拉取被永久挡）
        dbg.cont_inflight = false
        dbg.session = "paused"
        sync_debug_btns()
      end
    end
  end,

  ["assa:step-over"] = function()
    if not dbg.enabled then
      status_info("调试：关 —— 请先打开调试开关")
    elseif dbg.session ~= "paused" then
      status_info("luna：请先暂停（断点命中或点\"暂停\"）再单步")
    else
      write_exp_list()
      launch("step", function(out)
        if not step_result(out) then on_error(out) end
      end, EXP_FILE)
    end
  end,

  ["assa:step-in"] = function()
    if not dbg.enabled then
      status_info("调试：关 —— 请先打开调试开关")
    elseif dbg.session ~= "paused" then
      status_info("luna：请先暂停（断点命中或点\"暂停\"）再步入")
    else
      write_exp_list()
      launch("stepin", function(out)
        if not step_result(out) then on_error(out) end
      end, EXP_FILE)
    end
  end,

  ["assa:step-out"] = function()
    if not dbg.enabled then
      status_info("调试：关 —— 请先打开调试开关")
    elseif dbg.session ~= "paused" then
      status_info("luna：请先暂停（断点命中或点\"暂停\"）再步出")
    else
      write_exp_list()
      launch("stepout", function(out)
        if not step_result(out) then on_error(out) end
      end, EXP_FILE)
    end
  end,

  ["assa:run-script"] = function()
    local path = prepare_target()
    if path then
      status_info("luna：发送中…")
      if is_asc_script(path) then
        -- 脚本\ 下的 .asc/.txt：走 luna.exe 的 ASC 面板（灌 ID95 + 启动）
        launch("ascrun", on_ascrun_result)
      else
        launch_with_dbg("run", on_run_result)
      end
    end
  end,

  ["assa:stop-script"] = function()
    status_info("luna：停止中…")
    launch("stop", on_stop_result)
  end,

  ["assa:reload-script"] = function()
    local path = prepare_target()
    if path then
      if is_asc_script(path) then
        status_info("luna：ASC 脚本重载中…")
        launch("ascrun", on_ascrun_result)
      else
        status_info("luna：重载中…")
        launch_with_dbg("reload", on_run_result)
      end
    end
  end,

  ["assa:luna-status"] = function()
    status_info("luna：查询状态…")
    launch("status", function(out)
      on_status_result(out)
      if luna.pid then
        status_info(string.format("luna：PID=%d %s", luna.pid, luna.running and "运行中" or "空闲"))
      else
        status_info("luna：未发现游戏")
      end
    end)
  end,
})

-- 按【文件路径】运行（不依赖编辑区当前文档）：与 assa:run-script 同一后端 ----
local function run_file_path(path)
  if luna.busy then
    status_info("luna：上一个操作还没完成")
    return false
  end
  path = common.normalize_path(path)
  -- 与「运行按钮」同权：该文件若在编辑区开着且有未存改动，先落盘再发
  for _, d in ipairs(core.docs or {}) do
    if d.abs_filename == path and d:is_dirty() then
      d:save()
    end
  end
  local tf = io.open(TARGET_FILE, "wb")
  if not tf then
    status_info("luna：无法写入目标文件")
    return false
  end
  tf:write(path)
  tf:close()
  core.assa_target_path = path -- 被调试的脚本路径（行内变量显示只在这份脚本上出现）
  status_info("luna：发送中…")
  if is_asc_script(path) then
    launch("ascrun", on_ascrun_result)
  else
    launch_with_dbg("run", on_run_result)
  end
  return true
end
core.assa_run_file = run_file_path

-- 文件树：单击照旧「打开」；双击=「运行该文件」（等同按运行按钮）----------
-- 双击的键位真身是 2lclick（core.keymap 先试 Nlclick 再降级 lclick）；
-- keymap.add 默认插队首，但谓词互斥兜底：编辑区双击仍是 doc 选词，各走各路
local oktv, tvview = pcall(require, "plugins.treeview")
if oktv and tvview then
  command.add(function()
    return core.active_view == tvview
  end, {
    ["assa:tree-run-script"] = function()
      local item = tvview.hovered_item or tvview.selected_item
      if not item or item.type == "dir" then return end
      local fname = item.filename or item.abs_filename or ""
      local ext = fname:match("%.[^%.\\/]+$")
      if ext ~= ".lua" and ext ~= ".txt" and ext ~= ".asc" then
        status_info("luna：双击仅运行 .lua/.txt/.asc 脚本")
        return
      end
      run_file_path(item.abs_filename)
    end,
  })
  keymap.add { ["2lclick"] = "assa:tree-run-script" }
  core.log("assa_luna: 文件树双击=运行 已挂 (2lclick)")
end

-- 状态栏 luna 项 ------------------------------------------------

core.status_view:add_item({
  name = "luna",
  alignment = StatusView.Item.RIGHT,
  get_item = function()
    if not luna.pid then
      return { style.dim, style.font, "luna: -" }
    end
    local running = luna.running
    return {
      running and style.accent or style.dim, style.font,
      "luna: " .. (running and "运行 " or "空闲 ") .. luna.pid,
    }
  end,
})

-- 启动时发现一次 ------------------------------------------------

launch("list", on_list_result)

sync_debug_btns() -- 按持久化态初始化调试组按钮文字（钮1 开关态 / 钮2 运行）

-- 调试会话自动复位/暂停察觉：有会话时 1s 一拍静默查状态，脚本跑完自动清会话 ----
-- 2026-10-20 CPU 优化：改用 ctl 的 poll 动作 —— 一次进程往返同时拿
-- 【状态】和【变量】。原来要分两次拉（status 一次 + vars 一次），每秒 2~3 个
-- ctl 进程，每次回包在 editer 里又触发一轮全窗重绘（lite-xl 每次协程唤醒
-- 走 core.step()）→ 跑脚本时 editer CPU 飙到 13%。合成一个动作后只剩
-- 1 个进程、1 次回包、1 轮重绘。
local DBG_STATUS_FILE = RESULT_FILE .. ".dbg"
silent_status = function(psec)
  if luna.busy then return end -- 正忙时跳过这轮，不干扰
  os.remove(DBG_STATUS_FILE)
  local ok = pcall(function()
    if system.get_file_info(CTL_PATH) then
      process.start({ CTL_PATH, "poll", DBG_STATUS_FILE })
    else
      process.start({
        "powershell", "-NoProfile", "-WindowStyle", "Hidden", "-ExecutionPolicy", "Bypass",
        "-File", PS_PATH, "-Action", "status", "-Result", DBG_STATUS_FILE,
      })
    end
  end)
  if not ok then return end
  core.add_thread(function()
    local t = system.get_time()
    local lim = math.max(5.0, (psec or 1.0) * 3.0)
    while system.get_time() - t < lim do
      -- 2026-10-20 CPU 优化: 先用 get_file_info 判存在, 存在了才打开读。
      -- 原来每 50ms 无条件 io.open 读一次 —— 每个 watcher 协程 × 20 次/秒
      -- = 每秒几十次文件打开; 而 lite-xl 每次协程唤醒都会走 core.step()
      -- 全窗重绘(指令树 415 条 + 日志 + 变量页), 跑脚本时 CPU 飙到 14%。
      -- 现在: 轮询粒度 100ms→250ms(回包察觉无感, ctl 本地起进程 <10ms),
      --       且没回包时完全不碰文件。
      if system.get_file_info(DBG_STATUS_FILE) then
        local f = io.open(DBG_STATUS_FILE, "rb")
        if f then
          local out = (f:read("*a") or ""):gsub("%s+$", "")
          f:close()
          if out ~= "" then
            os.remove(DBG_STATUS_FILE)
            on_poll_result(out)
            return
          end
        end
      end
      coroutine.yield(0.25)
    end
  end)
end

-- 2026-11-01 忙碌圈根治：调试会话原来每秒 process.start 一个 ctl poll，每次
-- 进程创建 Windows 都在鼠标上闪一下"后台启动"圈（实测 1s 一跳，用户无法忍受）。
-- 改 watch 常驻模式：editer 启动时拉起一个 ctl watch 进程循环读状态，载荷有变
-- 才写结果文件；这里只轮询文件（0.25s 粒度），进程创建从每秒 1 次降为 1 次。
-- 探活 = <结果文件>.hb 心跳（ctl 每拍 touch），超过 WATCH_HB_STALE 秒没动静
-- = watch 死了（被杀/崩溃/30 分钟寿命到点）→ 自动重启。
-- 外部启动脚本的接管（原 5s 探测）由 watch 的"有变才写"天然覆盖：状态一变
-- 就落文件，这里 0.25s 内就能读到，比原来 5s 还快。
-- 无 ctl.exe 的老环境降级回原"每拍拉 PowerShell"路径（silent_status 原样保留）。
local WATCH_HB_STALE = 6
local watch_started_at = 0
local function watch_start()
  os.remove(DBG_STATUS_FILE .. ".stop")
  watch_started_at = os.time()
  local ok = false
  pcall(function()
    process.start({ CTL_PATH, "watch", DBG_STATUS_FILE, "1000" })
    ok = true
  end)
  if not ok then core.log("assa_luna: watch 进程启动失败，回退轮询") end
  return ok
end
local function watch_alive()
  -- 起步 3 秒宽限（首拍心跳要等一个间隔），之后看心跳文件新鲜度
  if os.time() - watch_started_at < 3 then return true end
  local fi = system.get_file_info(DBG_STATUS_FILE .. ".hb")
  return fi ~= nil and (os.time() - (fi.modified or 0)) <= WATCH_HB_STALE
end

core.add_thread(function()
  local use_watch = (system.get_file_info(CTL_PATH) ~= nil) and watch_start()
  while true do
    if use_watch then
      if not watch_alive() then use_watch = watch_start() end
      local f = io.open(DBG_STATUS_FILE, "rb")
      if f then
        local out = (f:read("*a") or ""):gsub("%s+$", "")
        f:close()
        if out ~= "" then
          os.remove(DBG_STATUS_FILE)
          on_poll_result(out)
        end
      end
      coroutine.yield(0.25)
    elseif dbg.session then
      silent_status(1.0)
      coroutine.yield(1.0)
    else
      silent_status(5.0)
      coroutine.yield(5.0)
    end
  end
end)

-- 调试行点亮：只在暂停时高亮（断点/手动暂停），运行中不点亮 ------
core.assa_dbg_line = dbg_cur_line  -- 跨插件只读口

-- DocView 绘制覆盖：按状态画高亮底色（暂停=绿 运行=橙）
core.add_thread(function()
  local ok, DocView = pcall(require, "core.docview")
  if not ok or type(DocView) ~= "table" or not DocView.draw then
    core.log("assa_luna: DocView 获取失败，行高亮不可用")
    return
  end
  local raw_dv_draw = DocView.draw
  DocView.draw = function(self, ...)
    raw_dv_draw(self, ...)
    -- 画在原 draw 之后（半透明覆盖，不挡文字）。
    -- 几何完全对齐内置"光标行点亮"(docview.lua:493)——同一把尺子：
    --   y 用 get_line_screen_position()（自带 content offset + padding.y，不自算）
    --   高度用字体高（config.line_height>1 时行距大于字高，用 lh 会偏高）
    --   x 从行号栏之后起（不给行号上色）
    if dbg_cur_line and self.doc then
      local sx, sy = self:get_line_screen_position(dbg_cur_line)
      local th = self:get_font():get_height()
      if sy + th > self.position.y and sy < self.position.y + self.size.y then
        local col = dbg_cur_paused and { 80, 200, 80, 100 } or { 255, 200, 60, 120 }
        renderer.draw_rect(sx + self.scroll.x, sy, self.size.x, th, col)
        -- 单步/断点停住：行尾用橙色显示本行变量和值（VSCode 式）
        -- 数据来源：单步回包自带打包变量（step_result → parse_vars），此刻已新鲜
        -- 总开关 core.assa_inline_vars：关掉就整段跳过（连查找都不做）
        if dbg_cur_paused and core.assa_inline_vars and debug_doc_match(self.doc) then
          local src = (self.doc.lines and self.doc.lines[dbg_cur_line]) or ""
          local info = inline_values(dbg_cur_line, src)
          if info ~= "" then
            local font = self:get_font()
            local x = sx + self.scroll.x + font:get_width(src) + 10
            -- 超出可视右边界就不画（别糊到别的面板上）
            if x + font:get_width(info) < self.position.x + self.size.x then
              -- !! lite-xl 签名是 draw_text(font, text, x, y, color)：文字在坐标前
            renderer.draw_text(font, info, x, sy + 2, { 255, 170, 60, 255 })
            end
          end
        end
      end
    end
  end
end)

-- 轮询：非暂停态（调试关/脚本结束）清高亮；暂停态保留（on_status_result 已设好）
core.add_thread(function()
  while true do
    if not (dbg.enabled and dbg.session == "paused") then
      if dbg_cur_line then
        dbg_cur_line = nil
        dbg_cur_paused = false
        core.assa_dbg_line = nil
        core.redraw = true
      end
    end
    -- 2026-10-20 CPU 优化：0.1→0.5s（唤醒可能触发全窗重绘；
    -- 清高亮是兜底动作，迟一点无感）
    coroutine.yield(0.5)
  end
end)

core.log("assa_luna: 已加载（对接 · 调试步骤3 断点+行点亮）")
