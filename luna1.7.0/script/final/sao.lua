-- 萨村记录点 -> 2000(59,86)
-- 用法(游戏里 asc): print /lua:sao        (带不带 .lua 都行)
-- 长逻辑建议放 .lua 文件; 短逻辑也可以直接在 .asc 里写 Lua(混编)。
path.map(1000, 92, 99, function(ok, why)
    if ok then
        cout("已经到达萨村记录点")
        path.map(2000, 59, 86)
    else
        cout("没到:", why)
    end
end)

-- 2026-11-20: 现在 ASC 脚本里可以直接写 Lua 语句(见 docs\asc_lua混编.md), 本文件仍建议用 /lua: 跑文件。
