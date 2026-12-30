---@diagnostic disable: redundant-parameter, param-type-mismatch
---@show_name it
---@project Luna-Assa
---@version 1.0.2
---@description luna模块，物品属性和功能函数
---@author eric
---@license MIT
--[[
version 1.0.2
    更新1: 变更了item:move函数,它能全能移动物品,包括装备和背包
    更新2: 增加了仓库道具的说明地址,支持说明查询索引
    version 1.0.1
    更新1: 增加了item:doff支持多个物品名或副名和位置混合丢弃
    更新2: 变更了item:use使用道具的间隔时间300为5毫秒
    更新3: 设置了item:use函数的默认参数,无参为给人物使用1个道具
    更新3: 增加了item:bank存取石币的功能
    更新4: 变更了item:idx的参数,0:背包+装备,-1:装备,无参背包
]]

---@diagnostic disable: undefined-field, undefined-global
it = {
    FIRST_BASE_ADDR = 0x462C032, -- 装备0号物品的名称基础地址
    STEP = 0x184,                -- 所有固定偏移(装备0-8 → 背包9-23)
    EQUIP_START = 0,           -- 装备起始编号
    EQUIP_END = 8,             -- 装备结束编号
    SLOT_START = 9,              -- 背包起始编号
    SLOT_END = 23,               -- 背包结束编号
    OFFSET_NAME_TO_MEMO = 0x2E,  -- 物品名到说明文的偏移
    OFFSET_MEMO_TO_DURA = 0x55,  -- 说明文到耐久度的偏移
    OFFSET_NAME_TO_STACK = 0xDA, -- 物品名到叠加数量的偏移
    OFFSET_NAME_TO_FLAG = 0xA,   -- 物品名到标志位的偏移(字节类型)
    -- 定义属性名与说明的映射表（核心：统一管理说明文本）
    attrdesc = {
        name = "物品名称",
        memo = "物品说明",
        dura = "耐久度",
        stack = "堆叠数量",
        valid = "是否有效"
    },
    -- 【关键】自定义的函数说明（可自行添加/修改）
    funcdesc = {
        space = "函数: 返回背包空位数",
        idx = "函数: 返回物品的索引,装备:0-8,背包:9-23",
        empty = "函数: 返回背包第1个空位索引",
        is_full = "函数: 返回背包是否已经满",
        is_empty = "函数: 返回背包是否已经全空",
        count = "函数: 统计物品的数量,可装备,可背包",
        doff = "函数: 全能丢物品,可定义数量,位置等",
        swap = "函数: 交换二个位置的物品,注意:对应位置不可为空",
        use = "函数: 使用物品,可定义数量,位置等",
        move = "函数: 移动物品到另一空位,注意: 对应位置必须为空",
        stone = "函数: 丢弃或拾取石币,具体参数说明请查看函数原型",
        has = "函数: 对多个物品是否存在的检查,请用|分割,例如:has('羽毛|飞行')",
    },
}

-- 道具仓库地址常量
it.store = {
    base_addr = 0x455B5E0,  -- 仓库物品名地址
    base_memo1 = 0x455B5FD, -- 仓库物品说明1地址
    base_memo2 = 0x455B61A, -- 仓库物品说明2地址
    offset = 0x88,          -- 偏移量
    str_len = 50            -- 字符串长度
}

