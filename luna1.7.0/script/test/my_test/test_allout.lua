-- 测试所有类型的输出
-- print,单色输出到游戏
-- cout,菜色输出到游戏
-- con,单色输出到控制台和editer
-- log,菜色输出到控制台和editer

--====测试1.print===--
print('hello stone age')
print('hello lua')
--===测试2.cout===--
cout('12345,上山打老虎')
cout('体重350,体长3米5')
--===测试3.log===--
log.warn('请注意: 血量见底了!')
log.info('人物名: Tom')
log.debug('调试信息: 变量输出')
log.error('变量未定义错误:', age)
--===测试4.con===--
con('人物血量: ' .. char.hp)
con('宠物1血量: ' .. pet[1].hp)
