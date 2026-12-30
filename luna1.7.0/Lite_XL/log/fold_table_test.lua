-- 表折叠测试
local t = {
  name = "assa",
  list = {
    1,
    2,
    3,
  },
  func = function()
    return 1
  end,
  nested = {
    a = {
      b = {
        c = 1,
      },
    },
  },
}

local s = "字符串里的 { 大括号 不算数 -- 也不算注释"
local u = { '单引号 { 串', 2 }

-- 注释里的 { 也不算
-- 但注释里的 { 呢？看剥离效果

print(t.name, s, u[1])
