--[[
纯Luna独立脚本
功能：**不发送任何指令**，只读取当前已弹出对话框内的【三围成长】，忽略满级评分预测
使用：手动游戏内执行 /pet 1-5 弹出窗口后，再运行脚本
运行：Luna控制台 print /lua:parse_sanwei_only
不发包、不弹窗、不关闭窗口，仅解析读取对话框文本
]]

local function parseSanwei()
    if not dialog.valid then
        cout("当前没有打开的对话框！请先手动执行 /pet X 弹出窗口")
        return nil
    end

    local txt = dialog.data
    -- 只匹配三围成长，不再处理满级评分预测
    local growStr = string.match(txt, "三围成长%：%s*([%d%.]+)")
    local growVal = growStr and tonumber(growStr) or nil

    return growVal
end

-- ==========主逻辑 =========
cout("=====仅解析三围成长（不读取满级评分） =====")
local grow = parseSanwei()

if grow ~= nil then
    cout("读取成功")
    cout("三围成长:" .. grow)
    log.info(string.format("三围成长=%.3f", grow))
else
    cout("❌对话框内没有找到【三围成长】数据")
    log.warn("解析失败，对话框文本不存在目标字段")
end

exit()
