-- 新建脚本（UTF-8 编码，直接写中文就行）
--[[
只扫描宠物位置2
命令：/pet 2
输出ASSA变量：
    @pet_slot        = "2"
    @sanwei_grow     三围成长数值字符串，失败=""
    @max_score       满级预测评分，失败=""
    @scan_result     ok / fail
]]

local function sendPetCmd(slot)
    local msg = string.format("/pet %d", slot)
    local x = char.x
    local y = char.y
    send(35, x, y, msg, 0, 0)
    log.info("发送指令："..msg)
    cout("发送指令："..msg)
    return true
end

local function parsePetGrowDialog()
    if not dialog.valid then
        return nil, nil
    end
    local txt = dialog.data
    local growStr = string.match(txt, "三围成长%：%s*([%d%.]+)")
    local scoreStr = string.match(txt, "满级评分预测%：%s*([%d]+)")
    local growVal = growStr and tonumber(growStr) or nil
    local scoreVal = scoreStr and tonumber(scoreStr) or nil
    return growVal, scoreVal
end

local function scanPet2()
    -- 关闭残留旧对话框
    if dialog.valid then
        btn("CANCEL")
        sleep(300)
    end

    sendPetCmd(2)

    local waitMs = 0
    local timeout = 1500
    while waitMs < timeout do
        if dialog.valid then
            break
        end
        sleep(100)
        waitMs = waitMs + 100
    end

    if not dialog.valid then
        log.warn("等待/pet 2弹窗超时，未收到对话框")
        return nil, nil
    end

    local g, s = parsePetGrowDialog()
    -- 自动关闭弹窗
    if dialog.valid then
        btn("OK")
        sleep(200)
    end
    return g, s
end

-- 重置ASSA变量
doasc('let @pet_slot = ""')
doasc('let @sanwei_grow = ""')
doasc('let @max_score = ""')
doasc('let @scan_result = "fail"')

cout("===== 仅扫描宠物位置2 =====")
local grow, score = scanPet2()

if grow ~= nil then
    cout("✅扫描成功！三围成长："..grow.." 满级预测评分："..(score or "无"))
    log.info(string.format("pet[2] 三围成长=%.3f | 满级评分=%s", grow, tostring(score or "nil")))

    doasc('let @pet_slot = "2"')
    doasc(string.format('let @sanwei_grow = "%.3f"', grow))
    doasc(string.format('let @max_score = "%s"', score or ""))
    doasc('let @scan_result = "ok"')
else
    cout("❌扫描失败，未识别到三围成长数据")
    log.warn("pet[2] 解析失败")
    doasc('let @pet_slot = "2"')
end

exit()