-- 设置元表，实现动态访问
setmetatable(it, {
    __index = function(_, index)
        -- 1. 校验索引有效性:仅支持 0-8(装备) 和 9-23(背包)
        local isEquip = type(index) == "number" and index >= it.EQUIP_START and index <= it.EQUIP_END
        local isSlot = type(index) == "number" and index >= it.SLOT_START and index <= it.SLOT_END
        if not isEquip and not isSlot then return nil end -- 索引无效时返回nil

        -- 2. 统一计算基础地址(0-8 装备, 9-23 背包, 与 luna 的 it 表一致)
        local offset                          -- 相对于第1格(装备0号)的偏移步数
        if isEquip then
            offset = index - it.EQUIP_START -- 0-8 直接对应 0-8 步
        else
            offset = index                    -- 背包 9-23 对应 9-23 步
        end
        local base_addr = it.FIRST_BASE_ADDR + offset * it.STEP -- 统一推导基础地址

        -- 3. 读取属性时区分装备和背包(限制装备的stack访问)
        return setmetatable({}, {
            __index = function(_, key)
                -- 读取标志位
                local flag
                local success, result = pcall(readbyte, base_addr - it.OFFSET_NAME_TO_FLAG)
                if success then
                    flag = result
                else
                    flag = 0
                end
                if key == "valid" then return flag == 1 end
                local hasItem = (flag ~= 0)
                if not hasItem then return "" end
                if key == "name" then
                    return readstr(base_addr, 100) or ""
                elseif key == "memo" then
                    return readstr(base_addr + it.OFFSET_NAME_TO_MEMO, 100) or ""
                elseif key == "dura" then
                    local dura_addr = base_addr + it.OFFSET_NAME_TO_MEMO + it.OFFSET_MEMO_TO_DURA
                    return readstr(dura_addr, 100) or ""
                elseif key == "stack" then
                    -- 若为装备(0-8)，返回空字符串；否则正常读取
                    if isEquip then
                        return ""
                    else
                        local stack_addr = base_addr - it.OFFSET_NAME_TO_STACK
                        return readint(stack_addr) or 0
                    end
                end
            end,

            __pairs = function(t) -- 内层__pairs：返回标准迭代器,用于用户遍历属性名称用
                local keys = { 'name', 'memo', 'dura', 'stack', 'valid' }
                local i = 0
                -- 迭代器函数：必须返回 键,值（pairs的标准格式）
                return function()
                    i = i + 1
                    local key = keys[i]
                    if key then
                        return key, it.attrdesc[key] -- 动态读取子表的属性值
                    end
                end
            end
        })
    end,


    __pairs = function() -- 外层__pairs,返回标准迭代器,用于用户遍历分类函数用
        -- 步骤1：定义要返回的键值对（k=分类/函数名，v=范围/说明）
        local keyValueList = {
            -- 第一组：装备索引
            { k = "装备索引", v = string.format("%d-%d", it.EQUIP_START, it.EQUIP_END) },
            -- 第二组：背包索引
            { k = "背包索引", v = string.format("%d-%d", it.SLOT_START, it.SLOT_END) },
            -- 第三组：自定义函数名+说明（从item.funcdesc读取，你可自行扩展）
            { k = "space", v = it.funcdesc.space },
            { k = "idx", v = it.funcdesc.idx },
            { k = "empty", v = it.funcdesc.empty },
            { k = "is_full", v = it.funcdesc.is_full },
            { k = "is_empty", v = it.funcdesc.is_empty },
            { k = "count", v = it.funcdesc.count },
            { k = "doff", v = it.funcdesc.doff },
            { k = "swap", v = it.funcdesc.swap },
            { k = "use", v = it.funcdesc.use },
            { k = "move", v = it.funcdesc.move },
            { k = "stone", v = it.funcdesc.stone },
            { k = "has", v = it.funcdesc.has },
            -- 如需添加新函数，直接加一行：{k = "新函数名", v = "新函数说明"}
        }
        -- 步骤2：返回标准迭代器
        local i = 0
        return function()
            i = i + 1
            local entry = keyValueList[i]
            if entry then
                return entry.k, entry.v -- k=装备索引/背包索引/函数名，v=范围/说明
            end
        end
    end
})

-- 辅助函数:处理单个格子的统计
function it:count_single(idx, str, need_stack)
    local item_obj = self[idx]
    if not item_obj.valid then
        return 0
    end
    -- 匹配名字或说明文
    if not (ut:contains(item_obj.name, str) or ut:contains(item_obj.memo, str)) then
        return 0
    end
    -- 装备(0-8)无堆叠，固定返回1；背包按需返回堆叠数或1
    if idx >= self.EQUIP_START and idx <= self.EQUIP_END then
        return 1
    else
        return need_stack and (item_obj.stack or 0) or 1
    end
end

-- 查找物品str在背包中的索引(支持模糊匹配)<br>
-- n:无参只查背包 n:0背包和身上<br>
-- -1 只查身上装备(0-8)<br>
-- 101>头盔,102>衣服,103>左手,104>右饰,105>左饰<br>
-- 106>腰带,107>右手,108>鞋子,109>手套(旧写法, 现返回0-8)<br>
function it:idx(str, mode)
    local start, end_
    -- 根据 mode 确定查询范围
    if not mode then       -- 背包
        start, end_ = 9, 23
    elseif mode == -1 then -- 装备
        start, end_ = 0, 8
    elseif mode == 0 then  -- 背包和装备
        return self:idx(str) or self:idx(str, -1)
    else
        return nil -- 无效模式
    end
    -- 遍历目标范围
    for index = start, end_ do
        local item_obj = self[index]
        if item_obj.valid then
            if ut:contains(item_obj.name, str) or
                ut:contains(item_obj.memo, str) then
                return index
            end
        end
    end
    return nil
