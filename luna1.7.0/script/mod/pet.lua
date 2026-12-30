---@diagnostic disable: redundant-parameter, param-type-mismatch
---@show_name pt
---@project Luna-Assa
---@version 1.0.1
---@description luna模块，宠物的属性和功能函数
---@author eric
---@license MIT
--[[
    version 1.0.2
    更新1: 修复了pet:chpet函数里的一个错误
    version 1.0.1
    更新1: 修复了pet:chpet在下马时没有返回值的问题
    更新2: pt:chpet重写了逻辑,请详看源码
    更新3: 取消了pet:ride和pet:battle二个函数
    更新4: 保留了pet:ride_idx和pet:battle_idx函数
    更新5: 增加了pet[i].attr字段,用于显示宠物属性字符串
]]

---@diagnostic disable: undefined-global, undefined-field
pt = {
    id = 0x462745C,
    hp = 0x4627460,
    max_hp = 0x4627464,
    exp = 0x4627470,
    next_exp = 0x4627474,
    lv = 0x4627478,
    atk = 0x462747C,
    def = 0x4627480,
    agi = 0x4627484,
    loya = 0x4627488,
    earth = 0x462748C,
    water = 0x4627490,
    fire = 0x4627494,
    wind = 0x4627498,
    reb = 0x46274A0,
    name = 0x46274AC,         -- 主名基础地址
    fname = 0x46274BD,        -- 副名基础地址
    valid_addr_offset = 0x22, -- 有效性地址相对于主名地址的偏移量
    valid_value = 1,          -- 有效宠物的标识值
    OFFSET_PER_IDX = 0xB18,   -- 索引偏移量
    MAX_NAME_LENGTH = 50,     -- 最大名字长度
    ATTR_ORDER = {            -- 属性显示顺序（水→风→火→地）
        { name = "water", desc = "水" },
        { name = "wind", desc = "风" },
        { name = "fire", desc = "火" },
        { name = "earth", desc = "地" }
    },
    MAX_PET_COUNT = 5,           -- 最大宠物数量
    state = {
        ride_addr = 0x462E3D8,   -- 骑宠索引地址 (0-4 或 255)
        battle_addr = 0x462BF32, -- 战宠索引地址 (0-4 或 255)
        mail_addr = 0x462BF3E,   -- 宠邮索引地址 (0-4 或 255)
        -- 各宠物的休息/等待状态地址 (值为 0 或 1)
        status_addrs = {
            [0] = 0x462BF34, -- 宠物1
            [1] = 0x462BF36, -- 宠物2
            [2] = 0x462BF38, -- 宠物3
            [3] = 0x462BF3A, -- 宠物4
            [4] = 0x462BF3C  -- 宠物5
        }
    }
}

-- 技能属性地址
pt.skills = {
    base_addr_1_4 = 0x462B008, -- 第1只宠物技能一地址
    skill_offset = 0x6A,       -- 单只宠物内技能间的偏移量
    pet_offset_1_4 = 0x2E6,    -- 前4只宠物间的基础偏移量
    pet5 = {
        0x462BBA0, 0x462BC0A, 0x462BC74, 0x462BCDE, 0x462BD48, 0x462BDB2, 0x462BE1C
    }
}

pt.store = {
    base_addr = 0x4556740, -- 基础地址
    offset = 0x64,         -- 偏移量
    str_len = 50           -- 名字长度
}

-- 获取指定索引的宠物数据<br>
-- idx: 0-4（与核心 pet[] 一致）<br>
-- 返回一个包含宠物信息的表<br>
-- is_valid -- 有效宠物的标识值<br>
-- name -- 主名<br>
-- fname -- 副名<br>
-- idx_offset -- 索引偏移量<br>
function pt:get_pet_data(idx)
    local idx_offset = idx * self.OFFSET_PER_IDX
    local valid_base_addr = self.name + self.valid_addr_offset
    local valid_addr = valid_base_addr + idx_offset
    local name_addr = self.name + idx_offset
    local fname_addr = self.fname + idx_offset

    return {
        is_valid = peek(valid_addr, 'u8') == self.valid_value,
        name = readstr(name_addr, self.MAX_NAME_LENGTH),
        fname = readstr(fname_addr, self.MAX_NAME_LENGTH),
        idx_offset = idx_offset
    }
