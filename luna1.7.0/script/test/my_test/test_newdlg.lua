-- close()
-- btn('#Kp4f')
cls()
con('即将弹出自定义对话框')
local ok, err = dlg('Lua传数据给asc\nLUNA dlg 测试第一行\n第二行数据ABC123\n第三行数据XYZ789', '确定|上一页|下一页|取消', 1, 500)
con(ok, err)

-- con(ok, err)
-- con(chat[1])
-- btn('cancel')
-- sleep(500)
-- say('hi')
-- sleep(300)
-- btn('确定')
-- sleep(300)
-- btn(2)
-- sleep(300)
-- btn('确定')
-- send(67, map.x, map.y, 446, 1638, 4, '')
-- dlg_close()
-- sleep(500)
-- send(67, map.x, map.y, 447, 1638, 0, '2')
-- dlg_close()
-- sleep(500)
-- send(67, map.x, map.y, 448, 1638, 4, '')
-- dlg_close()
-- sleep(500)
-- con(dialog[1])
-- con(dialog[2])
-- con(dialog[3])
-- con(dialog[4])
-- con(dialog[5])

-- con(writestr(0x5676FD, 'Eric'))
-- con(readstr(0x5676FD, 50))
-- con(writestr(0x5696ED, 'python'))
-- con(readstr(0x5696ED, 50))
-- con(writestr(0x56AB0D, '你好'))
-- con(readstr(0x56AB0D, 50))
-- con(writestr(0x56CAFD, 'lua'))
-- con(readstr(0x56CAFD, 50))

-- local n = 0
-- repeat
--   send(81, 1)
--   repeat
--     sleep(100)
--   until map.id == 2000
--   path.walk(68, 54)
--   sleep(300)
--   send(67, map.x, map.y, 1, 21, 0, '5')
--   repeat
--     sleep(100)
--   until map.id == 500
--   n = n + 1
--   sleep(300)
--   cout('过图传送', n, '次')
-- until n >= 50