end

-- 返回背包第1个空位索引<br>
-- 若背包满，则返回nil<br>
function it:empty()
    for index = self.SLOT_START, self.SLOT_END do
        local item_obj = self[index]
        if not item_obj.valid then
            return index
        end
    end
    return nil
end

-- 检查背包是否已满<br>
-- 背包满返回true；否则返回false<br>
function it:is_full()
    return self:empty() == nil
end

-- 返回背包是否有空位<br>
-- 若背包有空位返回true；否则返回false<br>
function it:is_empty()
    return not self:is_full()
end

-- 计算背包空位数
function it:space()
    local empty = 0
    for index = self.SLOT_START, self.SLOT_END do
        local item_obj = self[index]
        if not item_obj.valid then
            empty = empty + 1
        end
    end
    return empty
end

-- 统计物品数量, 支持模糊匹配<br>
-- n:0 统计背包加身上装，不统计堆叠；<br>
-- n:1 只统计背包9-23，包括堆叠数；<br>
-- n:-1 只统计装备(0-8)<br>
-- 无参, 则返回背包有道具的格子数(不统计堆叠)
function it:count(str, n)
    local mode = n or 0
    local total = 0

    if str == nil then return (15 - self:space()) end
    -- 根据数字模式区分统计逻辑
    if mode == nil then
        -- 无参:只统计背包(9-23)，不看堆叠(算格子数量)
        for idx = self.SLOT_START, self.SLOT_END do
            total = total + self:count_single(idx, str, false)
        end
    elseif mode == 1 then
        -- 1:只统计背包(9-23)，算堆叠总数
        for idx = self.SLOT_START, self.SLOT_END do
            total = total + self:count_single(idx, str, true)
        end
    elseif mode == -1 then
        -- -1:只统计装备(0-8)，装备无堆叠(算格子数量)
        for idx = self.EQUIP_START, self.EQUIP_END do
            total = total + self:count_single(idx, str, false)
        end
    elseif mode == 0 then -- 0:统计背包(9-23)和身上装，不统计堆叠(算格子数量)
        for idx = self.SLOT_START, self.SLOT_END do
            total = total + self:count_single(idx, str, false)
        end
        for idx = self.EQUIP_START, self.EQUIP_END do
            total = total + self:count_single(idx, str, false)
        end
    end

    return total
end

