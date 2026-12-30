---@show_name char_dump
---@description dump every char key into log/char_dump.txt for verification

local keys = {
    -- packet-backed
    "hp", "maxhp", "mp", "maxmp",
    "vit", "str", "tgh", "dex",
    "exp", "maxexp", "lv", "atk", "def", "agi",
    "chasma", "luck", "earth", "water", "fire", "wind",
    "gold", "titleno", "dp", "reborn",
    -- "learnride", "basegrano", "skywalker", "zokusei",
    "name", "fname",
    -- ==== 20261005 新增 24 个 ====
    -- S 包新前缀 + P 包 t29/t33
    -- "lowsride", "birth",
    -- "family", "fmleader", "channel", "quickchannel", "fmsprite", "big4fm",
    -- C 包(41) 自己那一格
    "modelid", "namecolor",
    -- "skillclass", "skilllv", "skillexp", "herofloor",
    "ridename", "ridelv",
    -- 其它新 fid
    -- "point", "etc", "ftype", "newfame", "tradestate",
    -- 派生
    -- "maxload",
    -- 内存直读
    "status", "mailpet",
    -- memory-backed (double sourced)
    "x", "y", "dir", "map", "mapname", "ride", "battle",
    -- memory-backed (char.lua single sourced, UNVERIFIED)
    "id", "fame", "skup", "dlgid", "npcid",
    -- derived
    "hpp", "mpp",
}

local ABS = "E:/game/sa/tools/luna_c/log/char_dump.txt"
local f = io.open(ABS, "a")
if not f then
    con("char_dump: cannot open " .. ABS)
    return
end
f:write("# ----\n")

local gone = 0
for i = 1, #keys do
    local k = keys[i]
    local v = char[k]
    local line = k .. " = " .. tostring(v)
    if v == nil then
        gone = gone + 1
    end
    con(line)
    f:write(line, "\n")
end
f:close()

-- renamed key must be gone, old key must be nil
local old = char.ridepetno
con("char_dump: written " .. #keys .. " keys, nil=" .. gone)
con("char_dump: ride=" .. tostring(char.ride) .. " ridepetno=" .. tostring(old))

con("---- verdict ----")
-- 只有 t29/t33 是"全量 P 包独有", mask 包带不到;
-- 所以这两个一起是 0/空, 说明全量包可能根本没解析到
con("full-only : lowsride=" .. tostring(char.lowsride)
    .. "  birth=" .. tostring(char.birth))
-- 这几个 mask 包也带得到, 有值 ≠ 全量包解析成功
con("mask-ok   : name=" .. tostring(char.name)
    .. "  reborn=" .. tostring(char.reborn)
    .. "  hp=" .. tostring(char.hp) .. "  lv=" .. tostring(char.lv))

-- probe: where is the working directory?
local p = io.open("cwd_probe.txt", "w")
if p then
    p:write("x\n")
    p:close()
    con("cwd_probe: relative write OK")
else
    con("cwd_probe: relative write FAIL")
end
