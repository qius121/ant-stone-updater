-- chat 表全字段自检
-- 36 号包驱动的环形缓冲, chat[1] 是最新一条, 最多 50 条
-- 用法: 聊过天后运行
local n = #chat
local show = n
if show > 10 then show = 10 end

con('==== chat ====')
for i = 1, show do
  con(string.format('  [%d] %s', i, tostring(chat[i])))
end

con(string.format('-- chat: %d 条(已列最新 %d 条), chat.n=%s', n, show, tostring(chat.n)))
