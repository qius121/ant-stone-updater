-- semantic.lua —— Lua 语义高亮(在框架 tokenizer 之上再分类)
--
-- 框架自带的 language_lua.lua 只有 8 种 token, 分不出:
--   · 局部变量 / 全局变量
--   · 表的键 / 表本身
--   · 函数定义 / 函数调用
--   · Lua 标准库 / Luna 自家 API
--   · 括号类型 / 括号嵌套层级
-- 所以这里在 tokenizer 产出之后, 把 token 重新分类成更细的类型,
-- 颜色由 style.syntax[<类型>] 决定(见本文件顶部的配色表)。
--
-- 原理:
--   绘制时按 token.type 去 style.syntax 取色:
--     DocView:draw_line_text  ->  local color = style.syntax[type]
--   所以只要改写 token 的 type, 就能上色 —— 不需要改渲染器。
--
-- ★ tokenizer 的三个坑(这版已处理):
--   1) token 文本**带前导空格**: " x" 是 symbol, 不是 "x"
--      所以所有文本比较都要先 trim
--   2) 括号和点号**不是 operator 类型**:
--      language_lua.lua 的 operator 模式是 [%+%-=/%*%^%%#<>], 不含 ( ) [ ] { } .
--      它们都是 normal 类型 —— 判断要**看文本**, 不能看类型
--   3) **相邻括号会被合并成一个 token**: "()" / "((" / "))"
--      所以判断"含 (" 要用 find, 不能用 ==

-- priority 必须写在 mod-version 前面:
--   core/init.lua 的插件头扫描器一读到 mod-version 就 break
-- priority:20
-- mod-version:3

local core = require "core"
local style = require "core.style"
local common = require "core.common"
local tokenizer = require "core.tokenizer"
local Highlighter = require "core.doc.highlighter"

-- ================================================================
--  配色(VSCode Dark+ 语义色)
-- ================================================================
local COLORS = {
  -- 框架原有的(和 vscode-dark 一致, 这里兜底, 防止切主题后丢失)
  ["normal"]     = "#D4D4D4",
  ["symbol"]    = "#D4D4D4",
  ["comment"]   = "#6A9955",
  ["keyword"]   = "#569CD6",   -- Lua 语言关键字(local/function/if/...)
  ["keyword2"]  = "#C586C0",
  ["number"]    = "#B5CEA8",
  ["literal"]   = "#569CD6",
  ["string"]    = "#CE9178",
  ["operator"]  = "#8590A5",
  ["function"]  = "#DCDCAA",
  -- 语义层新增
  ["localvar"]  = "#9CDCFE",   -- 局部变量   (VSCode: variable)
  ["globalvar"] = "#4FC1FF",   -- 全局变量   (VSCode: constant)
  ["keylocal"]  = "#CFE9FF",   -- 局部表的字段 —— 比 localvar 浅一点
  ["keyglobal"] = "#7FD3FF",   -- 全局表的字段 —— 比 globalvar 浅一点
  ["key"]       = "#CFE9FF",   -- 兜底字段色
  ["funcdef"]   = "#DCDCAA",   -- 函数定义   (VSCode: function)
  ["funccall"]  = "#4EC9B0",   -- 函数调用   (自己写的函数被调用)
  -- Lua 库: 模块名/库函数用原色, 它们的成员用**浅一档**的色
  ["libfunc"]   = "#D7BA7D",   -- 库函数 + 库模块名(pairs/toString/table/math)
  ["libmember"] = "#EBDCB4",   -- 库模块的成员(table.insert/math.random)
  -- Luna: 同理
  ["lunaapi"]   = "#C586C0",   -- Luna API + 命名空间名(clear/con/path/unit)
  ["lunamember"]= "#DEADDA",   -- Luna 命名空间的成员(path.find/char.hp)
}

-- 括号: **不同类型不同色系**, 同类型再按嵌套层数加深/减淡
--   p = 圆括号 ()   -> 黄系
--   b = 方括号 []   -> 蓝系
--   c = 花括号 {}   -> 绿系
local BRACKET_COLORS = {
  p = { "#D9B65C", "#C4A44E", "#A98C3E", "#8E7433" },
  b = { "#7FB2D9", "#5A9CC4", "#4A87AB", "#3D7291" },
  c = { "#6FBFA0", "#5FA08F", "#529A7C", "#46866C" },
}
for _kind, _list in pairs(BRACKET_COLORS) do
  for _i = 1, #_list do
    COLORS["bracket_" .. _kind .. _i] = _list[_i]
  end
