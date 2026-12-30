-- team 表全字段自检: 每行 5 个 name=value
-- 5 槽(0..4), 没组队时 team.n == 0; 只打印有效槽
-- 用法: 进图/组队后运行一次
local keys = {
  'index', 'id', 'name', 'level', 'maxhp',
  'hp', 'mp',
}

local shown = 0
for i = 0, 4 do
  local m = team[i]
  if type(m) == 'table' then
    con('---- team[' .. i .. '] ----')
    local buf = {}
    for j = 1, #keys do
      buf[#buf + 1] = keys[j] .. '=' .. tostring(m[keys[j]])
      if #buf == 5 or j == #keys then
        con(table.concat(buf, '   '))
        buf = {}
      end
    end
    shown = shown + 1
  end
end

con(string.format('-- team: 有效 %d 槽, 每槽 %d 字段, team.n=%s',
  shown, #keys, tostring(team.n)))
