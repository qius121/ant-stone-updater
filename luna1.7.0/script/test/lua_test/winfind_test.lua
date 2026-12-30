-- 验证窗口识别没被改坏(assa 标题前缀变了)
-- 1) set()      -> 要能找到**游戏**窗口(标题含 LV:, 现在按 PID 认)
-- 2) doasc()   -> 要能找到**assa 主窗**(类名 ThunderRT6FormDC + PID)
-- 3) runasc()  -> 同上

log.info('=== 窗口识别自检 ===')

-- 1) doasc: 在 assa 里执行一行 asc 代码
local ok1, err1 = doasc('print hello')
log.info('doasc ->', tostring(ok1), tostring(err1))

-- 2) runasc: 跑 assa 的脚本文件
local ok2, err2 = runasc('run_lua')
log.info('runasc ->', tostring(ok2), tostring(err2))

-- 3) set: 改一个游戏设置项(读回校验)
local ok3, err3 = set('战斗物品补气', 30)
log.info('set ->', tostring(ok3), tostring(err3))

-- 4) 顺带看看游戏里的状态还在不在
log.info('char.x =', char.x, ' char.y =', char.y)
log.info('unit.n =', unit.n)
