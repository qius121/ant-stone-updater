-- 新建脚本（UTF-8 编码，直接写中文就行）
cls()
require('utils')
for i = 1, 10 do
	if i % 2 == 0 then
		ut:chgid('001', '000', 0, 2, 0)
	else
		ut:chgid('002', '000', 0, 3, 0)
	end
	cout('换号上线成功, 5秒后将轮询下一次')
	sleep((5000))
end
