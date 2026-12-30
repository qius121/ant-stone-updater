-- auto_pair.lua —— 括号 / 引号自动配对 + 成对删除
--
-- 配对:
--   ( → )      { → }      [ → ]      " → "      ' → '
--
-- 行为:
--   1) 敲左半  → 自动补右半, 光标停在中间(可以接着输)
--   2) 光标右边已经是闭合符 → 直接跳过(不重复插)
--   3) 引号前一个字符是单词字母/数字 → 不配对(避免 don't 被拆成 don''t)
--   4) 有选区时 → 用一对符号把选区包起来
--   5) 成对删除: 光标夹在一对符号中间时, 一次删掉两个
--      f(|) 退格 → f()        (VSCode 的 autoClosingDelete 同款)
--      f(a|) 退格 → f(a)      (右边不是闭符号, 只删 a)
--
-- 原理: 框架所有打字都走 DocView:on_text_input -> doc:text_input,
--        这里包一层, 在真正插入之前/之后做手脚。
--        删除则是覆盖框架的 doc:backspace / doc:delete 命令
--        (插件在默认命令之后加载, command.add 同名会替换)。
--
-- 开关: Settings 界面 → 插件 → Auto Pair → 成对删除
--        (config.plugins.auto_pair.delete_pair, 默认开)
--
-- 改框架方法是本项目的既有风格(见 assa_layout.lua / code_fold.lua)
--
-- priority 必须写在 mod-version 前面:
--   core/init.lua 的插件头扫描器一读到 mod-version 就 break,
--   后面的 priority 读不到(会退化成默认 100)
-- ★ mod-version 是**框架 API 版本**,不是插件自己的版本!
--   框架 start.lua 里 MOD_VERSION = "3", 必须写 3, 写别的会被拒载
--   (弹"Some plugins are not loaded due to version mismatch")
-- priority:10
-- mod-version:3

local core = require "core"
local config = require "core.config"
local DocView = require "core.docview"

-- ★ 开字符 -> 闭字符(配对插入用)
--   要加新的一对, 加一行就行
local PAIRS = {
  ["("] = ")",
  ["{"] = "}",
  ["["] = "]",
  ['"'] = '"',
  ["'"] = "'",
}

-- ★ 闭合符(敲它的时候如果光标右边就是它, 直接跳过)
--   注意: " 和 ' 既是开字符也是闭合字符
local CLOSERS = {
  [")"] = true,
  ["}"] = true,
  ["]"] = true,
  ['"'] = true,
  ["'"] = true,
}

-- 单词字符(引号规则用)
local function is_word_char(c)
  return c ~= nil and c:match("[%w_]") ~= nil
end

-- 记下框架原方法
local orig_on_text_input = DocView.on_text_input