-- 丢物品(支持模糊匹配)装备0-8,背包9-23(兼容旧写法101-109)<br>
-- name: 要丢的道具名或位置,多种用|分割<br>
-- 如: '羽毛|棍棒|兜|龙骨','11|14|16|19|21'<br>
-- 如: '羽毛|14|11|棍棒|兜|16|2|龙骨'<br>
-- n : 要丢的数量,默认为1<br>
-- 当name为'石币'或'stone',丢石币n个<br>
-- 若此时n=-1则拾周围石币<br>
-- 当name无参时,直接返回<br>
function it:doff(name_idx, n)
    -- 统一处理n为丢物品数量（无参时默认n=1，兼容原有逻辑，石币逻辑复用）
    n = n or 1

    -- 处理石币特殊逻辑（优先于其他逻辑，保持原有功能不变）
    if name_idx == "石币" or name_idx == "stone" then
        if n > 0 then
            -- 丢n个石币（使用石币专用发包格式）
            send(20, char.x, char.y, n)
            print("已发送丢" .. n .. "个石币的请求")
        else
            -- 拾石币：从当前方向开始，依次切换0-7方向，间隔100ms
            local start_dir = char.dir -- 起始方向为角色当前方向
            local dirs = {}
            -- 生成方向序列（从start_dir开始覆盖0-7）
            for i = 0, 7 do
                table.insert(dirs, (start_dir + i) % 8)
            end
            -- 依次发送拾币请求
            print("开始拾8方向石币，依次切换方向...")
            for _, dir in ipairs(dirs) do
                send(18, char.x, char.y, dir)
                sleep(10)
            end
            print("拾石币操作完成")
        end
        return -- 处理完石币逻辑后直接返回，不执行后续代码
    end

    -- 处理name为空的特殊情况（直接返回，不执行丢弃）
    if name_idx == nil then
        print('name不可为空，丢弃操作已取消')
        return
    end

    -- 核心1: 分割name参数（支持|分割多个名字/索引）
    local name_parts = ut:split(name_idx, "|")
    -- print(name_parts)
    local target_names = {} -- 模糊匹配的道具名列表
    local target_idxs = {}  -- 精确匹配的索引列表（0-8装备，9-23背包，兼容旧写法101-109）
    for _, part in ipairs(name_parts) do
        -- 判断是索引（数字）还是道具名（字符串）
        local num_val = tonumber(part)
        if num_val then
            -- 索引合法性校验：0-8 装备 / 9-23 背包（旧写法 101-109 也兼容）
            local idx = math.floor(num_val) -- 转为整数，避免小数索引
            if (idx >= 0 and idx <= 23) or (idx >= 101 and idx <= 109) then
                table.insert(target_idxs, idx)
            else
                print("警告→索引" .. idx .. "不合法（仅支持0-8装备、9-23背包），已跳过")
            end
        else
            -- 字符串加入道具名列表，用于后续模糊匹配
            table.insert(target_names, part)
        end
    end

    -- 核心2: 收集所有匹配的物品索引（索引直接匹配+名字模糊匹配）
    local matched_indices = {}
    local added_indices = {} -- 去重标记，避免同一物品被重复处理

    -- 兼容旧写法(装备101-109) → 原生槽位(0-8); 0-23 原样
    local function to_inner(v)
        if v >= 101 and v <= 109 then return v - 101 end
        if v >= 0 and v <= 23 then return v end
        return nil
    end

    -- 第一步：处理直接指定的索引
    for _, idx in ipairs(target_idxs) do
        local inner = to_inner(idx)
        if inner and not added_indices[inner] and self[inner] then
            table.insert(matched_indices, inner)
            added_indices[inner] = true
        end
    end

    -- 第二步：处理道具名模糊匹配（背包9-23）
    for _, name in ipairs(target_names) do
        for i = self.SLOT_START, self.SLOT_END do
            local obj = self[i]
            if obj and obj.valid then
                if not added_indices[i] then
                    if ut:contains(obj.name, name) or ut:contains(obj.memo, name) then
                        table.insert(matched_indices, i)
                        added_indices[i] = true
                    end
                end
            end
        end
    end

    -- 无匹配项直接返回
    if #matched_indices == 0 then
        print("提示→未找到匹配的道具（索引/名字），无需执行丢弃操作")
        return
    end

    print("找到匹配道具索引列表：", table.concat(matched_indices, ","))

    -- 核心3：丢弃逻辑（n作为丢物品数量）
    for _, original_idx in ipairs(matched_indices) do
        -- 发包直接用内部槽位(背包9-23 / 装备0-8)
        local send_idx = to_inner(original_idx)

        if send_idx then
            local retry_count = 0
            local is_success = false
            -- 最大重试次数：物品最大堆叠数（保证能丢完指定数量，兼容n参数）
            local max_retries = self:count(self[send_idx].name, 1)
            -- 若n>0，重试次数不小于n（确保能丢够指定数量）
            local stack_count
            if send_idx <= 8 then
                max_retries = 1
                stack_count = 1
            else
                max_retries = math.min(max_retries, n)
                stack_count = self:count(self[send_idx].name, 1)
            end
            local doff_name = self[send_idx].name
            repeat
                send(19, char.x, char.y, send_idx)
                sleep(80)
                local current_item = self[send_idx]
                if not current_item.valid or (n > 0 and self:count(current_item.name, 1) <= stack_count - n) then
                    is_success = true
                else
                    retry_count = retry_count + 1
                end
                if n == 0 then break end
            until is_success or retry_count >= max_retries

            if not is_success then
                print("警告→道具:" .. doff_name ..
                    "(索引" .. original_idx ..
                    "),多次丢弃失败（目标数量："
                    .. max_retries .. ")")
            else
                print("成功→道具:" .. doff_name ..
                    "(索引" .. original_idx ..
                    "),丢弃完成（目标数量："
                    .. max_retries .. ")")
            end
        end

        -- n=0时，处理完第一个匹配项即返回（兼容原有快速丢弃逻辑）
        if n == 0 then return end
    end
end

