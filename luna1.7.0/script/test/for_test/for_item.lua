cls()
clear()
local win = require("win")
local t = timer()
con('堆叠数: ', item[12].stack)
for i = 0, 23 do
    local t = item[i]
    if t and t.valid then
        con(string.format("[%d] %s | %s | 堆叠数:%d",
              i, t.where == 1 and "装备" or "背包",
              t.name, t.stack))
    end
end
-- find: 按名称查
local x = item:find("兜")
if x then con("找到物品:", x.name) end

-- find: 按名称+说明查
local y = item:find("棍", "+4")
if y then con("找到物品:", y.name, y.memo) end

-- find: 只按说明查
local z = item:find(nil, "+37")
if z then con("找到物品:", z.name, z.index) end

-- n 和 # 等价
con("物品数:", item.n, #item)
con('用时: ', t.ms, '毫秒')