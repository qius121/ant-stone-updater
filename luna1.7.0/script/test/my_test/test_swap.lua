-- item_swap_test.lua —— 验证 24 号包(SI)交换是否真的更新了 item 表
-- 用法: 运行本脚本 → 去背包里拖动/交换一次 → 看输出
-- 判据1: 变化的格子里 name 必须对调(说明 24 号包生效)
-- 判据2: 所有格子的 index 必须 == 自己的格子号(说明 index 语义正确)

local function snap()
    local s = {}
    for i = 0, 23 do
        local t = item[i]
        s[i] = {
            valid = t and t.valid or false,
            name  = t and t.name  or "",
            stack = t and t.stack or 0,
            index = t and t.index or -1,
            where = t and t.where or -1,
        }
    end
    return s
end

local base = snap()
local nvalid = 0
for i = 0, 23 do if base[i].valid then nvalid = nvalid + 1 end end
con(string.format("基线已存(有效格 %d 个), 请在 20 秒内拖动一次...", nvalid))

for _ = 1, 200 do
    sleep(100)
    local cur = snap()
    local diff = {}
    for i = 0, 23 do
        if base[i].name ~= cur[i].name
        or base[i].valid ~= cur[i].valid
        or base[i].stack ~= cur[i].stack then
            diff[#diff + 1] = string.format(
                "[%02d] %-10s -> %-10s  stack %d -> %d",
                i, base[i].name, cur[i].name, base[i].stack, cur[i].stack)
        end
    end
    if #diff > 0 then
        con("== 检测到 item 表变化 ==")
        for _, d in ipairs(diff) do con(d) end
        -- 判据2: index 必须等于格子号
        local bad = 0
        for i = 0, 23 do
            if cur[i].index ~= i then
                bad = bad + 1
                con(string.format("!! [%d].index = %d  (不等于格子号)", i, cur[i].index))
            end
        end
        if bad == 0 then con("OK: 所有 index 都 == 自己的格子号 (0-23)") end
        -- 判据3: find 返回的 index 是否就是当前格子
        for i = 0, 23 do
            if cur[i].valid then
                local z = item:find(cur[i].name)
                if z and z.index ~= i then
                    con(string.format("!! find('%s').index = %d, 但它实际在 [%d]",
                        cur[i].name, z.index, i))
                end
            end
        end
        con("== 测试结束 ==")
        return
    end
end
con("20 秒内没检测到变化 —— 请确认拖动了背包里的物品")