-- 交换两个道具位置(0-8 装备, 9-23 背包, 兼容旧写法101-109)<br>
-- idx1/idx2:槽位号(0-8或9-23)<br>
-- 0>头盔,1>衣服,2>左手,3>右饰,4>左饰<br>
-- 5>腰带,6>右手,7>鞋子,8>手套<br>
function it:swap(idx1, idx2)
    -- 兼容旧写法 101-109 → 0-8; 0-23 原样
    local function to_send_idx(v)
        if v >= 101 and v <= 109 then return v - 101 end
        if v >= 0 and v <= 23 then return v end
        return nil
    end

    local send_idx1 = to_send_idx(idx1)
    local send_idx2 = to_send_idx(idx2)

    if not send_idx1 or not send_idx2 then
        error("交换失败:索引必须是0-8(装备)或9-23(背包)")
    end

    -- 发送交换协议(协议号23)
    send(23, send_idx1, send_idx2)
end

-- 使用道具(背包9-23)<br>
-- str: 若为数字(9-23)则直接用对应格子道具；<br>
-- str: 若为字符串则模糊匹配道具名/说明文<br>
-- target: 目标对象(缺省时默认为0，即自己)<br>
-- target: 为12345,则对应宠物1-5<br>
-- count: -1=使用所有匹配道具<br>
-- count: 无参或0或1,使用1个,大于1使用对应数量<br>
function it:use(str, target, count)
    -- 参数默认值:target缺省为0(自己)，count缺省为1(默认使用1个)
    target = target or 0
    count = count or 1
    if target < 0 or target > 5 then
        print(string.format("[%d]无效的目标对象,正确的值为[0-5]", target))
        return
    end
    local target_x = target
    local use_count = count
    local matched_indices = {}

    -- 1. 收集所有匹配的道具格子(关键:无论模式，均收集全量匹配格子，供跨格子取用)
    if type(str) == "number" then
        -- 数字模式:只收集指定格子(若有效)
        local slot_idx = str
        -- 兼容旧写法: 背包1-8 → 9-16 (use 只操作背包, 无歧义)
        if slot_idx >= 1 and slot_idx <= 8 then slot_idx = slot_idx + 8 end
        if slot_idx >= self.SLOT_START and slot_idx <= self.SLOT_END then
            local item_obj = self[slot_idx]
            if item_obj.valid then
                table.insert(matched_indices, slot_idx)
            else
                print("格子" .. slot_idx .. "无效或无道具")
                return
            end
        else
            print("无效的格子编号:" .. slot_idx .. "必须是9-23")
            return false
        end
    elseif type(str) == "string" then
        -- 字符串模式:收集所有匹配的格子(不提前中断，确保跨格子可用)
        for idx = self.SLOT_START, self.SLOT_END do
            local item_obj = self[idx]
            if item_obj.valid then
                if ut:contains(item_obj.name, str) or ut:contains(item_obj.memo, str) then
                    table.insert(matched_indices, idx) -- 不限制只取第一个
                end
            end
        end
    else
        print("无效的参数类型: str必须是数字(9-23)或字符串")
        return
    end

    -- 2. 使用数量处理
    if use_count == 0 then
        print("未使用道具(count=0)")
        return
    end
    if #matched_indices == 0 then
        print("未找到匹配道具:" .. tostring(str))
        return
    end

    -- 3. 核心:跨格子取用逻辑(确保count>堆叠时从下一格继续)
    local total_need = use_count == -1 and math.huge or use_count -- 总需求数量
    local total_used = 0                                          -- 全局已使用总数

    -- print(matched_indices)
    -- print(total_need)
    -- print(total_used)
    -- 遍历所有匹配格子，依次取用
    for _, idx in ipairs(matched_indices) do
        -- 若已满足需求，停止循环
        if total_used >= total_need then
            break
        end

        -- 检查当前格子道具是否存在(避免中途被消耗)
        local current_item = self[idx]
        if not current_item.valid then
            print("格子" .. idx .. "道具已消失，跳过该格子")
            goto next -- 跳过当前格子，处理下一个
        end

        local stack = current_item.stack or 1 -- 当前格子堆叠数
        local used_in_slot = 0                -- 本格子已使用数量
        -- 本格子最大可使用数量:不超过剩余需求和当前堆叠
        local max_use = math.min(total_need - total_used, stack)

        -- 循环使用本格子道具
        while used_in_slot < max_use do
            send(17, char.x, char.y, idx, target_x)
            used_in_slot = used_in_slot + 1
            total_used = total_used + 1
            print(string.format(
                "使用道具:格子%d(第%d次)，名称:%s，目标:%d | 本格剩余:%d，总已用:%d/%s",
                idx, used_in_slot, current_item.name, target_x,
                (stack - used_in_slot), total_used,
                use_count == -1 and "所有" or tostring(use_count)
            ))
            sleep(5)

            -- 二次校验:防止道具中途消失
            if not self[idx].valid then
                print("格子" .. idx .. "道具已消失，本格共使用" .. used_in_slot .. "个")
                break
            end
        end

        ::next:: -- 跳到下一个格子
    end

    -- 4. 最终结果提示
    local result = use_count == -1
        and string.format("所有匹配道具已用完，总使用:%d个", total_used)
        or string.format("使用完成，总使用:%d个(需求:%d个)", total_used, use_count)
    if total_used < total_need and use_count ~= -1 then
        result = result .. "(提示:匹配道具总量不足)"
    end
    print(result)