end

local invalid_skill_mt = {
    __index = function()
        return '宠物不存在'
    end
}

-- 创建一个元表宠物对象，通过索引访问宠物数据
setmetatable(pt, {
    __index = function(_, idx)
        if idx < 0 or idx > 4 then
            print('无效的宠物索引: ' .. tostring(idx))
            return ''
        end

        local pet_data = pt:get_pet_data(idx)
        local is_valid = pet_data.is_valid

        local pet_obj = setmetatable({}, {
            __index = function(_, key)
                -- 如果宠物无效，返回错误信息
                if key == 'valid' then return is_valid end
                if not is_valid then
                    -- 对skill特殊处理，返回一个特殊表
                    if key == "skill" then
                        return setmetatable({}, invalid_skill_mt)
                    else
                        return false
                    end
                end
                local keys =
                {
                    'state', 'skill', 'name', 'fname', 'attr',
                    'hp', 'max_hp', 'exp', 'next_exp', 'lv',
                    'atk', 'def', 'agi', 'loya', 'earth',
                    'water', 'fire', 'wind', 'reb', 'id', 'hpp',
                    'ride_idx', 'battle_idx', 'mail_idx', 'status',
                    'size', 'valid'
                }
                if not ut:contains(keys, key) then
                    print('key: ' .. key .. ' 不存在')
                    return false
                end
                -- 处理 'state' 属性的访问
                if key == "state" then
                    -- 索引即协议索引 (0-4)
                    local proto_idx = idx

                    -- 读取骑宠、战宠、宠邮的当前索引
                    local ride_pet_idx = peek(pt.state.ride_addr, 'u8')
                    local battle_pet_idx = peek(pt.state.battle_addr, 'u8')
                    local mail_pet_idx = peek(pt.state.mail_addr, 'u8')

                    -- 读取当前宠物的休息/等待状态
                    local rest_status_val = peek(pt.state.status_addrs[idx], 'u8')
                    local rest_status_str = rest_status_val == 1 and "standby" or "rest"

                    -- 判断并返回最优先的状态
                    if ride_pet_idx ~= 255 and ride_pet_idx == proto_idx then
                        return "ride"
                    elseif battle_pet_idx ~= 255 and battle_pet_idx == proto_idx then
                        return "battle"
                    elseif mail_pet_idx ~= 255 and mail_pet_idx == proto_idx then
                        return "mail"
                    else
                        return rest_status_str
                    end
                end

                -- 处理 'skill' 属性的访问
                if key == "skill" then
                    return setmetatable({}, {
                        __index = function(_, skill_idx)
                            if type(skill_idx) ~= "number" or skill_idx < 1 or skill_idx > 7 then
                                return '无效技能'
                            end

                            local skill_addr
                            if idx >= 0 and idx <= 3 then
                                skill_addr = pt.skills.base_addr_1_4
                                    + idx * pt.skills.pet_offset_1_4
                                    + (skill_idx - 1) * pt.skills.skill_offset
                            elseif idx == 4 then
                                skill_addr = pt.skills.pet5[skill_idx]
                            else
                                return '无效宠物索引'
                            end

                            return readstr(skill_addr, 50)
                        end
                    })
                end

                -- 处理 'attr' 属性的访问
                if key == "attr" then
                    local attrs = {}
                    local idx_offset = pet_data.idx_offset
                    for _, attr_info in ipairs(pt.ATTR_ORDER) do
                        local base_addr = pt[attr_info.name]
                        if base_addr then
                            local addr = base_addr + idx_offset
                            local val = readint(addr)
                            val = val / 10
                            local display_val = val == math.floor(val)
                                and tostring(math.floor(val))
                                or tostring(val)

                            if val > 0 then
                                table.insert(attrs, attr_info.desc .. display_val)
                            end
                        end
                    end
                    return table.concat(attrs, "")
                end

                -- 单处理属性地
                local attr1 = 'water|wind|fire|earth'
                if ut:contains(attr1, key) then
                    local attr_arr = {}
                    local idx_offset = pet_data.idx_offset
                    for _, attr_info in ipairs(pt.ATTR_ORDER) do
                        local base_addr = pt[attr_info.name]
                        local addr = base_addr + idx_offset
                        local val = readint(addr)
                        val = val / 10
                        local display_val = val == math.floor(val)
                            and tostring(math.floor(val))
                            or tostring(val)
                        -- 水/风/火/地
                        -- print(display_val)
                        attr_arr[attr_info.name] = tonumber(display_val)
                    end

                    -- print(attr_arr)
                    return attr_arr[key]
                end
                -- 处理 'valid' 属性的访问
                if key == "valid" then
                    return is_valid
                end
                if key == "hpp" then
                    local hpp = pt[idx].hp / pt[idx].max_hp
                    return math.floor(hpp * 100)
                end
                local base_addr = pt[key]
                if not base_addr then return '未知属性' end
                -- print(key)
                local addr = base_addr + pet_data.idx_offset

                return (key == "name" or key == "fname")
                    and readstr(addr, pt.MAX_NAME_LENGTH)
                    or readint(addr)
            end
        })
        return pet_obj
    end,
    -- 内部pairs函数
    __pairs = function()
        local keyValueList = {
            { k = "valid", v = "是否有效" },
            { k = "name", v = "宠物名称" },
            { k = "fname", v = "宠物副名" },
            { k = "id", v = "宠物ID" },
            { k = "hp", v = "宠物血量" },
            { k = "hpp", v = "血量百分比" },
            { k = "max_hp", v = "最大血量" },
            { k = "exp", v = "当前经验值" },
            { k = "next_exp", v = "升级经验值" },
            { k = "lv", v = "等级" },
            { k = "atk", v = "攻击力" },
            { k = "def", v = "防御力" },
            { k = "agi", v = "敏捷力" },
            { k = "loya", v = "忠诚度" },
            { k = "earth", v = "地属性值" },
            { k = "water", v = "水属性值" },
            { k = "fire", v = "火属性值" },
            { k = "wind", v = "风属性值" },
            { k = "reb", v = "转生次数" },
            { k = "attr", v = "属性字符串,如:风7火3" },
            -- 以下是函数
            { k = "contains", v = "函数: 判断身上是否有某个宠物" },
            { k = "count", v = "函数: 获取宠物数量" },
            { k = "idx", v = "函数: 获取宠物索引" },
            { k = "ride_idx", v = "函数: 获取骑宠索引" },
            { k = "battle_idx", v = "函数: 获取战宠物索引" },
            { k = "space", v = "函数: 获取剩余宠物栏位" },
            { k = "power", v = "函数: 获取宠物战斗力" },
            { k = "doff", v = "函数: 丢掉宠物" },
            { k = "chpet", v = "函数: 切换宠物状态" },
            { k = "sell", v = "函数: 卖出宠物" },
            { k = "has", v = "函数: 判断身上是否有某个宠物" },
            -- { k = "ride", v = "函数: 获取当前骑宠索引" },
            -- { k = "battle", v = "函数: 获取当前战宠物索引" },
            { k = "mail", v = "函数: 宠邮" },
            { k = "attr", v = "函数: 获取宠物主属性,如:风" },
        }
        -- 返回一个迭代器
        local i = 0
        return function()
            i = i + 1
            local entry = keyValueList[i]
            if entry then
                return entry.k, entry.v -- k=装备索引/背包索引/函数名，v=范围/说明
            end
        end
    end,
})

