-- 加法器
---@param a number 左值
---@param b number 右值
---@return number 和
function add(a, b)
    return a + b
end

-- 简单问候
-- 打印到游戏中
---@param name string
function hello(name)
    print('hi ' .. name)
end

print(add(3, 5))
hello('world')

package.loaded["mod.utils"] = nil
local ut = require("mod.utils")
con(ut:contains('小石头', '小'))

package.loaded["str"] = nil
local str = require('str')
local s = str:init('12345, 上山打老虎, 体重350, 体长3米5')
con(s.nums())
local stu =
{
    ['name'] = 'Tom',
    ['age'] = 18,
    ['score'] = 98
}
con(stu.name)
local s0 =
[[
hello lua
hi tom
how are you?
]]