function DocView:on_text_input(text)
  -- 只处理"敲了一个字符"; 粘贴 / IME 组合 / 其它多字符输入走原逻辑
  if type(text) ~= "string" or #text ~= 1 then
    return orig_on_text_input(self, text)
  end

  local doc = self.doc

  -- 多光标: 暂不处理, 走框架原逻辑(免得只处理了第一个光标)
  if #doc.selections > 4 then
    return orig_on_text_input(self, text)
  end

  -- 光标位置(1-based; 光标在 col 表示"在 col-1 和 col 之间")
  local line, col = doc:get_selection(true)
  local line1, col1, line2, col2 = doc:get_selection(true)
  local before = col > 1 and doc:get_char(line, col - 1) or nil
  local after = doc:get_char(line, col) or nil

  -- ---- 情况 2: 敲的是闭合符, 且光标右边就是它 -> 跳过 ----
  --   (例: 已经打了 "()", 光标在中间, 再敲 ")" 就直接走过去)
  if CLOSERS[text] and after == text then
    doc:set_selection(line, col + 1)
    return
  end

  local close = PAIRS[text]
  if not close then
    -- 不是能配对的字符(比如单独的 ")" 或 "}"), 走原逻辑
    return orig_on_text_input(self, text)
  end

  -- ---- 情况 3: 引号前面是单词字符 -> 不配对 ----
  --   (避免 don't 变成 don''t / 变量名中间的引号)
  if (text == '"' or text == "'") and is_word_char(before) then
    return orig_on_text_input(self, text)
  end

  -- ---- 情况 4: 有选区 -> 把选区包起来 ----
  if line1 ~= line2 or col1 ~= col2 then
    doc:insert(line2, col2, close)          -- 先补右半(在选区之后)
    doc:insert(line1, col1, text)           -- 再补左半(在选区之前)
    doc:set_selection(line1, col1 + 1, line2, col2 + 1)  -- 选区跟着往后挪一格
    return
  end

  -- ---- 情况 1: 配对插入 ----
  --   一次 insert 搞定, 撤销也是一步(框架原生会分两步)
  doc:insert(line, col, text .. close)
  doc:set_selection(line, col + 1)           -- 光标停在中间, 可以接着输
  return
end


-- ================================================================
--  成对删除: 光标夹在一对符号中间时, 一次删掉两个
-- ================================================================
-- 例:
--   f(|)     按退格 -> f()      (两个一起删)
--   f(|)     按删除 -> f()
--   f(a|)    按退格 -> f(a)     (左边不是开符号, 只删右括号)
--   f(|a)    按退格 -> f(a)     (右边不是闭符号, 只删左边那个)
--   f(|)     按退格 -> f()      (空括号对, 一起删)
--
-- 规则跟 VSCode 的 autoClosingDelete 一致:
--   光标前一个字符是"开符号" 且 光标处的字符是它对应的"闭符号" -> 删两个
--
-- 实现: 覆盖框架的 doc:backspace / doc:delete 命令
--   插件在默认命令之后加载(core/init.lua 注释: "Load default commands
--   first so plugins can override them"), command.add 同名会替换。
local command = require "core.command"
local translate = require "core.doc.translate"

-- ---- 成对删除的开关(Settings 界面 -> 插件 -> Auto Pair) ----
config.plugins.auto_pair = config.plugins.auto_pair or {}
config.plugins.auto_pair.config_spec = {
  name = "Auto Pair",
  {
    label = "成对删除",
    description = "光标夹在一对括号/引号中间时, 一次删掉两个(VSCode 风格). 关掉则只删一个.",
    path = "delete_pair",
    type = "boolean",
    default = true,
  },
}

local function delete_pair_enabled()
  local t = config.plugins.auto_pair
  local v = t and t.delete_pair
  if v == nil then return true end   -- 没设过 = 默认开
  return v ~= false
end

-- 框架原实现(非成对场景照旧走它)
local orig_backspace = command.map["doc:backspace"] and command.map["doc:backspace"].perform
local orig_delete   = command.map["doc:delete"]   and command.map["doc:delete"].perform

-- 光标是否正好夹在一对符号中间 -> 返回 开符号, 闭符号 ; 不是则 nil
local function pair_at_cursor(doc, line, col)
  if not line or not col or col < 2 then return nil end
  local before = doc:get_char(line, col - 1)   -- 光标前一个字符
  local after  = doc:get_char(line, col)       -- 光标处字符
  -- get_char 在行尾/越界时返回空串(不是 nil), 所以要按长度判断
  if not before or #before ~= 1 then return nil end
  if not after or #after ~= 1 then return nil end
  local closer = PAIRS[before]
  if not closer or closer ~= after then return nil end
  return before, after
end

-- 逐光标处理: 成对的成对删, 其余走框架逻辑
-- 返回 true = 至少处理了一组成对(调用方就不用再走框架原逻辑了)
local function delete_pairs(dv, is_backspace)
  if not delete_pair_enabled() then return false end
  local doc = dv.doc

  -- 先扫一遍, 看有没有成对的(没有就完全交给框架)
  local any = false
  for _, line1, col1, line2, col2 in doc:get_selections(true, true) do
    if line1 == line2 and col1 == col2 and pair_at_cursor(doc, line1, col1) then
      any = true
      break
    end
  end
  if not any then return false end

  local _, indent_size = doc:get_indent_info()
  -- get_selections(true, true) 是**倒序**的(最后一个光标先处理)——
  -- 这样删后面的不会影响前面的位置
  for sidx, line1, col1, line2, col2 in doc:get_selections(true, true) do
    if line1 == line2 and col1 == col2 and pair_at_cursor(doc, line1, col1) then
      -- 成对删: 一次删两个(开符号 + 闭符号)
      doc:remove(line1, col1 - 1, line1, col1 + 1)
      doc:set_selections(sidx, line1, col1 - 1)
    elseif is_backspace then
      -- 跟框架 doc:backspace 一样: 纯缩进行上, 一次退一整级缩进
      local text = doc:get_text(line1, 1, line1, col1)
      if #text >= indent_size and text:find("^ *$") then
        doc:delete_to_cursor(sidx, 0, -indent_size)
      else
        doc:delete_to_cursor(sidx, translate.previous_char)
      end
    else
      doc:delete_to_cursor(sidx, translate.next_char)
    end
  end
  return true
end

command.add("core.docview", {
  ["doc:backspace"] = function(dv)
    if delete_pairs(dv, true) then return end
    if orig_backspace then orig_backspace(dv) end
  end,
  ["doc:delete"] = function(dv)
    if delete_pairs(dv, false) then return end
    if orig_delete then orig_delete(dv) end
  end,
})