end

local function apply_colors()
  for name, hex in pairs(COLORS) do
    style.syntax[name] = { common.color(hex) }
  end
end
apply_colors()

-- 切主题时 core.reload_module 会重设 style.syntax, 这里再补回来
local orig_reload = core.reload_module
core.reload_module = function(...)
  local r = orig_reload(...)
  apply_colors()
  return r
end

-- ================================================================
--  Lua 标准库名字(Lua 自带的)
--  语言关键字已经是 keyword(蓝), 标准库用 libfunc/libmod(棕灰/暗土黄), 区分开
--  ★ 模块名(table/math/string)和它的成员(insert/random/format)分开上色,
--    这样 table.insert 前后颜色不一样
-- ================================================================
local LIB_MOD = {          -- 模块名 -> libmod(暗土黄)
  coroutine = true, debug = true, io = true, math = true, os = true,
  package = true, string = true, table = true, utf8 = true,
  bit32 = true, bit = true, jit = true, ffi = true, cjson = true,
}

local LIB_FUNC = {         -- 库函数 -> libfunc(亮棕灰)
  assert = true, collectgarbage = true, dofile = true, error = true,
  getmetatable = true, ipairs = true, load = true, loadfile = true,
  loadstring = true, next = true, pairs = true, pcall = true,
  rawequal = true, rawget = true, rawlen = true, rawset = true,
  require = true, select = true, setmetatable = true, tonumber = true,
  tostring = true, type = true, unpack = true, xpcall = true, warn = true,
  newproxy = true, module = true, gcinfo = true,
}

