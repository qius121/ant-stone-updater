-- 新建lua脚本（UTF-8 编码，直接写中文就行）
package.loaded['utils'] = nil
require('utils')
require('item')
cls()
if char.name == '002' then
	ut:accept('001', '气力, 耐久', '2, 3, 1', 1000)
else
	ut:trade('002', '耐久, 气力', '1, 2, 4', 5000)
end