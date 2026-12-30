-- log_test.lua —— 彩色日志 API 测试
-- 在 editer 里右键 -> 运行, 看 Luna 控制台的颜色

log.debug('调试信息')
log.info('hp = ' .. 1095)
log.warn('血量偏低')
log.error('找不到目标')

-- 多参数 + 表格(格式和 con 一致)
log.info('坐标', 100, 200)
log.info('背包:', { hp = 100, name = '药水' })

-- con 的输出不受影响(还是默认色)
con('这是 con 的输出, 应该是默认灰白色')

-- 关掉 debug 和 info
log.level = 2
log.debug('这条不该出现')
log.info('这条也不该出现')
log.warn('这条应该出现')
log.error('这条也应该出现')

-- 恢复
log.level = 4
log.info('恢复全部')
