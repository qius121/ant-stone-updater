package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
cls()
con(unit.n)
for k, v in pairs(unit) do
    con(v.name)
end
local npc = unit:find('少')
if npc then
    con('unit.name = ' .. npc.name, 'unit.dir = ' .. npc.dir)
end

