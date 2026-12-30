---新lua文件测试
cout('打印测试')
-- char 表全字段自检: 每行 5 个 name=value
-- 用法: 进图后运行一次; nil 表示该字段当前没有值
local keys = {
  -- 46 号 P 包写入
  'hp','maxhp','mp','maxmp','vit','str','tgh','dex','exp','maxexp',
  'lv','atk','def','agi','chasma','luck','earth','water','fire','wind',
  'gold','titleno','dp','reborn','learnride','basegrano','skywalker',
  'lowsride','modelid','namecolor','skillclass','skilllv','skillexp',
  'herofloor','ridelv','point','etc','ftype','newfame','tradestate',
  'channel','quickchannel','fmleader','fmsprite','big4fm','maxload',
  -- 文本
  'name','fname','family','birth','ridename',
  -- 内存现读
  'x','y','dir','map','mapname','ride','battle','hpp','mpp','id',
  'fame','skup','dlgid','npcid','status','mailpet',
}

local buf, nilcnt = {}, 0
for i = 1, #keys do
  local k = keys[i]
  local v = char[k]
  if v == nil then nilcnt = nilcnt + 1 end
  buf[#buf + 1] = k .. '=' .. tostring(v)
  if #buf == 5 or i == #keys then
    con(table.concat(buf, '   '))
    buf = {}
  end
end
con(string.format('-- 共 %d 字段, nil %d 个', #keys, nilcnt))