-- petequip_test.lua —— 宠物装备表 petequip / pequip / puequip 测试
-- 2026-11-14 新增: 数据源是 46 号 S 包 B 段(登录全量 + 穿脱增量), 0 基:
--   petequip[宠0-4][格0-6]  格序: 0头 1牙 2爪 3胸 4背 5翅 6脚
-- 字段契约同 item 表: valid/index/name/memo/damage/stack/color/modelid/level/type
-- 在 editer 里右键 -> 运行; 登录进图后有效, 退登后表被重置为空。
clear()
-- 1. 扫 5 只宠的装备, 打印非空格
for p = 0, 4 do
    if petequip[p] then
        local n = #petequip[p]
        con(string.format('宠%d: 装备 %d 件', p, n))
        for s = 0, 6 do
            local e = petequip[p][s]
            if e and e.valid then
                con(string.format('  [%d] %s (memo=%s dmg=%s type=%d)',
                    s, e.name, e.memo, e.damage, e.type))
            end
        end
    end
end

-- 2. find: 第 3 只宠有没有名字含 "爪" 的装备 (? 前缀 = 精确匹配, 同 item 表)
local p0 = petequip[0]
if p0 then
    con('宠0 find 爪 ->', p0:find('爪').name)
    con('宠0 find 头套 ->', p0:find('头套').name)
end

-- 3. 穿装/脱装 (战斗中/安全区均可试, 发协议 127):
--    pequip(宠号, 背包格9-23 | 装备名[, memo])  —— 按格号或名字穿, 服务端按类型定格, 成功 true
--    puequip(宠号, 宠装格0-6 | 装备名[, memo])  —— 按格号或名字脱, 返回落到的背包格号
-- 例:
print(pequip(0, '牙套'))   -- 给宠0穿名为"牙套"的装备
-- print(pequip(0, 13))             -- 按背包格13穿
-- print(puequip(0, 2))             -- 脱宠0的爪(格2), 返回背包格号
-- print(puequip(0, '牙套'))        -- 按名字脱
