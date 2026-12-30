clear()
con('====== Luna v1.7.0 测试 ======')
-- ====== 1. chat 表测试 ======
con('[1] chat 聊天表')
con('  chat.n = ' .. (chat.n or 0))
sleep(100)
local n = 1
if chat.n > 0 then
    local max = chat.n
    for i = 1, max do
        local rnd = math.random(2, 5)
        n = n + rnd
        if n < max then
            con(string.format('    [%d] %s', i, chat[i] or ''))
        end
    end
else
    con('  暂无聊天记录(游戏中发句话试试)')
end
sleep(100)
local s = '玩家'
if chat:contains(s) then
    con('  chat:contains(s) = true')
end
sleep(100)

-- ====== 2. dialog 表测试 ======
con('[2] dialog 对话框表')
if isdialog() then
    con('  全局 isdialog() = true')
    con('  dialog.valid = ' .. tostring(dialog.valid))
    con('  dialog:isdialog() = ' .. tostring(dialog:isdialog()))
    con('  type=' .. (dialog.type or '?')
        .. ' button=' .. (dialog.btn or '?')
        .. ' id=' .. (dialog.id or '?')
        .. ' unitid=' .. (dialog.npc or '?'))
    con('  行数=' .. (dialog.n or 0))
    con('  data=' .. (dialog.data or ''))

    if dialog.n > 0 then
        con('  各行:')
        for i = 0, dialog.n - 1 do
            con(string.format('    [%d] %s', i, dialog[i] or ''))
        end
    end

    if dialog:contains('上') then
        con('  dialog:contains("上") = true')
    else
        con('  dialog:contains("上") = false')
    end
else
    con('  isdialog() = false (当前无对话框)')
end
sleep(100)


-- ====== 2. 数据表完整性 ======
con('[3] 数据表完整性')
con('  char.name = ' .. char.name)
con('  #item    = ' .. #item)
con('  item[1]    = ' .. item[1].name)
con('  pet[0]    = ' .. pet[0].name)
con('  magic.n   = ' .. magic.n)
con('  skill.n   = ' .. skill.n)
con('  team.n    = ' .. team.n)
con('  #unit    = ' .. #unit)
sleep(100)

-- ====== 3. unit 测试 ======
con('[3] unit 遍历测试')
local n = 1
for id, u in pairs(unit) do
    local rnd = math.random(2, 5)
    n = n + rnd
    if n < #unit then
        con(u.id, u.name, u.x, u.y)
    end
end

-- ====== 4. battle 测试 ======
con('[4] battle 是否战斗中测试')
con('isbattle() = ' , isbattle())
con('battle.inbattle = ' , battle.inbattle)