-- 判断身上是否有某个宠物<br>
-- 如果无参,则判断是否有宠物<br>
-- 如果有参,则判断是否有名称包含target_name的宠物<br>
function pt:contains(target_name)
    if not target_name then return self:count() > 0 end
    return self:count(target_name) > 0
end

-- 获取宠物数量<br>
-- 如果无参,则获取当前所有宠物数量<br>
-- 如果有参,则获取名称包含target_name的宠物数量<br>
function pt:count(target_name)
    if not target_name then
        -- print('无参,返回所有宠物数量')
        return (5 - self:space())
    end
    local num = 0
    for idx = 0, self.MAX_PET_COUNT - 1 do
        local pet_data = self:get_pet_data(idx)
        if pet_data.is_valid then
            if not target_name then
                num = num + 1
            else
                if (pet_data.name and ut:contains(pet_data.name, target_name)) or
                    (pet_data.fname and ut:contains(pet_data.fname, target_name)) then
                    num = num + 1
                end
            end
        end
    end
    return num
end

-- 获取宠物索引<br>
-- 如果无参,则获取当前第1只有效的宠物索引<br>
function pt:idx(target_name)
    if not target_name then
        for idx = 0, self.MAX_PET_COUNT - 1 do
            local pet_data = self:get_pet_data(idx)
            if pet_data.is_valid then return idx end
        end
    end
    for idx = 0, self.MAX_PET_COUNT - 1 do
        local pet_data = self:get_pet_data(idx)
        if pet_data.is_valid then
            if ut:contains(pet_data.name, target_name) or
                ut:contains(pet_data.fname, target_name) then
                return idx
            end
        end
    end
    return nil