end

-- 移动道具: 从原位置移动到目标格子<br>
-- 槽位号: 0-8 装备, 9-23 背包(兼容旧写法101-109)<br>
-- str: 若为数字,直接为指定格子<br>
-- str: 若为字符串,模糊匹配道具名/说明文<br>
-- idx: 无参,则默认移动到第1个空格子<br>
function it:move(str, i)
    -- 兼容旧写法: 101-109 → 0-8; 0-23 原样 (0-8 装备, 9-23 背包)
    local function to_slot(v)
        if v == nil then return nil end
        if v >= 101 and v <= 109 then return v - 101 end
        if v >= 0 and v <= 23 then return v end
        return nil
    end

    local item_name, src_idx, now_name
    -- 0. 校验参数有效性
    if type(str) == "number" then
        src_idx = to_slot(str)
        if not src_idx then
            print("移动失败:原格子【" .. str .. "】，无效(必须是0-8装备或9-23背包)")
            return false
        end
        if not self[src_idx].valid then
            print("移动失败:原格子【" .. src_idx .. "】，无效(格子为空)")
            return false
        end
        item_name = self[src_idx].name
    else
        item_name = str
        src_idx = it:idx(str, 0)
        if not src_idx then
            print("移动失败:原【" .. str .. "】，无效(未找到匹配道具)")
            return false
        end
    end

    -- 1. 目标格子(缺省时自动取第一个空格子)
    local idx = to_slot(i) or it:empty()
    if not idx then return false end
    if src_idx == idx then
        print("移动失败:原格子【" .. src_idx .. "】与目标格子【" .. idx .. "】相同")
        return false
    end

    -- 2. 发送交换协议(协议号23)
    send(23, src_idx, idx)
    sleep(100)
    now_name = it[idx].name
    local src_type = (src_idx <= self.EQUIP_END) and "身上" or "背包"
    local target_type = (idx <= self.EQUIP_END) and "身上" or "背包"
    if item_name ~= now_name then
        print(string.format(
            "移动成功:【%s】从%s格子〖%d〗 → %s格子【%d】", item_name,
            src_type, src_idx, target_type, idx
        ))
    else
        print(string.format(
            "移动失败:【%s】从%s格子〖%d〗 → %s格子【%d】", item_name,
            src_type, src_idx, target_type, idx
        ))
    end
    return true
end

-- 丢石币<br>
-- n: 无参或0,则拾周边8方向的物品<br>
-- n: 大于0,则丢n个石币<br>
function it:stone(n)
    n = n or 0 -- 处理无参情况，默认n=0（拾石币）

    if n > 0 then
        -- 丢n数量的石币：调用丢石币协议
        send(20, char.x, char.y, n)
    else
        -- 拾地上的石币：按方向0-7循环发送拾币协议
        local start_dir = char.dir % 8 -- 以当前方向为起始
        -- 计算方向循环顺序（从start_dir开始，依次覆盖0-7）
        local dirs = {}
        for i = 0, 7 do
            table.insert(dirs, (start_dir + i) % 8)
        end

        -- 依次向每个方向发送拾币请求，间隔100ms
        -- print(dirs)
        for _, dir in ipairs(dirs) do
            send(18, char.x, char.y, dir)
            sleep(30) -- 每100毫秒切换一次方向
        end
    end
end

