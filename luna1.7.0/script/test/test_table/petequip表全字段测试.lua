-- petequip 表全字段自检: 每行 5 个 name=value
-- 结构 petequip[宠0..4][格0..6]; 格序 0头 1牙 2爪 3胸 4背 5翅 6脚
-- 只打印 valid=true 的格子
-- 用法: 进图后运行一次
local keys = {
  'valid', 'index', 'name', 'memo', 'damage',
  'stack', 'color', 'modelid', 'level', 'type',
}

local shown, empty = 0, 0
for p = 0, 4 do
  local pe = petequip[p]
  if type(pe) == 'table' then
    for s = 0, 6 do
      local e = pe[s]
      if type(e) == 'table' and e.valid then
        con('---- petequip[' .. p .. '][' .. s .. '] ----')
        local buf = {}
        for j = 1, #keys do
          buf[#buf + 1] = keys[j] .. '=' .. tostring(e[keys[j]])
          if #buf == 5 or j == #keys then
            con(table.concat(buf, '   '))
            buf = {}
          end
        end
        shown = shown + 1
      else
        empty = empty + 1
      end
    end
  end
end

con(string.format('-- petequip: 有装 %d 格, 空 %d 格, 每格 %d 字段', shown, empty, #keys))
