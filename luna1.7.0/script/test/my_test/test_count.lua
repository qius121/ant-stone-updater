-- 表项数统一契约测试
-- 契约：列表型表 t 的 t.n 与 #t 都返回 number 且恒等；t:n() 必须报错
-- 用法：assa 加载本文件，看控制台

local function chk(name, t)
    if type(t) ~= 'table' then
        con(name .. ' : 表不存在, 跳过')
        return
    end

    -- 取值都包 pcall：任何一边炸了都要报出来，不能连坐截断后面的表
    local ok1, a = pcall(function() return t.n end)
    local ok2, b = pcall(function() return #t end)
    if not ok1 then a = 'ERR:' .. tostring(a) end
    if not ok2 then b = 'ERR:' .. tostring(b) end

    local ta = type(a)
    local tb = type(b)
    local same = ok1 and ok2 and (ta == 'number') and (tb == 'number') and (a == b)
    con(string.format('%-14s n=%-6s #=%-6s %s',
        name, tostring(a), tostring(b),
        same and 'OK' or '*** 不一致 ***'))

    -- #t 连取两次必须一样，不能有副作用
    if ok2 then
        local b2 = #t
        if b2 ~= b then
            con(string.format('%-14s *** #t 不稳定: %s -> %s', name, tostring(b), tostring(b2)))
        end
    end

    -- t:n() 必须报错（n 是字段不是函数）
    local ok, err = pcall(function() return t:n() end)
    if ok then
        con(string.format('%-14s *** t:n() 竟成功 -> %s', name, type(err)))
    -- else
    --     con(string.format('%-14s :n() 按预期报错 OK', name))
    end
end

-- 手数一遍 valid 格，核对 t.n 数出来的个数是真的
local function manual(name, t, lo, hi)
    if type(t) ~= 'table' then return end
    local c = 0
    for i = lo, hi do
        local v = t[i]
        if v and v.valid then c = c + 1 end
    end
    local ok, n = pcall(function() return t.n end)
    if not ok then n = 'ERR' end
    con(string.format('%-14s 手数=%d  t.n=%-6s %s',
        name, c, tostring(n), (n == c) and 'OK' or '*** 对不上 ***'))
end

-- unit 键是 id（不连续），只能 pairs 数
local function manual_pairs(name, t)
    if type(t) ~= 'table' then return end
    local c = 0
    for _ in pairs(t) do
        c = c + 1
    end
    local ok, n = pcall(function() return t.n end)
    if not ok then n = 'ERR' end
    con(string.format('%-14s pairs=%d  t.n=%-6s %s',
        name, c, tostring(n), (n == c) and 'OK' or '*** 对不上 ***'))
end

con('==== 表项数统一测试  t.n == #t  都是 number ====')
sleep(20)
chk('unit',        unit)
chk('item',        item)
chk('bag.item',    bag and bag.item)
chk('bag.pet',     bag and bag.pet)
chk('pet',         pet)
chk('team',        team)
chk('skill',       skill)
chk('magic',       magic)
chk('chat',        chat)
chk('dialog',      dialog)

if pet and pet[0] and pet[0].skill then
    chk('pet[0].skill', pet[0].skill)
else
    con('pet[0].skill : 没宠, 跳过')
end

con('---- 交叉核对: 手数 vs t.n ----')
manual_pairs('unit',  unit)
manual('item',     item,     0, 23)
manual('bag.item', bag and bag.item, 0, 59)
manual('bag.pet',  bag and bag.pet,  0, 49)
manual('pet',      pet,      0, 4)

con('==== 测试结束 ====')
