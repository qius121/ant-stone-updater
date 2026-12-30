-- log 表自检: 级别 + 四个方法是否都在
-- 方法名是 error/warn/info/debug; level 越小越安静(1=只报错, 4=四档全打)
-- 用法: 任意时刻运行
local keys = {'level', 'info', 'warn', 'error', 'debug'}

local buf = {}
for i = 1, #keys do
  local v = log[keys[i]]
  buf[#buf + 1] = keys[i] .. '=' .. (type(v) == 'function' and 'function' or tostring(v))
end
con(table.concat(buf, '   '))
con(string.format('-- log: %d 项 (level 是级别过滤, 其余应为 function)', #keys))
