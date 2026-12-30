clear()
package.loaded['utils'] = nil -- 热更lua模块,便于边改边测
package.loaded['str'] = nil -- 热更lua模块,便于边改边测
local win = require('win') -- 加载lib下win.dll
local str = require('str') -- 加载lib下str.dll
require('utils') -- 加载mod下utils.lua

function test_log() -- 测试多类型log的输出
    log.debug('调试信息')
    log.info('hp = ' .. 10)
    log.warn('血量偏低')
    log.error('找不到目标')
end
function test_mulbtn() -- 调用win.dll里的多按钮弹窗
    local data = {}
    for i = 9, 23 do
        if item[i].valid then
            local item = i .. ' 名称: ' .. item[i].name .. ' 数量: ' .. item[i].stack
            table.insert(data, item)
        end
    end
    local r = win.dlg_buttons("背包物品列表", "请选择物品", data, 3, 200)
    if r then
        con("点击了第: " .. r .. "个按钮")
        con('选择背包物品索引: '..data[r])
    else
        con('你并没有选择任何项')
    end
end

-- 字符串的乘法和加法测试
con('*'*10 + '测试luna的多种模块的导入及调用' + '*'*10)
local cs = win.str -- 调用win.dll里的str模块
local c = cs:init('hello lua') -- 调用win.str的init构造函数
con(c.self)
local s = str:init('12345,上山打老虎,体重350,体长3米5') -- 定义字符串对象
con(s.nums()) -- 调用字符串对象的nums方法,获取所有数字
con(utils:split('羽毛|耐久力药|声望卷', '|')) -- 调用utils内的split方法
test_log()
test_mulbtn()
print()







