clear()
cls()
local point = 
{
    {74, 34}, {537, 614}, {635, 493}, {537, 614}
}
function wait_pos(x, y)
    repeat
        sleep(10)
    until map.x == x and map.y == y
    sleep(300)
end
function wait_map(id)
    repeat
        sleep(10)
    until map.id == id
    sleep(300)
end
function my_task()
    con('--- 1. 回记录点 ---')
    local ok = send(81, 1)
    wait_map(2000)
    con('--- 2. 到渔村口 ---')
    path.walk(74, 34)
    wait_pos(74, 34)
    -- sleep(300)
    con('--- 3. 去水田 ---')
    path.walk(537,614)
    wait_pos(537, 614)
    con('--- 4. 去萨村口 ---')
    -- sleep(300)
    path.walk(635, 493)
    wait_pos(635, 493)
    con('--- 5. 回渔村 ---')
    -- sleep(100)
    path.walk(537,614)
    wait_pos(537, 614)
    sleep(100)
    path.walk(78, 615)
    wait_map(2000)
    -- sleep(500)
    con('--- 6. 到渔村记录点 ---')
    path.walk(65, 58)
end
my_task()

