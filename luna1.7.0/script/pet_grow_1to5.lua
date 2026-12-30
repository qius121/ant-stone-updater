--[[
石器 Luna‑ASSA脚本
命令格式：/pet 1‑5 弹出宠物成长对话框
宠物栏位：1,2,3,4,5
输出ASSA变量：
    @pet_slot        扫描宠物位置(1‑5)
    @sanwei_grow     三围成长，失败为空字符串""
    @max_score       满级预测评分，失败为空字符串""
    @scan_result     ok / fail
]]

--- 发送 /pet N 聊天指令弹出成长窗口
-- @param slot number 宠物位置：1~5
local function sendPetCmd(slot)
    if slot < 1 or slot > 5 then
        log.error("宠物位置必须是1‑5！")
        return false
    end
    local msg = string.format("/pet %d", slot)
    local x = char.x
    local y = char.y
    -- TK协议 id=35，附近聊天 area=0
    send(35, x, y, msg, 0, 0)
    log.info("发送指令："..msg)
    cout("发送指令："..msg)
    return true
end

--- 解析对话框文本，提取三围成长、满级评分预测
-- @return growVal, scoreVal  nil=未找到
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

--- 扫描单个宠物位置
-- @param petSlot 1‑5
-- @return grow, score
local function scanOnePet(petSlot)
    -- 关闭遗留旧弹窗
    if dialog.valid then
        btn("CANCEL")
        sleep(300)
    end

    sendPetCmd(petSlot)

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
        log.warn(string.format("宠物%d，等待/pet弹窗超时，无对话框返回", petSlot))
        return nil, nil
    end

    local g, s = parsePetGrowDialog()
    return g, s
end

--=============================================
-- 【单只扫描】修改这里数字1‑5指定宠物
--=============================================
local targetPetSlot = 1

-- 重置ASSA变量
doasc('let @pet_slot = ""')
doasc('let @sanwei_grow = ""')
doasc('let @max_score = ""')
doasc('let @scan_result = "fail"')

cout("=====宠物成长扫描开始，位置："..targetPetSlot.." =====")
local grow, score = scanOnePet(targetPetSlot)

if grow ~= nil then
    cout("✅扫描成功！三围成长："..grow.." 满级预测评分："..(score or "无"))
    log.info(string.format("pet[%d] 三围成长=%.3f |满级评分=%s", targetPetSlot, grow, tostring(score or "nil")))

    doasc(string.format('let @pet_slot = "%d"', targetPetSlot))
    doasc(string.format('let @sanwei_grow = "%.3f"', grow))
    doasc(string.format('let @max_score = "%s"', score or ""))
    doasc('let @scan_result = "ok"')
else
    cout("❌扫描失败，对话框未识别三围成长")
    log.warn("pet["..targetPetSlot.."]解析失败")
    doasc(string.format('let @pet_slot = "%d"', targetPetSlot))
end

-- 扫描完成自动关闭弹窗，不需要就注释掉
if dialog.valid then
    btn("OK")
end

exit()
-- 新建脚本（UTF-8 编码，直接写中文就行）
