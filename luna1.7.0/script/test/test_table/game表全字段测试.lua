-- game 表全字段自检
-- state: "login" 账密 / "svr" 选线 / "char" 选人物 / "play" 已进图
-- 用法: 任意时刻运行
local keys = {'state'}

local buf = {}
for i = 1, #keys do
  buf[#buf + 1] = keys[i] .. '=' .. tostring(game[keys[i]])
end
con(table.concat(buf, '   '))

-- 交叉校验: 和 WORLD()/GAME() 原始值、战斗状态对照
con(string.format('-- game: %d 个字段 | WORLD=%s GAME=%s isbattle=%s isnormal=%s',
  #keys, tostring(WORLD()), tostring(GAME()),
  tostring(isbattle()), tostring(isnormal())))
