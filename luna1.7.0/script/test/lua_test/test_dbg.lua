clear()
con('测试DBUG功能和代码配色')
local stu = {name = 'Tom', age = 18, hobby = {'sing', 'ball'}}
function func(x)
    for j = 1, x do
        table.insert(arr[x - 3], j)
    end
end
arr, rnd = {}, math.random(0, 9)
local name, age, sex, score = 'Tom', 18, '男', 95
for i = 1, 7 do
    con('i = ' .. i)
    if i > 3 then
        table.insert(arr, {})
        func(i)
    end
end
con(rnd, stu.age, stu.hobby[2], stu['hobby'][1])
con(arr[2], 123, 'asd', nil, false)






