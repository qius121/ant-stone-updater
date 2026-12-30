-- package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
package.loaded["mod.char"] = nil
local char = require("mod.char")
package.loaded["str"] = nil
local char = require("str")
clear()
con('--==遍历so的随身仓==--')
con('so随身物品仓:' + bag.item.n + '/' + #bag.item)
for k = 0, 59 do
    local b = bag.item[k]
    if b and b.valid then con(k, b.name, b.memo) end
end
con('so随身宠物仓:' + bag.pet.n + '/' + #bag.pet)
for k = 0, 49 do
    local p = bag.pet[k]
    if p and p.valid then
        local n = 0
        for s = 0, 6 do if p.skills and p.skills[s] and p.skills[s].valid then n = n + 1 end end
        con(k, p.name, 'Lv'..p.level, 'HP'..p.hp..'/'..p.maxhp, '技能'..n)
    end
end