end

-- 获取骑宠索引（0-4，无则 nil）<br>
function pt:ride_idx()
    local idx = peek(0x462E3D8, 'u8')
    return idx <= 4 and idx or nil
end

-- 获取战宠物索引（0-4，无则 nil）<br>
function pt:battle_idx()
    local idx = peek(0x462BF32, 'u8')
    return idx <= 4 and idx or nil
end

-- 获取宠物空位数量
function pt:space()
    local empty_count = 0
    for idx = 0, self.MAX_PET_COUNT - 1 do
        local pet_data = self:get_pet_data(idx)
        if not pet_data.is_valid then
            empty_count = empty_count + 1
        end
    end
    return empty_count
end

-- 获取宠物战力
function pt:power(idx_or_name)
    local target_idx
    local pet_name

    if type(idx_or_name) == "string" then
        target_idx = self:idx(idx_or_name)
        if not target_idx then
            print(string.format("未找到名称包含「%s」的宠物", idx_or_name))
            return 0
        end
    else
        target_idx = idx_or_name
    end

    if type(target_idx) ~= "number" or target_idx < 0 or target_idx > self.MAX_PET_COUNT - 1 then
        print("无效的宠物索引，必须是0到" .. (self.MAX_PET_COUNT - 1) .. "之间的数字")
        return 0
    end

    local pet_data = self:get_pet_data(target_idx)
    if not pet_data.is_valid then
        print("索引" .. target_idx .. "处没有有效宠物")
        return 0
    end

    pet_name = pet_data.name
    if pet_data.fname and pet_data.fname ~= "" then
        pet_name = pet_name .. "（" .. pet_data.fname .. "）"
    end

    local idx_offset = pet_data.idx_offset
    local atk = readint(self.atk + idx_offset)
    local def = readint(self.def + idx_offset)
    local agi = readint(self.agi + idx_offset)
    local max_hp = readint(self.max_hp + idx_offset)
    local power = atk + def + agi + (max_hp / 4)
    local power_rounded = math.floor(power + 0.5)

    print(string.format(
        "找到宠物索引%d：%s，战力为%d",
        target_idx,
        pet_name,
        power_rounded
    ))

    return power_rounded
end

