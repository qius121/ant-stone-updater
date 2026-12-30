-- battlepos.lua  —— 战场位置(0..19)与协议14目标索引工具
-- 用法:
--   local bp = require("data.battlepos")
--   bp.name(15)          --> "敌方前排中"
--   bp.hex(15)           --> "F"
--   bp.pos("F")          --> 15
--   bp.pos("10")         --> 16 (协议字面值，不是十进制10)
--   bp.is(15, "敌方")    --> true
--   bp.is(15, "前排")    --> true

local M = {
    byPos = {},
    byName = {},
    byHex = {},
}

local rows = {
    { first = 0,  label = "我方后排", side = "ally",  row = "back",  kind = "char" },
    { first = 5,  label = "我方前排", side = "ally",  row = "front", kind = "pet"  },
    { first = 10, label = "敌方后排", side = "enemy", row = "back",  kind = "char" },
    { first = 15, label = "敌方前排", side = "enemy", row = "front", kind = "pet"  },
}
local columns = { "中", "左1", "右1", "左2", "右2" }

local function add(pos, name, side, row, kind, column)
    local p = {
        pos = pos,
        name = name,
        hex = string.format("%X", pos),
        side = side,
        row = row,
        kind = kind,
        column = column,
    }
    M.byPos[pos] = p
    M.byName[name] = pos
    M.byHex[p.hex] = pos
end

for i = 1, #rows do
    local r = rows[i]
    for column = 0, 4 do
        add(r.first + column, r.label .. columns[column + 1],
            r.side, r.row, r.kind, column)
    end
end

add(20, "我方全体", "ally")
add(21, "敌方全体", "enemy")
add(22, "全场")

--- 十进制位置取完整名称；非法位置返回 nil
function M.name(pos)
    local p = M.byPos[pos]
    return p and p.name or nil
end

--- 十进制位置取协议14十六进制字面值，例如 15 -> "F"、16 -> "10"
function M.hex(pos)
    local p = M.byPos[pos]
    return p and p.hex or nil
end

--- 协议字面值或完整位置名称反查十进制位置；数字原样校验
function M.pos(value)
    if type(value) == "number" then
        return M.byPos[value] and value or nil
    end
    if type(value) ~= "string" then return nil end
    return M.byHex[value:upper()] or M.byName[value]
end

--- 判断位置类别：支持完整名称、我方/敌方、前排/后排、人物/宠物
function M.is(pos, name)
    local p = M.byPos[pos]
    if not p then return false end
    if p.name == name then return true end
    if name == "我方" then return p.side == "ally" end
    if name == "敌方" then return p.side == "enemy" end
    if name == "前排" then return p.row == "front" end
    if name == "后排" then return p.row == "back" end
    if name == "人物" then return p.kind == "char" end
    if name == "宠物" then return p.kind == "pet" end
    return false
end

return M
