-- test17.lua
-- package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
cls()
local data = {
    { name = "物品A", price = 100, stock = 5 },
    { name = "物品B", price = 200, stock = 3 },
    { name = "物品C", price = 50, stock = 8 },
    { name = "物品D", price = 78, stock = 10 },
    { name = "物品E", price = 102, stock = 18 },
    { name = "物品F", price = 36, stock = 28 },
    { name = "物品G", price = 96, stock = 58 },
    { name = "物品H", price = 201, stock = 45 },
    { name = "物品I", price = 323, stock = 36 },
}

local lines = {}
for i, item in ipairs(data) do
    table.insert(lines, string.format("%s | 价格:%d | 库存:%d", item.name, item.price, item.stock))
end
local text = "物品清单:\n" .. table.concat(lines, "\n")
win.msgbox(text, "数据表格", 0)
