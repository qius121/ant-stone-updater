-- luna专用,一键加加往返漆黑20楼
set('自动逃跑', 1)
path.opt(10, 20)
if map.id != 3000 then
    con('请在加加村内运行')
    cout('请在加加村内运行')
    exit()
end
function chg_40(x, y, mapid, dir)
    repeat
        path.walk(x, y)
        sleep(800)
        send(34, dir)
        sleep(500)
        btn('确定')
        sleep(500)
    until map.id == mapid
end
function wait_map(id, x, y)
    repeat
        sleep(100)
    until map.id == id and map.x == x and map.y == y
end
function goto_40()
    path.map(40)
    repeat
        sleep(100)
    until map.id == 40
    con('到达海底通路')
    sleep(500)
end
goto_40()
chg_40(12, 1, 31301, 2)
path.map(300, 102, 228)
wait_map(300, 102, 228)
repeat
    send(34, 2)
    sleep(500)
    btn('确定')
    sleep(500)
until map.x == 105 and map.y == 228
path.walk(108, 226)
repeat
    sleep(1000)
    send(34, 0)
    sleep(500)
    btn('确定')
    sleep(500)
until map.id == 32001
path.map(32010, 53, 30)
wait_map(32010, 53, 30)
set('自动逃跑', 0)
repeat
    send(34, 2)
    sleep(500)
    btn('确定')
    sleep(1000)
until isbattle()
repeat
    sleep(100)
until isnormal()
set('自动逃跑', 1)
sleep(1000)
path.map(32016, 31, 40)
wait_map(32016, 31, 40)
repeat
    send(34, 0)
    sleep(500)
    btn('确定')
    sleep(800)
until map.x == 31 and map.y == 37
path.map(32020, 20, 10)
wait_map(32020, 20, 10)
cout('已经到达漆黑20楼')
sleep(3000)
cout('3秒后将返回加加')
sleep(3000)
goto_40()
chg_40(11, 18, 31501, 2)
path.map(3000, 94, 97)
wait_map(3000, 94, 97)
cout('已经到达加加')






