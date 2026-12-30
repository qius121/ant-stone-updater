-- skill 表全字段自检: 每行 5 个 name=value
-- 登录期 S 段建表, 每 9 个字段一条
-- 用法: 进图后运行一次
local keys = {
  'skillid', 'target', 'kind', 'icon', 'costmp',
  'level', 'name', 'memo',
}

local n = #skill
for i = 1, n do
  local s = skill[i]
  if type(s) == 'table' then
    con('---- skill[' .. i .. '] ----')
    local buf = {}
    for j = 1, #keys do
      buf[#buf + 1] = keys[j] .. '=' .. tostring(s[keys[j]])
      if #buf == 5 or j == #keys then
        con(table.concat(buf, '   '))
        buf = {}
      end
    end
  end
end

con(string.format('-- skill: %d 条, 每条 %d 字段, skill.n=%s',
  n, #keys, tostring(skill.n)))
