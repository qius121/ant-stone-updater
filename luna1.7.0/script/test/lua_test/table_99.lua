-- ===== 收发包打印已移至C层(OutputDebugString), 此处仅处理系统消息 =====
print('hello lua')
-- clear()
print("=== 脚本开始 ===")

for i = 1, 9 do
	local s = ''
	for j = 1, i do
		s = s .. j .. ' * ' .. i .. ' = ' .. i * j
		if j < i then s = s .. ' ' end
	end
	print(s)
end
print("=== 脚本结束 ===")