-- 是否有多个道具中的一个<br>
-- str: 为字符串,如:'羽毛|肉|药',模糊匹配道具名/说明文<br>
function it:has(str)
    if not str then return false end
    local items = ut:split(str, "|")
    for _, it in ipairs(items) do
        if self:count(it) > 0 then
            return true
        end
    end
    return false
end

-- 检查仓库中道具索引<br>
-- name,道具名称<br>
-- 返回, 道具索引,没有则返回nil
function it:idx_store(name)
    for idx = 0, 50 do
        local str = readstr(self.store.base_addr +
            idx * self.store.offset, 50)
        local memo = readstr(self.store.base_memo1 +
                idx * self.store.offset, 50) +
            readstr(self.store.base_memo2 +
                idx * self.store.offset, 50)
        if ut:contains(str, name) or
            ut:contains(memo, name)
        then
            return idx + 1
        end
    end
    return nil
end

-- 取出仓库道具<br>
-- name,道具名称<br>
-- 注意: 仓库自己打开
function it:get_item(name)
    local idx = self:idx_store(name)
    if not idx then return end
    send(67, char.x, char.y, char.dlgid, char.npcid, 0, tostring(idx))
    return true
end

-- 存取钱包石币<br>
-- n,石币数量, n>0,存入, n<0,取出<br>
-- modle,模式,1个人银行,2家族银行,缺省时默认为1，即个人
function it:bank(n, mode)
    if type(n) ~= 'number' then
        print("错误: 石币数量必须为数字")
        return
    end
    local money = char.gold
    local str = '' .. n
    mode = mode or 1
    if mode == 1 then -- 个人银行
        str = 'B|G|' .. str
        send(94, str)
    elseif mode == 2 then -- 家族银行
        str = 'B|T|' .. str
        send(94, str)
    else
        print("错误: 无效的银行模式, 1个人银行, 2家族银行")
    end
    sleep(300)
    if money ~= char.gold then
        print("操作成功,向银行" .. (n > 0 and "存入" or "取出") .. math.abs(n) .. "个石币")
    else
        print("操作失败: 石币数量未变化")
    end
end

-- 示例调用
-- it:stone(500) -- 丢500个石币
-- sleep(300)
-- send(34, 6) -- 转向
-- it:stone(500) -- 丢500个石币
-- sleep(300)
-- it:stone()    -- 拾8方向石币


-- it:doff('stone', 300) -- 丢300个石币
-- sleep(300)
-- send(34, 7) -- 转向
-- it:doff('stone', 300) -- 丢300个石币
-- sleep(300)
-- it:doff('stone')      -- 拾8方向石币

-- it:use('至渔村', 0, 3) -- 模糊匹配说明文,使用3个至渔村毛,给自己
-- it:use('回复', 1, 2) -- 模糊匹配名称,使用2个回复药给宠1
-- it:use('渔村', 0, -1) -- 模糊匹配名称,使用所有渔村毛给自己

-- it:swap(2, 14)   --交换装备2 > 背包14
-- it:swap(103, 14) --旧写法101-109也兼容(103=装备2)
-- it:swap(14, 15)  --交换道具14>15

-- it:doff('渔村羽毛', 1) --丢掉背包的所有渔村羽毛
-- it:doff('渔村羽毛') --丢掉背包的渔村羽毛1个
-- it:doff('新手棍棒', -1) --丢身上的武器

-- print("背包第1格物品名: " .. it[9].name)
-- print("背包第2格说明文: " .. it[10].memo)
-- print("背包第2格叠加数: " .. it[10].stack)
-- print("背包第12格叠加数: " .. it[12].stack)
-- print("装备5号耐久度: " .. it[5].dura)
-- print("背包第10格物品名: " .. it[10].name)
-- print("背包第15格说明文: " .. it[15].memo) -- 第15格有物品，应输出
-- print("背包第12格叠加数: " .. it[12].stack)
-- print("装备8号物品名: " .. it[8].name)
-- print("背包第11格说明文: " .. it[11].memo)
-- print("背包第14格叠加数: " .. it[14].stack)

-- print("[新手棍棒]的索引是: " .. it:idx("新手棍棒", -1))
-- print("背包是否空:")
-- print(it:is_full())
-- print("背包的空格数: " .. it:space())
-- print("新手装备共有: " .. it:count('新手', -1))
-- print("装备的棍棒共有: " .. it:count('新手棍棒', -1))
-- print("新手棍棒总共有: " .. it:count('新手棍棒'))

return it
