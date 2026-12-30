-- 新建脚本（UTF-8 编码，直接写中文就行）

-- 长途寻找单位(玩家/npc,支持主副名的模糊匹配),并自动靠近
--- @param x int 终点坐标x
--- @param y int 终点坐标y
--- @param name string 目标单位模糊主副名字
--- @return bool
function find_npc(x, y, name)
    path.walk(x, y, 5, 10)
    repeat
        sleep(10)
        if unit:find(name) then
            path.stop()
            return(path.npc(name))
        end
    until path.state() != 'walk'
end
local name = '询问'
con(find_npc(82,94, name))