-- 丢宠函数（带丢出验证）<br>
-- idx_or_name: 宠物索引(0-4)或宠物名字<br>
-- 返回: 成功返回true, 失败返回false<br>
function pt:doff(idx_or_name)
    -- 验证参数不为空
    if not idx_or_name then
        print("错误: 请指定宠物索引或名字")
        return false
    end

    local petIdx = nil
    local petName = nil
    local originalName = nil -- 保存原始名字用于验证

    -- 处理数字索引(0-4)
    if type(idx_or_name) == "number" then
        if idx_or_name >= 0 and idx_or_name <= 4 then
            petIdx = idx_or_name
            -- 获取对应索引的宠物名字
            originalName = pt[petIdx].name
            petName = originalName
        else
            print("错误: 宠物索引必须在0-4之间")
            return false
        end
        -- 处理名字字符串（模糊匹配）
    elseif type(idx_or_name) == "string" then
        -- 遍历5只宠物查找匹配的名字
        for i = 0, 4 do
            local name = pt[i].name
            local fname = pt[i].fname
            if name and name ~= "" and name ~= "宠物不存在" then
                -- 使用模糊匹配检查名字
                if ut:contains(name, idx_or_name) or
                    ut:contains(fname, idx_or_name) then
                    petIdx = i
                    petName = name
                    originalName = name -- 保存原始名字
                    break
                end
            end
        end

        -- 未找到对应名字的宠物
        if not petIdx then
            print("错误: 未找到包含'" .. idx_or_name .. "'的宠物")
            return false
        end
    else
        print("错误: 参数必须是数字索引或字符串名字")
        return false
    end

    -- 检查宠物是否存在
    if not originalName or originalName == "" or originalName == "宠物不存在" then
        print("错误: 索引" .. petIdx .. "的宠物不存在")
        return false
    end

    -- 发送丢宠物协议（宠物索引 0-4）
    send(21, char.x, char.y, petIdx)

    -- 等待操作完成（根据实际情况调整延迟时间）
    sleep(300)

    -- 验证宠物是否已被丢弃
    local currentName = pt[petIdx].name
    if currentName == "宠物不存在" or currentName ~= originalName then
        print("成功丢弃宠物: " .. petName .. " (索引: " .. petIdx .. ")")
        return true
    else
        print("失败: 宠物" .. petName .. "未被丢弃")
        return false
    end
end

-- 设置宠物状态函数<br>
-- 当status为无参时<br>
-- idx: 无参: 设置第1个空闲宠为战宠<br>
-- idx: 0:取消战宠（保留参数）, 1-4:出战对应宠, -1:上马<br>
-- idx: -2:下马, -3:所有未骑乘和出战的宠全休息<br>
-- status: 传 'battle' 时 idx 按 0-4 宠物索引出战（用于出战 0 号宠）<br>
function pt:chpet(idx, status)
    local v0 = function()
        send(54, -1)
        sleep(100)
        -- print(idx)
        if not (peek(0x462BF32, 'u8') == 255) then
--            script:do_asc('chpet 0\nchpet 0')
        end
        return true
    end -- 取消战宠
    local v1 = function()
        if pt:ride_idx() ~= nil then return pt:ride_idx() end
        for i = 0, 4 do
            local obj = pt[i]
            local st = obj.state
            if obj.valid and st ~= "battle" and st ~= "ride" and st ~= "mail" then
                -- print(i)
                send(94, "R|P|" .. i)
                sleep(500)
                if pt:ride_idx() ~= nil then return pt:ride_idx() end
            end
        end
        return false
    end -- 上马
    local v2 = function()
        send(94, "R|P|-1")
        return true
    end -- 下马
    local v3 = function()
        send(114, 0)
        return true
    end -- 所有未骑乘和出战的宠全休息
    local v4 = function()
        send(54, idx)
        sleep(100)
        if pt:battle_idx() == idx then
            return idx
        else
            return false
        end
    end -- 出战对应宠
    local v5 = function()
        if pt:battle_idx() ~= nil then return pt:battle_idx() end
        for i = 0, 4 do
            local pet_data = self:get_pet_data(i)
            -- print(pet_data)
            if pet_data.is_valid then
                local st = pt[i].state
                if st == "standby" or st == "rest" then
                    send(54, i)
                    sleep(100)
                    return pt:battle_idx()
                end
            end
        end
    end --设置第1个空闲宠为战宠

    local status_arr =
    {              -- idx无参, 出战第1只空闲或休息的宠
        [0] = v0,  -- 取消战宠
        [-1] = v1, -- 上马
        [-2] = v2, -- 下马
        [-3] = v3, -- 所有未骑乘和出战的宠全休息
        [1] = v4,  -- 出战对应宠
        [2] = v4,  -- 出战对应宠
        [3] = v4,  -- 出战对应宠
        [4] = v4,  -- 出战对应宠
        standby = vst,
        battle = vba,
        rest = vre,
        mail = vma,
        ride = vri,
    }
    if not idx then return v5() end
    -- status='battle' 时按 0-4 宠物索引出战（0 号宠与“0=取消战宠”冲突时的入口）
    if status == 'battle' and type(idx) == 'number' and idx >= 0 and idx <= 4 then
        return v4()
    end
    return status_arr[idx]()
