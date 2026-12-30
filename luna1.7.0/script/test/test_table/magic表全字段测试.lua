-- magic 表全字段自检: 每行 5 个 name=value
-- 登录期 J 段建表, 最多 9 条(0..8)
-- 用法: 进图后运行一次
local keys = {
  'index', 'name', 'memo', 'mp', 'field',
  'target', 'deadtargetflag',
}

local n = #magic
local shown = 0
for i = 0, 8 do
  local m = magic[i]
  if type(m) == 'table' then
    con('---- magic[' .. i .. '] ----')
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

con(string.format('-- magic: %d 条(已列 %d), 每条 %d 字段, magic.n=%s',
  n, shown, #keys, tostring(magic.n)))
