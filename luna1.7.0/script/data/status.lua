-- status.lua  —— 战斗单位状态位图工具
-- 用法:
--   local status = require("data.status")
--   status.name(1028)          --> "玩家+反转"
--   status.names(1028)         --> {"玩家", "反转"}
--   status.bit("中毒")         --> 8
--   status.is(1028, "玩家")    --> true

local M = {}

local defs = {
    {1, "新"}, {2, "死亡"}, {4, "玩家"}, {8, "中毒"}, {16, "麻痹"},
    {32, "昏睡"}, {64, "石化"}, {128, "酒醉"}, {256, "混乱"}, {512, "隐藏"},
    {1024, "反转"}, {2048, "虚弱"}, {4096, "剧毒"}, {8192, "魔障"},
    {16384, "沉默"}, {32768, "毒煞蔓延"}, {65536, "晕眩"}, {131072, "树根缠绕"},
    {262144, "天罗地网"}, {524288, "冰爆术"}, {1048576, "遗忘"}, {2097152, "冰箭"},
    {4194304, "嗜血蛊"}, {8388608, "一针见血"}, {16777216, "挑拨"},
    {33554432, "火附体"}, {67108864, "冰附体"}, {134217728, "雷附体"},
    {268435456, "水附体"}, {536870912, "恐惧"}, {1073741824, "雷尔变身"},
}

-- 位值/名称双向表；bits 保留从低位到高位的输出顺序
M.bits = {}
M.byBit = {}
M.byName = {}
for i = 1, #defs do
    local bit, name = defs[i][1], defs[i][2]
    M.bits[i] = bit
    M.byBit[bit] = name
    M.byName[name] = bit
end

--- 拆出全部状态名(新表)；未知状态位忽略，无状态时返回空表
function M.names(status)
    if type(status) ~= "number" then return nil end
    local t = {}
    for i = 1, #M.bits do
        local bit = M.bits[i]
        if status & bit ~= 0 then
            t[#t + 1] = M.byBit[bit]
        end
    end
    return t
end

--- 状态值转文本，例如 1028 -> "玩家+反转"；无状态返回 "无状态"
function M.name(status)
    local t = M.names(status)
    if not t then return nil end
    if #t == 0 then return "无状态" end
    return table.concat(t, "+")
end

--- 按中文状态名取位值；未知名称返回 nil
function M.bit(name)
    return M.byName[name]
end

--- 判断状态值中是否包含指定状态
function M.is(status, name)
    local bit = M.byName[name]
    if type(status) ~= "number" or not bit then return false end
    return status & bit ~= 0
end

return M