end

-- 出售宠物函数<br>
-- idx_or_name: 宠物位置索引(0-4)或主副名关键字 如: 2或'小小'<br>
-- idx_or_name: 或多个宠物名的字串,用|分隔 如:'小小|伊朵'<br>
-- idx_or_name: 或多个宠物位置的字符串,用,分隔 如:'0,2,4'<br>
-- idx_or_name: 若为空字串,则默认卖出所有宠物<br>
-- dlgid: 默认263 npcid: 默认613<br>
-- 返回值: true/false<br>
function pt:sell(idx_or_name, dlgid, npcid)
    dlgid = dlgid or 263
    npcid = npcid or 613

    -- 1. 验证参数有效性
    local petIdx = {}
    if idx_or_name == '' or idx_or_name == nil then
        for i = 0, 4 do
            if pt[i].name ~= '' then
                petIdx[#petIdx + 1] = i
            end
        end
    elseif type(idx_or_name) == "number" then
        if idx_or_name < 0 or idx_or_name > 4 then return false end
        petIdx = { idx_or_name }
    elseif type(idx_or_name) == "string" then
        -- print('卖出宠物')
        if ut:contains(idx_or_name, ',') then
            for _, idx in ipairs(ut:split(idx_or_name, ',')) do
                local n = tonumber(idx)
                if n and n >= 0 and n <= 4 then
                    petIdx[#petIdx + 1] = n
                end
            end
        elseif ut:contains(idx_or_name, '|') then
            for _, name in ipairs(ut:split(idx_or_name, '|')) do
                for i = 0, 4 do
                    if ut:contains(pt[i].name, name) or
                        ut:contains(pt[i].fname, name) then
                        petIdx[#petIdx + 1] = i
                    end
                end
            end
        else
            for i = 0, 4 do
                if ut:contains(pt[i].name, idx_or_name) or
                    ut:contains(pt[i].fname, idx_or_name) then
                    petIdx[#petIdx + 1] = i
                end
            end
        end
    end
    -- print(petIdx)
    -- 开始遍历组织str字串
    for _, idx in ipairs(petIdx) do -- 卖出宠物
        ut:rename('', idx)
        sleep(10)
        send(67, char.x, char.y, 262, npcid, 0, tostring(idx))
        send(67, char.x, char.y, dlgid, npcid, 4, "")
    end
end

-- 查询宠物函数<br>
-- name : 宠物主名或副名关键字<br>
-- 返回值: 宠物索引(0-4)或nil<br>
function pt:has(name)
    for i = 0, 4 do
        if ut:contains(pt[i].name, name) or
            ut:contains(pt[i].fname, name) then
            return i
        end
    end
    return nil
end

-- 功能: 给指定邮件索引发送带有物品附件的邮件（增强版，带状态监控）<br>
-- pet_idx : 宠物索引(0-4) mail_idx: 邮件索引 item_idx : 物品索引<br>
-- 规则: 单个数字(背包9-23, 兼容旧写法1-8)或"|"分隔字符串（如 "17|20|19"）<br>
-- 或 3-12 表示3到12,多种格式不可混用<br>
function pt:mail(pet_idx, mail_idx, item_idx)
    -- 1. 解析参数为数组
    local pet_arr, mail_arr, item_arr
    -- 处理pet_idx
    if ut:contains(pet_idx, '|') then
        pet_arr = ut:split(pet_idx, '|')
    elseif ut:contains(pet_idx, '-') then
        local arr = ut:split(pet_idx, '-')
        -- print(arr)
        local s, e = arr[1], arr[2]
        pet_arr = {}
        for i = tonumber(s), tonumber(e) do
            pet_arr[#pet_arr + 1] = i
        end
    else
        pet_arr = { pet_idx }
    end
    -- 处理mail_idx
    if ut:contains(mail_idx, '|') then
        mail_arr = ut:split(mail_idx, '|')
    elseif ut:contains(mail_idx, '-') then
        local arr = ut:split(mail_idx, '-')
        local s, e = arr[1], arr[2]
        mail_arr = {}
        for i = tonumber(s), tonumber(e) do
            mail_arr[#mail_arr + 1] = i
        end
    else
        mail_arr = { mail_idx }
    end
    -- 处理item_idx
    if ut:contains(item_idx, '|') then
        item_arr = ut:split(item_idx, '|')
    elseif ut:contains(item_idx, '-') then
        local arr = ut:split(item_idx, '-')
        local s, e = arr[1], arr[2]
        item_arr = {}
        for i = tonumber(s), tonumber(e) do
            item_arr[#item_arr + 1] = i
        end
    else
        item_arr = { item_idx }
    end

    -- 2. 验证每组参数的有效性,并转成数组
    local valid_pets, valid_items, valid_mails = {}, {}, {}
    for _, p in ipairs(pet_arr) do
        if pt[tonumber(p)].valid then -- 验证宠物有效性
            valid_pets[#valid_pets + 1] = tonumber(p)
        end
    end
    for _, it in ipairs(item_arr) do
        local n = tonumber(it)
        -- 兼容旧写法: 背包1-8 → 9-16
        if n and n >= 1 and n <= 8 then n = n + 8 end
        if n and item[n] and item[n].name ~= '' then -- 验证物品有效性
            valid_items[#valid_items + 1] = n
        end
    end
    -- 邮件表统一转成数组
    for _, m in ipairs(mail_arr) do
        valid_mails[#valid_mails + 1] = tonumber(m)
    end

    -- 3. 循环发送邮件
    local m_idx, p_idx, color = 1, 1, 0
    for _, i in ipairs(valid_items) do
        repeat
            if pt[valid_pets[p_idx]].valid then
                color = math.random(0, 10)
                send(27, valid_mails[m_idx] - 1, valid_pets[p_idx],
                    i, '你有新的宠邮..', color)
                sleep(7000)
                m_idx = m_idx + 1
                if m_idx > #valid_mails then m_idx = 1 end
                p_idx = p_idx + 1
                if p_idx > #valid_pets then p_idx = 1 end
                break
            end
            sleep(300)
            p_idx = p_idx + 1
            if p_idx > #valid_pets then p_idx = 1 end
        until item[i].name == ''
    end
end

-- 功能: 获取宠物主属性<br>
-- 返回值 '地'/'火'/'水'/'风',的字符串<br>
-- 只会是其中值最大的一种,不会是多个<br>
function pt:attr(idx)
    -- earth = 0x462748C,
    -- water = 0x4627490,
    -- fire = 0x4627494,
    -- wind = 0x4627498,
    local attr = pt[idx].attr
    -- 找出最大的一个返回
    local arr = ut:split(attr, '')
    -- print(attr)
    if #arr > 3 then
        if tonumber(arr[2]) > 4 then
            return arr[1]
        else
            return arr[3]
        end
    else
        return arr[1]
    end
end

-- 检查宠物仓库中宠物索引<br>
-- name,宠物名称<br>
-- 返回, 0-4 的仓库槽位索引,没有则返回nil
function pt:idx_store(name)
    for idx = 0, 4 do
        local pet_name = readstr(self.store.base_addr +
            idx * self.store.offset, 50)
        if ut:contains(pet_name, name) then
            return idx
        end
    end
    return nil
end

-- 取出仓库宠物<br>
-- name,宠物名称<br>
-- 注意: 仓库自己打开,下一页自己点击
function pt:get_pet(name)
    local idx = self:idx_store(name)
    if idx == nil then return end
    -- 对话框列表行号从1开始，宠物索引是0-4
    send(67, char.x, char.y, char.dlgid, char.npcid, 0, tostring(idx + 1))
    sleep(100)
    send(67, char.x, char.y, char.dlgid, char.npcid, 4, '')
    return true
end

-- 自动转换战宠<br>
-- lv 每几级转换1次<br>
-- 默认2-5号宠,无宠位会自动跳过
function pt:auto_chpet(lv)
    local function turn_pet(idx, v)
        repeat
            send(1, char.x, char.y, "gcgc")
            repeat
                sleep(10)
            until ut:ifnormal()
        until pt[idx].lv >= v
    end
    local i, lvl = 0, lv
    repeat
        i = i + 1
        if pt[i].valid and pt[i].lv < lvl then
            pt:chpet(i)
            turn_pet(i, lvl)
        end
        if i == 4 then
            i = 0
            lvl = lvl + lv --每几级转换一轮战宠2-5（索引1-4）
        end
    until false
end

-- print(pt[0].state)   -- 宠物1 状态（索引0）
-- print(pt[1].state)   -- 宠物2 状态
-- print(pt[2].state)   -- 宠物3 状态
-- print(pt[3].state)   -- 宠物4 状态
-- print(pt[4].state)   -- 宠物5 状态
-- print(pt:ride_idx())   -- 当前骑宠索引(0-4, nil=未骑)
-- print(pt:mail())       -- 当前宠邮索引
-- print(pt:battle_idx()) -- 当前战宠索引(0-4, nil=无)

-- send(54, 3)        --出战0-4号宠,可以
-- send(94, "R|P|0")  --上马,可以
-- sleep(300)
-- send(94, "R|P|-1") --下马,可以

--  0x462E3D8   骑宠索引 字节 0-4 无则为255
--  0x462BF32   战宠索引 字节 0-4 无则为255
--  0x462BF34   宠1 战斗或等待 值为1,休息为0
--  0x462BF36   宠2 战斗或等待 值为1,休息为0
--  0x462BF38   宠3 战斗或等待 值为1,休息为0
--  0x462BF3A   宠4 战斗或等待 值为1,休息为0
--  0x462BF3C   宠5 战斗或等待 值为1,休息为0
--  0x462BF3E   宠邮索引 字节 0-4 无则为255

-- 使用示例
-- pt:doff(0)
-- pt:doff("小小")
-- pt:doff(5)       -- 越界应失败
-- pt:doff('伊朵')
-- pt:doff("未知宠物")


-- print(pt[0].skill[1]) -- 打印宠物1的第1个技能
-- print(pt[1].skill[4]) -- 打印宠物2的第4个技能
-- print(pt[2].skill[3]) -- 打印宠物3的第3个技能
-- print(pt[3].skill[7]) -- 打印宠物4的第7个技能
-- print(pt[4].skill[5]) -- 打印宠物5的第5个技能
-- print(pt[4].skill[6]) -- 打印宠物5的第6个技能
-- print(pt[1].skill[2]) -- 打印宠物2的第2个技能

-- print("宠物1主名: " .. pt[0].name)
-- print("宠物1ID: " .. pt[0].id)
-- print("宠物1当前血量: " .. pt[0].hp)
-- print("宠物1等级: " .. pt[0].lv)
-- print("宠物1属性: " .. (pt[0].attr))

-- print("宠物2副名: " .. pt[1].fname)
-- print("宠物2攻击力: " .. pt[1].atk)
-- print("宠物2最大血量: " .. pt[1].max_hp)
-- print("宠物2转生次数: " .. pt[1].reb)
-- print("宠物2属性: " .. (pt[1].attr))

-- print("宠物3经验: " .. pt[2].exp)
-- print("宠物3忠诚度: " .. pt[2].loya)

-- print("宠物4等级: " .. pt[3].lv)
-- print("宠物4防御力: " .. pt[3].def)
-- print("宠物4水属性: " .. pt[3].water)

-- print("宠物5敏捷力: " .. pt[4].agi)
-- print("宠物5升级经验: " .. pt[4].next_exp)
-- print("宠物5水属性: " .. pt[4].water)

-- print("宠物的数量: " .. pt:count())
-- print("[棕雷]模糊副名: " .. pt:has("棕雷"))
-- print("[布洛多斯]模糊主名: " .. pt:has("布洛"))
-- print("[帖拉所伊朵]的索引是: " .. pt:idx("伊朵"))

return pt
