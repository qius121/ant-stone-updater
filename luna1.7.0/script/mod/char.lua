---@diagnostic disable: param-type-mismatch, redundant-parameter
---@show_name ch
---@project Luna-Assa
---@version 1.0.0
---@description luna模块，人物属性常量
---@author eric
---@license MIT

---@diagnostic disable: undefined-global
-- 人物所有基本属性配置
-- 访问方式char.属性名

do -- do end代码块，用于定义局部空间
    -- 1. 首先，定义所有需要的读取函数 (局部函数)
    local function read_int(addr, config)
        return readint(addr)
    end

    local function read_byte(addr, config)
        return readbyte(addr)
    end

    local function read_string(addr, config)
        -- 这里的 ch 是下面定义的局部变量
        return readstr(addr, ch.str_max_len)
    end

    -- 2. 然后，定义 ch 表 (局部变量)
    local ch = {

        base_addr = 0x462BE90,
        str_max_len = 50, -- 字符串最大长度

        -- 统一配置属性：偏移量、读取函数、特殊处理函数
        keys = {
            -- 整数属性（偏移量相对于 base_addr）
            id = { offset = 0, read = read_int },
            dir = {
                offset = 4,
                read = read_int,
                special = function(val)
                    -- 原值 + 5 再对 8 取余
                    return (val + 5) % 8
                end
            },
            hp = { offset = 8, read = read_int },
            max_hp = { offset = 12, read = read_int },
            mp = { offset = 16, read = read_int },
            max_mp = { offset = 20, read = read_int },

            -- ======================================================
            -- 新增：hpp 和 mpp 百分比属性
            -- ======================================================
            hpp = {
                -- 依赖 hp 和 max_hp，不需要 offset 或 addr
                read = function() return 0 end, -- 占位，实际值在 special 中计算
                special = function(_, char_obj)
                    -- char_obj 是当前的 ch 实例，用于获取其他属性
                    local hp = char_obj.hp
                    local max_hp = char_obj.max_hp
                    -- 避免除以零
                    if max_hp <= 0 then
                        return 0
                    end
                    -- 计算百分比并四舍五入
                    return math.floor((hp / max_hp) * 100 + 0.5)
                end
            },
            mpp = {
                -- 依赖 mp 和 max_mp，不需要 offset 或 addr
                read = function() return 0 end, -- 占位，实际值在 special 中计算
                special = function(_, char_obj)
                    local mp = char_obj.mp
                    local max_mp = char_obj.max_mp
                    if max_mp <= 0 then
                        return 0
                    end
                    return math.floor((mp / max_mp) * 100 + 0.5)
                end
            },
            -- ======================================================

            vit = { offset = 24, read = read_int },
            str = { offset = 28, read = read_int },
            tgh = { offset = 32, read = read_int },
            dex = { offset = 36, read = read_int },
            exp = { offset = 40, read = read_int },
            next_exp = {
                offset = 44,
                read = read_int,
                special = function(val)
                    return val > 4000000000 and -1 or val
                end
            },
            lv = { offset = 48, read = read_int },
            atk = { offset = 52, read = read_int },
            def = { offset = 56, read = read_int },
            agi = { offset = 60, read = read_int },
            charm = { offset = 64, read = read_int },
            luck = { offset = 68, read = read_int },
            earth = { offset = 72, read = read_int },
            water = { offset = 76, read = read_int },
            fire = { offset = 80, read = read_int },
            wind = { offset = 84, read = read_int },
            stone = { offset = 88, read = read_int },
            fame = { offset = 92, read = read_int },
            title = { offset = 96, read = read_string },
            dp = { offset = 100, read = read_int },

            -- 特殊地址属性（不基于 base_addr）
            name = { addr = 0x462BEF8, read = read_string },
            fname = { addr = 0x462BF09, read = read_string },
            x = { addr = 0x4581D3C, read = read_int },
            y = { addr = 0x4581D40, read = read_int },
            mapname = { addr = 0x4560228, read = read_string },
            mapid = { addr = 0x4581190, read = read_int },
            turn = { addr = 0x462E3B4, read = read_byte },
            skup = { addr = 0x45E184C, read = read_int },
            dlgid = { addr = 0x4558C34, read = read_int },
            npcid = { addr = 0x455B5AC, read = read_int },
            ride = { addr = 0x462E3D8, read = read_byte },
            battle = { addr = 0x462BF32, read = read_byte },
        },

        -- 人物精灵配置
        magic_flag_base = 0x462AC10,
        magic_slot_offset = 0x70,
        magic_inner_offset = {
            mp = 0x4,
            name = 0xE,
            memo = 0x27
        },
        -- 职业技能配置
        skill_flag_base = 0x0000000,
        skill_slot_offset = 0x00,
        skill_dp_base = 0x4630884,
        skill_name_base = 0x4630888,
        skill_inner_offset = {
            mp = 0x0,
            name = 0x0,
            memo = 0x00,
        },
    }

    -- 精灵访问器：ch.magic[索引].属性
    ch.magic = setmetatable({}, {
        __index = function(_, index)
            if type(index) ~= 'number' or index < 1 or index > 5 then
                return nil
            end
            local flag_addr = ch.magic_flag_base + (index - 1) * ch.magic_slot_offset
            local is_valid = readint(flag_addr)

            if is_valid ~= 1 then
                return {
                    idx = index,
                    flag = 0,
                    mp = 0,
                    name = '精灵无效',
                    memo = '精灵无效'
                }
            end

            local mp_addr = flag_addr + ch.magic_inner_offset.mp
            local name_addr = flag_addr + ch.magic_inner_offset.name
            local memo_addr = flag_addr + ch.magic_inner_offset.memo

            return {
                idx = index,
                flag = is_valid,
                mp = read_int(mp_addr),        -- 直接使用局部函数
                name = read_string(name_addr), -- 直接使用局部函数
                memo = read_string(memo_addr)  -- 直接使用局部函数
            }
        end,
    })

    -- 3. 最后，设置元表
    setmetatable(ch, {
        __index = function(char_obj, key_name) -- 注意：第一个参数改为 char_obj
            local key_config = ch.keys[key_name]
            if not key_config then
                print('不存在属性: ' .. key_name)
                return nil
            end
            -- 计算内存地址（派生属性不需要这一步）
            local addr
            if key_config.offset ~= nil then
                addr = ch.base_addr + key_config.offset
            elseif key_config.addr ~= nil then
                addr = key_config.addr
            else
                addr = nil -- 派生属性没有地址
            end
            -- 调用配置中指定的读取函数
            local value = key_config.read(addr, key_config)

            -- 应用特殊处理函数
            -- 新增：将 char_obj 作为第二个参数传递给 special 函数
            if key_config.special and type(key_config.special) == 'function' then
                value = key_config.special(value, char_obj)
            end
            if key_name == 'ride' or key_name == 'battle' then value = value + 1 end
            return value
        end,
        __pairs = function()
            local keyValueList = {
                { k = "id", v = '人物ID' },
                { k = "dir", v = '人物方向' },
                { k = "hp", v = '当前血量' },
                { k = "max_hp", v = '最大血量' },
                { k = "mp", v = '当前气力' },
                { k = "max_mp", v = '最大气力' },
                { k = "hpp", v = '血量百分比' },
                { k = "mpp", v = '气力百分比' },
                { k = "vit", v = '体力' },
                { k = "str", v = '腕力' },
                { k = "tgh", v = '耐力' },
                { k = "dex", v = '速度' },
                { k = "exp", v = '经验' },
                { k = "next_exp", v = '升级经验' },
                { k = "lv", v = '等级' },
                { k = "atk", v = '攻击' },
                { k = "def", v = '防御' },
                { k = "agi", v = '敏捷' },
                { k = "luck", v = '幸运' },
                { k = "charm", v = '魅力' },
                { k = "earth", v = '土属性' },
                { k = "water", v = '水属性' },
                { k = "fire", v = '火属性' },
                { k = "wind", v = '风属性' },
                { k = "stone", v = '石币' },
                { k = "fame", v = '声望' },
                { k = "dp", v = 'DP点' },
                { k = "name", v = '人物主名' },
                { k = "fname", v = '人物副名' },
                { k = "title", v = '英雄称号' },
                { k = "x", v = '人物x坐标' },
                { k = "y", v = '人物y坐标' },
                { k = "mapname", v = '地图名称' },
                { k = "mapid", v = '地图id' },
                { k = "turn", v = '转生' },
                { k = "skup", v = '升级点数' },
                { k = "dlgid", v = '对话框ID' },
                { k = "npcid", v = 'NPC ID' },
                { k = "ride", v = '骑宠索引' },
                { k = "battle", v = '战斗索引' },
            }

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

    -- 将局部的 ch 表赋值给外部的全局变量 ch
    return ch
end

-- 在外部，你可以直接访问 ch
-- print(ch.name)
-- return ch -- 如果你的环境需要返回值

-- 示例访问
-- print("精灵1名字: " .. ch.magic[1].name) -- 精灵1的主名
-- print("精灵2的mp: " .. ch.magic[2].mp) --精灵2的气力
-- print("精灵3memo: " .. ch.magic[3].memo) --精灵3有说明
-- print("精灵4的mp: " .. ch.magic[4].mp) --精灵4的气力
-- print("精灵5memo: " .. ch.magic[5].memo) --精灵5的说明
-- print("精灵3索引: " .. ch.magic[3].idx) -- 精灵3的索引

-- print("人物ID: " .. ch.id)
-- print("人物主名: " .. ch.name)
-- print("人物副名: " .. ch.fname)
-- print('英雄称号: ' .. ch.title)
-- print('人物x坐标: ' .. ch.x)
-- print('人物y坐标: ' .. ch.y)
-- print('人物方向: ' .. ch.dir)
-- print('地图名称: ' .. ch.mapname)
-- print('地图id: ' .. ch.mapid)
-- print("攻击: " .. ch.atk)
-- print("防御: " .. ch.def)
-- print("敏捷: " .. ch.agi)
-- print('体力: ' .. ch.vit)
-- print('腕力: ' .. ch.str)
-- print('耐力: ' .. ch.tgh)
-- print('速度: ' .. ch.dex)

-- print("等级: " .. ch.lv)
-- print("经验: " .. ch.exp)
-- print("升级经验: " .. ch.next_exp)
-- print("升级点数: " .. ch.skup)
-- print("当前气力: " .. ch.mp)
-- print("最大气力: " .. ch.max_mp)
-- print("当前血量: " .. ch.hp)
-- print("最大血量: " .. ch.max_hp)
-- print("幸运: " .. ch.luck)
-- print("转生: " .. ch.turn)
-- print("魅力: " .. ch.charm)
-- print('土属性: ' .. ch.earth)
-- print('水属性: ' .. ch.water)
-- print('火属性: ' .. ch.fire)
-- print('风属性: ' .. ch.wind)
-- print('石币: ' .. ch.stone)
-- print('声望: ' .. ch.fame)
-- print('DP点: ' .. ch.dp)
