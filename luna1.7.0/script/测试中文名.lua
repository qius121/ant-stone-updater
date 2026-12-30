-- 1. 循环主动中断测试, 双击运行或停止运行脚本
-- package.loaded["item"] = nil
cls()
clear()
log.warn('**********while循环测试**********')
local i = 0
while i < 3 do
    print('i = ' .. i)
    con('i = ' .. i)
    i = i + 1
end
log.info('**********数字for遍历**********')
-- 以前: 空格可能是 nil，得逐格判
for i = 0, 3 do
    local t = item[i]
    if t and t.valid then
        cout(i, t.name)
        con(i, t.name)
    end
end
log.debug('**********泛型for遍历**********')
-- 现在: 一行遍历，空格自动跳过
for i, it in pairs(item) do
    if i > 8 and i < 13 then
        con(i, it.name, it.stack)
        cout(i, it.name, it.stack)
    end
end

