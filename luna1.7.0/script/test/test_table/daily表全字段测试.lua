-- daily 表全字段自检: 每行 5 个 name=value
-- 120 号包整表重建; 没调用过 getdaily() 时 #daily == 0
-- 用法: 先 getdaily() 再运行本脚本
local keys = {'id', 'name', 'state', 'stateText'}

local n = #daily
for i = 1, n do
  local d = daily[i]
  if type(d) == 'table' then
    local buf = {}
    for j = 1, #keys do
      buf[#buf + 1] = keys[j] .. '=' .. tostring(d[keys[j]])
      if #buf == 5 or j == #keys then
        con(table.concat(buf, '   '))
        buf = {}
      end
    end
  end
end

con(string.format('-- daily: %d 条, 每条 %d 字段, daily.n=%s', n, #keys, tostring(daily.n)))