-- ================================================================
--  Luna 自家 API(从 docs/*.md 的概览表提取)
--  用 lunaapi(粉紫) 标出来, 跟 Lua 标准库 / 语言关键字都不同色
-- ================================================================
local LUNA_GLOBAL = {
  GAME = true,
  TIME = true,
  WORLD = true,
  bag = true,
  battle = true,
  btn = true,
  char = true,
  chat = true,
  clear = true,
  close = true,
  cls = true,
  con = true,
  cout = true,
  dialog = true,
  dlg = true,
  doasc = true,
  game = true,
  gbk2utf8 = true,
  hasdlg = true,
  isbattle = true,
  isdialog = true,
  isdlg = true,
  isnormal = true,
  item = true,
  loadset = true,
  log = true,
  magic = true,
  map = true,
  module_base = true,
  move = true,
  npc = true,
  path = true,
  peek = true,
  pet = true,
  poke = true,
  print = true,
  readbyte = true,
  readint = true,
  readstr = true,
  recv_packet = true,
  redirect = true,
  redirect_pet = true,
  redirected = true,
  runasc = true,
  saveset = true,
  say = true,
  send = true,
  set = true,
  skill = true,
  sleep = true,
  team = true,
  timer = true,
  unit = true,
  utf82gbk = true,
  writeint = true,
  writestr = true,
}

-- Luna 的"命名空间"(对象); 访问 路径.xxx / 对象:xxx 也算 Luna API
-- 这一组用 lunamod(暗粉紫), 它们的成员用 lunaapi(亮粉紫) -> 前后不同色
local LUNA_NS = {
  bag = true,
  battle = true,
  char = true,
  chat = true,
  dialog = true,
  game = true,
  item = true,
  log = true,
  magic = true,
  map = true,
  npc = true,
  path = true,
  pet = true,
  skill = true,
  team = true,
  unit = true,
}

-- ================================================================
--  括号表(按文本判断, 不看类型)
-- ================================================================
local OPEN_BRACKET  = { ["("] = "p", ["["] = "b", ["{"] = "c" }
local CLOSE_BRACKET = { [")"] = "p", ["]"] = "b", ["}"] = "c" }

local function trim(s)
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- ================================================================
--  逐 token 迭代(带位置)
-- ================================================================
local function iter_tokens(tokens)
  local i, pos = 1, 1
  return function()
    if i > #tokens then return nil end
    local ty, tx = tokens[i], tokens[i + 1]
    local start, fin = pos, pos + #tx - 1
    pos = fin + 1
    i = i + 2
    return ty, tx, start, fin
  end
end

-- ================================================================
--  第一遍: 收集 局部变量名
--    · local a, b, c        -> a b c 都是局部
--    · local function f     -> f 是局部
--    · for a, b in ...      -> a b 是局部(循环变量)
--    · function f(a, b)     -> a b 是局部(参数)
-- ================================================================
local function collect_symbols(tokens, res)
  local i, n = 1, #tokens
  -- normal | local_list | for_list | def_name | def_params
  local state = "normal"
  local locals_next = false

  while i <= n do
    local ty, tx = tokens[i], tokens[i + 1]
    local t = trim(tx)

    if state == "normal" then
      if ty == "keyword" then
        if t == "local" then
          state = "local_list"
        elseif t == "function" then
          state = "def_name"
          locals_next = false
        elseif t == "for" then
          state = "for_list"
        end
      end
    elseif state == "local_list" then
      -- local a, b, c = ...   里的 a b c 都是局部
      if ty == "keyword" then
        if t == "function" then
          state = "def_name"
          locals_next = true
        else
          state = "normal"
        end
      elseif ty == "operator" and t == "=" then
        state = "normal"
      elseif ty == "symbol" or ty == "function" then
        res.locals[t] = true
      end
    elseif state == "for_list" then
      -- for a, b in ...  /  for a = ...   循环变量是局部
      if ty == "keyword" then
        state = "normal"
      elseif ty == "operator" and (t == "=" or t == "in") then
        state = "normal"
      elseif ty == "symbol" or ty == "function" then
        res.locals[t] = true
      end
    elseif state == "def_name" then
      if tx:find("(", 1, true) then
        state = tx:find(")", 1, true) and "normal" or "def_params"
        locals_next = false
      elseif ty == "symbol" or ty == "function" then
        if locals_next then
          res.locals[t] = true
          locals_next = false
        end
      end
    elseif state == "def_params" then
      if tx:find(")", 1, true) then
        state = "normal"
      elseif ty == "symbol" or ty == "function" then
        res.locals[t] = true
      end
    end

    i = i + 2
  end
end

-- 判断一个"直接出现的名字"是什么身份
--   返回 "lunaapi" / "libfunc" / nil
local function direct_kind(name)
  if LUNA_GLOBAL[name] or LUNA_NS[name] then
    return "lunaapi"                  -- Luna API + 命名空间名(原色)
  end
  if LIB_MOD[name] or LIB_FUNC[name] then
    return "libfunc"                  -- Lua 库模块名 + 库函数(原色)
  end
  return nil
end

-- 判断"成员访问"的归属 —— 看前缀那个名字是谁
--   path.find -> lunaapi, table.insert -> libfunc, M.field -> nil(普通表的字段)
local function member_kind(base)
  if not base then return nil end
  if LUNA_NS[base] or LUNA_GLOBAL[base] then
    return "lunaapi"
  end
  if LIB_MOD[base] or LIB_FUNC[base] then
    return "libfunc"
  end
  return nil
end

-- ================================================================
--  第二遍: 逐行重新分类
-- ================================================================
local function classify_line(tokens, depth, res)
  local n = #tokens
  local types = {}
  local i = 1
  local prev_text = nil
  local prev_name = nil     -- 上一个"名字"token(用于 a.b / a:b 判定)
  local prev_type = nil    -- 上一个"名字"token 的类型(用来定字段该用哪档浅色)
  local pending = nil       -- { idxs = {} } 函数定义候选
  local after_local = false -- 上一个关键字是 local
  local def_local = false

  while i <= n do
    local ty, tx = tokens[i], tokens[i + 1]
    local t = trim(tx)
    types[i] = ty

    if t == "" then
      -- 纯空白
      prev_name = nil
      prev_type = nil
    elseif ty == "keyword" then
      if t == "local" then
        after_local = true
      elseif t == "function" then
        pending = { idxs = {} }
        def_local = after_local
        after_local = false
      end
      prev_name = nil
      prev_type = nil
    elseif pending then
      -- 函数定义中: 直到遇到含 "(" 的 token 才结算
      if tx:find("(", 1, true) then
        local idxs = pending.idxs
        for k = 1, #idxs - 1 do
          -- 前面的候选是"表名"
          local nm = trim(tokens[idxs[k] + 1])
          types[idxs[k]] = direct_kind(nm) or "globalvar"
        end
        if #idxs >= 1 then
          types[idxs[#idxs]] = "funcdef"    -- 最后一个候选是函数名
          if def_local then
            res.locals[trim(tokens[idxs[#idxs] + 1])] = true
          end
        end
        pending = nil
        prev_name = nil
        prev_type = nil
      elseif ty == "symbol" or ty == "function" then
        pending.idxs[#pending.idxs + 1] = i
        prev_name = t
      else
        -- 其它字符(比如 ".")不打断定义
      end
    elseif ty == "symbol" or ty == "function" then
      if prev_text == "." or prev_text == ":" then
        -- 成员访问: a.b / a:b
        local kind = member_kind(prev_name)
        if kind == "lunaapi" then
          types[i] = "lunamember"         -- path.find —— 比命名空间浅一点
        elseif kind == "libfunc" then
          types[i] = "libmember"          -- table.insert —— 比模块名浅一点
        elseif ty == "function" then
          types[i] = "funccall"           -- M.foo(...) 是调用
        elseif prev_type == "localvar" then
          types[i] = "keylocal"           -- 局部表的字段 —— 比表名浅一点
        elseif prev_type == "globalvar" then
          types[i] = "keyglobal"          -- 全局表的字段 —— 比表名浅一点
        else
          types[i] = "key"
        end
      elseif ty == "function" then
        -- 标识符后面直接跟 "(" -> 调用
        types[i] = direct_kind(t) or "funccall"
      elseif res.locals[t] then
        types[i] = "localvar"
      else
        types[i] = direct_kind(t) or "globalvar"
      end
      prev_name = t
      prev_type = types[i]
    else
      -- 其它 token(比如 "." ":"): prev_name/prev_type 要**保留**, 才能认出 a.b
    end

    prev_text = t
    i = i + 2
  end

  -- ---- 输出: 括号从 token 里拆出来, 按类型 + 嵌套层数上色 ----
  local out = {}
  local push = function(ty, tx)
    out[#out + 1] = ty
    out[#out + 1] = tx
  end

  i = 1
  while i <= n do
    local ty, tx = tokens[i], tokens[i + 1]
    local nt = types[i] or ty
    if tx:find("[%(%)%[%]{}]") then
      local seg = 1
      for k = 1, #tx do
        local c = tx:sub(k, k)
        local kind = OPEN_BRACKET[c] or CLOSE_BRACKET[c]
        if kind then
          if k > seg then push(nt, tx:sub(seg, k - 1)) end
          local bt
          if OPEN_BRACKET[c] then
            depth[kind] = depth[kind] + 1
            bt = "bracket_" .. kind .. ((depth[kind] - 1) % 4 + 1)
          else
            bt = "bracket_" .. kind .. ((depth[kind] - 1) % 4 + 1)
            depth[kind] = math.max(0, depth[kind] - 1)
          end
          push(bt, c)
          seg = k + 1
        end
      end
      if seg <= #tx then push(nt, tx:sub(seg)) end
    else
      push(nt, tx)
    end
    i = i + 2
  end

  return out
end

-- 全文分析: 一次算完, 缓存每行的 token 覆盖表
local function analyze_doc(doc)
  local res = { locals = {}, lines = {} }
  local n = #doc.lines
  local depth = { p = 0, b = 0, c = 0 }
  local state

  -- 第一遍: tokenize + 收集符号 + 记每行起始深度
  local toks_per_line = {}
  local depths = {}
  for i = 1, n do
    depths[i] = { p = depth.p, b = depth.b, c = depth.c }
    local toks, newstate = tokenizer.tokenize(doc.syntax, doc.lines[i], state)
    state = newstate
    toks_per_line[i] = toks
    if toks then collect_symbols(toks, res) end
  end

  -- 第二遍: 逐行分类
  for i = 1, n do
    local toks = toks_per_line[i]
    if toks then
      res.lines[i] = classify_line(toks, depths[i], res)
    end
  end

  res.change_id = doc:get_change_id()
  return res
end

-- ================================================================
--  接进框架: 包装 Highlighter:tokenize_line
-- ================================================================
local analyses = setmetatable({}, { __mode = "k" })
local orig_tokenize_line = Highlighter.tokenize_line

function Highlighter:tokenize_line(idx, state, resume)
  local res = orig_tokenize_line(self, idx, state, resume)
  local doc = self.doc
  if not doc or not doc.syntax then return res end

  local an = analyses[doc]
  if not an or an.change_id ~= doc:get_change_id() then
    an = analyze_doc(doc)
    analyses[doc] = an
  end

  local override = an.lines[idx]
  if override and res and res.tokens then
    res.tokens = override
  end
  return res
end
