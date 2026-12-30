---@diagnostic disable: undefined-field, redefined-local, redundant-parameter, duplicate-set-field
---@diagnostic disable: param-type-mismatch, undefined-global, lowercase-global
---@diagnostic disable: need-check-nil
ut = {} -- 工具类
ut.UNIT_VER = '2026-12-07d' -- 加载版本标记: cout(ut.UNIT_VER) 可确认 mod 是否已重新加载

setmetatable(ut, {
    __pairs = function()
        local keyValueList = {
            { k = 'buy', v = '01 函数: 购买物品' },
            { k = 'move', v = '02 函数: 移动' },
            { k = 'cls', v = '03 函数: 清屏' },
            { k = 'chmap', v = '04 函数: 等待切换地图' },
            { k = 'cook', v = '05 函数: 烹饪' },
            { k = 'make', v = '06 函数: 制作' },
            { k = 'find_pskill', v = '07 函数: 寻找宠物技能' },
            { k = 'f', v = '08 函数: f-string' },
            { k = 'skup', v = '09 函数: 加点' },
            { k = 'rename', v = '10 函数: 改名' },
            { k = 'contains', v = '11 函数: 判断是否包含' },
            { k = 'task_log', v = '12 函数: 任务日志' },
            { k = 'add_hp', v = '13 函数: 加血' },
            { k = 'puton', v = '14 函数: 穿脱宠装' },
            { k = 'find', v = '15 函数: 字串截取' },
            { k = 'split', v = '16 函数: 分割字符串' },
            { k = 'split_name', v = '17 函数: 名称转槽位数组' },
            { k = 'get_nums', v = '18 函数: 提取字符串中的数字组(含小数)' },
            { k = 'get_idx', v = '19 函数: 查找背包槽位' },
            { k = 'unit', v = '20 函数: 单位查找' },
            { k = 'menu', v = '21 函数: 菜单' },
            { k = 'bag', v = '22 函数: 随身背包存取' },
            { k = 'dir', v = '23 函数: 转向' },
            { k = 'btn', v = '24 函数: 按钮点击' },
            { k = 'say', v = '25 函数: 聊天说话' },
            { k = 'switch', v = '26 函数: 存储切换' },
            { k = 'logback', v = '27 函数: 回记录点' },
            { k = 'chgid', v = '28 函数: 换号登录' },
            { k = 'go_home', v = '29 函数: 回记录点并等待' },
            { k = 'has', v = '30 函数: 判断是否拥有' },
            { k = 'delay', v = '31 函数: 延迟函数' },
            { k = 'game', v = '32 函数: game值' },
            { k = 'world', v = '33 函数: world值' },
            { k = 'get_host', v = '34 函数: 读主机序号' },
            { k = 'get_sub', v = '35 函数: 读副机名' },
            { k = 'cout', v = '36 函数: 万能打印' },
            { k = 'format', v = '37 函数: 标题对齐' },
            { k = 'item_ren', v = '38 函数: 魔术笔改名' },
            { k = 'create', v = '39 函数: 建立人物' },
            { k = 'delete', v = '40 函数: 删除人物' },
            { k = 'send_rep', v = '41 函数: 查询声望' },
            { k = 'sell_item', v = '42 函数: 商店出售' },
            { k = 'put_item', v = '43 函数: 寄存随身仓' },
            { k = 'get_item', v = '44 函数: 仓库取出' },
            { k = 'waitsay', v = '45 函数: 等待对话' },
            { k = 'waitdlg', v = '46 函数: 等待对话框' },
            { k = 'waitmap', v = '47 函数: 等待地图' },
            { k = 'waititems', v = '48 函数: 等待道具' },
            { k = 'waitpets', v = '49 函数: 等待宠物' },
            { k = 'waitpos', v = '50 函数: 等待坐标' },
            { k = 'waitteam', v = '51 函数: 等待队员' },
            { k = 'waitfight', v = '52 函数: 等待战斗' },
            { k = 'waitnormal', v = '53 函数: 等待非战斗' },
            { k = 'iffight', v = '54 函数: 是否战斗中' },
            { k = 'ifnormal', v = '55 函数: 是否非战斗' },
            { k = 'ifpos', v = '56 函数: 是否在坐标' },
            { k = 'ifdlg', v = '57 函数: 是否在对话框' },
            { k = 'ifmaps', v = '58 函数: 是否在指定地图' },
            { k = 'ifsay', v = '59 函数: 是否出现对话文字' },
            { k = 'ifteam', v = '60 函数: 是否在队伍' },
            { k = 'ifpets', v = '61 函数: 是否有宠物' },
            { k = 'ifitems', v = '62 函数: 是否有道具' },
            { k = 'trade', v = '63 函数: 发起交易' },
            { k = 'accept', v = '64 函数: 接受交易' },
            { k = 'pmail', v = '65 函数: 宠邮(给名片对象寄道具)' },
            { k = 'close', v = '66 ' },
            { k = 'ver', v = '67 函数: 取版本号' },
            { k = 'ifc', v = '68 函数: 通用条件原语·谓词求值器(可调用同类if*)' },
            { k = 'wtc', v = '69 函数: 通用条件原语·轮询等待器(可调用同类wait*)' },
        }
        local i = 0
        -- 迭代器函数：每次调用返回下一个 k,v
        return function()
            i = i + 1
            local entry = keyValueList[i]
            if entry then
                return entry.k, entry.v
            end
        end
    end
})

-- 组队常量
ut.DIR_OFFSET = {
    [0] = { x = 0, y = -1, dir = 4 },  -- 上
    [1] = { x = 1, y = -1, dir = 5 },  -- 右上
    [2] = { x = 1, y = 0, dir = 6 },   -- 右
    [3] = { x = 1, y = 1, dir = 7 },   -- 右下
    [4] = { x = 0, y = 1, dir = 0 },   -- 下
    [5] = { x = -1, y = 1, dir = 1 },  -- 左下
    [6] = { x = -1, y = 0, dir = 2 },  -- 左
    [7] = { x = -1, y = -1, dir = 3 }, -- 左上
}

-- 任务常量数
ut.task_map = {
    ["成人仪式"] = { 0x55493C, 0x554A04 },
    ["猜谜3兄弟"] = { 0x554A14, 0x554ADC },
    ["猜谜3兄弟 拿蓝暴"] = { 0x554AEC, 0x554BB4 },
    ["卡卡 找4只蓝鱼"] = { 0x554BC4, 0x554C8C },
    ["托马任务"] = { 0x554C9C, 0x554D64, 0x554D74, 0x554E3C },
    ["恐龙博士 抓褐色跳狗"] = { 0x554E4C, 0x554F14 },
    ["恐龙博士 抓绿虎"] = { 0x554F24, 0x554FEC },
    ["梦德洞窟"] = { 0x554FFC, 0x5550C4 },
    ["水田迷宫"] = { 0x5550D4, 0x55519C, 0x5551AC, 0x555274 },
    ["强盗洞窟"] = { 0x555284, 0x55534C },
    ["不可思议的贝克"] = { 0x55535C, 0x555424 },
    ["汪纯青的斧头 送斧头"] = { 0x555434, 0x5554FC },
    ["汪纯青的斧头 还信"] = { 0x55550C, 0x5555D4 },
    ["暴龙之路"] = { 0x5555E4, 0x5556AC },
    ["黄金羚羊之路 拿到心性之镜"] = { 0x5556BC, 0x555784, 0x555794, 0x55585C },
    ["黄金羚羊之路 拿到守护精灵的衣服"] = { 0x55586C, 0x555934, 0x555944, 0x555A0C },
    ["黄金羚羊之路 拿到黄金羚羊"] = { 0x555A1C, 0x555AE4, 0x555AF4, 0x555B8C },
    ["伐木任务"] = { 0x555BCC, 0x555C94 },
    ["哥雅山洞窟 交不可思议的贝壳"] = { 0x555CA4, 0x555D6C },
    ["哥雅山洞窟 把花和信给小美"] = { 0x555D7C, 0x555E44 },
    ["哥雅山洞窟 回信给1楼的猪"] = { 0x555E54, 0x555F1C },
    ["龙洞任务"] = { 0x555F2C, 0x555FF4 },
    ["强沃洞窟 找到强沃"] = { 0x556004, 0x5560CC },
    ["强沃洞窟 找到吉德的女儿"] = { 0x5560DC, 0x5561A4 },
    ["强沃洞窟 把家书给吉德"] = { 0x5561B4, 0x55627C, 0x55628C, 0x556354 },
    ["梦幻洞窟 拿竖琴"] = { 0x556514, 0x5565DC },
    ["梦幻洞窟 拿帽子"] = { 0x5565EC, 0x5566B4 },
    ["梦幻洞窟 拿衣服"] = { 0x5566C4, 0x55678C },
    ["水壁洞窟"] = { 0x55679C, 0x556864 },
    ["地硫洞窟"] = { 0x556874, 0x55693C },
    ["火慎洞窟"] = { 0x55694C, 0x556A14 },
    ["风旋洞窟-2"] = { 0x556A24, 0x556AEC },
    ["红暴任务"] = { 0x556AFC, 0x556BC4 },
    ["四圣石任务 接任务"] = { 0x556BD4, 0x556C9C },
    ["四圣石任务 拿公文"] = { 0x556CAC, 0x556D74 },
    ["四圣石任务 练鲁鸟"] = { 0x556D84, 0x556E4C, 0x556E5C, 0x556F24, 0x556F34 },
    ["四圣石任务 练迪欧"] = { 0x55700C, 0x5570D4, 0x5570E4, 0x5571AC, 0x5571BC, 0x557284 },
    ["精灵王的传说 前传"] = { 0x557294, 0x55735C, 0x55736C, 0x557434 },
    ["精灵王的传说 转宠"] = { 0x557444, 0x55750C, 0x55751C, 0x5575E4 },
    ["精灵王的传说 打封印精灵王"] = { 0x5575F4, 0x5576BC, 0x5576CC, 0x557794 },
    ["精灵王的传说 打完大黑"] = { 0x55AA74, 0x55786C, 0x5587C, 0x557994 },
    ["金飞行空任务 打PC交悔过书"] = { 0x557954, 0x557A1C, 0x557A2C, 0x557AF4 },
    ["动物园任务 拿兔雪雪的铠"] = { 0x557B04, 0x557BCC, 0x557BDC },
    ["火神祭任务"] = { 0x557BDC, 0x557CA4 },
    ["海贼王的密宝"] = { 0x557CB4, 0x557D7C },
    ["海贼中遗迹"] = { 0x557DBC, 0x557E54, 0x557E64, 0x557F2C },
    ["泪之石任务"] = { 0x557F3C, 0x558004 },
    ["雷子-2"] = { 0x558014, 0x5580DC },
    ["雷子-3"] = { 0x5580EC, 0x5581B4 },
    ["雷子-4"] = { 0x5581C4, 0x55828C },
    ["宠2转-3"] = { 0x55829C, 0x558364 },
    ["潘多拉魔盒"] = { 0x558374, 0x55843C },
    ["6转领宠装"] = { 0x55844C, 0x558514 },
    ["思念故乡的贝壳"] = { 0x558524, 0x5585EC, 0x5585FC, 0x5586C4 },
    ["战斗的号角"] = { 0x5586D4, 0x55879C },
    ["枕戈待旦1"] = { 0x5587AC, 0x558874 },
    ["枕戈待旦2"] = { 0x558884, 0x55894C },
}

-- 商店常量数
ut.shop = {
    name_addr = 0x4557AB0, -- 商店基础地址
    memo_addr = 0x4557ACD, -- 商品说明地址
    offset = 0x8C,         -- 偏移量
}

-- 队伍常量
ut.team = {
    BASE_FLAG = 0x46308F0, -- 队伍标志位基准地址
    FLAG_OFFSET = 0x30,    -- 标志位偏移量
    BASE_ADDR = 0x4630908, -- 名字基础地址
    BASE_OFFSET = 0x30,    -- 队员地址偏移量
    STR_MAX_LENGTH = 30    -- 名字最大长度
}

-- 聊天常量
ut.chat = {
    -- base_addr = 0x400000 + 0x144D88, -- 聊天缓存区
    -- offset = 268,                    -- 条目偏移量
    base_addr = 0x5676FD,            -- 聊天缓存区
    offset = 0x110,                  -- 条目偏移量
    max_len = 100,                   -- 读取字符串的最大长度
    size_addr = 0x400000 + 0x14A4F8, -- 聊天大小地址（保留常量信息）
    max_lines = 20
}

-- 对话框常量
ut.dialog = {
    base_addr = 0x5676FD,        -- 对话框内容基础地址
    base_offset = 0x110,         -- 偏移量
    str_max_length = 50,         -- 字符串最大长度
    has_dialog_addr = 0x5676AC,  -- 判断是否有对话框的地址
    max_index = 50,              -- 最大索引上限
    dialog_id_addr = 0x4558C34,  -- 对话框ID地址
    dialog_npc_addr = 0x455B5AC, -- 对话框NPC地址
    dialog_btn_addr = 0x455EF94  -- 对话框按钮地址
}

-- 精灵系统常量
ut.magic = {
    -- 配置参数（与item/pet的配置格式一致）
    cfg = {
        base = 0x462AC10, -- 第1个精灵标志位基准地址
        step = 0x70,      -- 精灵间偏移量（同item/pet的step）
        offset = {
            flag = 0x0,   -- 标志位偏移（自身地址）
            mp = 0x4,     -- MP用量偏移（标志位+0x4）
            name = 0xE,   -- 名字偏移（标志位+0xE）
            memo = 0x27,  -- 说明文偏移（标志位+0x27）
        },
        max_idx = 4,      -- 最大精灵数量（0-4）
        str_len = 50      -- 字符串长度（同item/pet）
    }
}

-- 宠装地址常量
ut.equip = {
    addresses = {
        [601] = { flag = 0x46280C8, name = 0x46280D2, memo = 0x4628110 }, -- 头套
        [602] = { flag = 0x462824C, name = 0x4628256, memo = 0x4628284 }, -- 翅膀
        [603] = { flag = 0x46283D0, name = 0x46283DA, memo = 0x4628408 }, -- 牙套
        [604] = { flag = 0x4628554, name = 0x462855E, memo = 0x462858C }, -- 胸甲
        [605] = { flag = 0x46286D8, name = 0x46286E2, memo = 0x4628710 }, -- 背甲
        [606] = { flag = 0x462885C, name = 0x4628866, memo = 0x4628894 }, -- 爪套
        [607] = { flag = 0x46289E0, name = 0x46289EA, memo = 0x4628A18 }  -- 脚防
    },
    min_id = 601,
    max_id = 607,
    valid_props = { flag = true, name = true, memo = true }
}

-- 宠物技能常量
ut.petskill = {
    cfg = {
        base_1_4 = 0x462B008, -- 前4只宠物第1技能基准地址
        skill_step = 0x6A,    -- 单只宠物内技能偏移
        pet_step_1_4 = 0x2E6, -- 前4只宠物间偏移
        pet5 = {              -- 第5只宠物7个技能地址（索引1-7对应技能1-7）
            0x462BBA0, 0x462BC0A, 0x462BC74,
            0x462BCDE, 0x462BD48, 0x462BDB2, 0x462BE1C
        },
        max_pet = 5,   -- 宠物索引范围1-5
        max_skill = 7, -- 技能索引范围1-7
        str_len = 50   -- 技能名称长度
        -- 移除技能标志位偏移，暂时不依赖标志位判断
    }
}

-- 元表逻辑(队伍信息)
setmetatable(ut.team, {
    __index = function(t, i)
        -- 1. 校验索引合法性
        if i == "size" then
            local count = 0
            for i = 1, 5 do
                if peek(t.BASE_FLAG + (i - 1) * t.FLAG_OFFSET, 'u8') == 1 then
                    count = count + 1
                end
            end
            return count
        end
        if type(i) ~= "number" or i < 1 or i > 5 or i ~= math.floor(i) then
            print("无效队员索引: " .. tostring(i))
            return nil
        end

        -- 2. 计算当前队员的基础地址（提前计算，供后续属性使用）
        local index = i - 1 -- 偏移计算用（0-4）
        local flag_addr = t.BASE_FLAG + index * t.FLAG_OFFSET
        local name_addr = t.BASE_ADDR + index * t.BASE_OFFSET
        -- local flag = peek(flag_addr, 'u8')
        -- if flag == 0 then return '' end -- 无效队员索引
        -- 3. 定义队员对象（通过元表延迟读取属性，避免无效内存访问）
        local member = {}
        setmetatable(member, {
            __index = function(m, key)
                -- 根据 key 返回不同属性（flag、name 等）
                if key == "valid" then
                    -- 读取标志位
                    return readint(flag_addr) == 1
                end
                local flag = readint(flag_addr)
                if flag == 0 then return "" end
                if key == 'unit_id' then
                    return readint(flag_addr + 0x4) or ""
                elseif key == 'lv' then
                    return readint(flag_addr + 0x8) or ""
                elseif key == 'max_hp' then
                    return readint(flag_addr + 0xC) or ""
                elseif key == 'hp' then
                    return readint(flag_addr + 0x10) or ""
                elseif key == 'mp' then
                    return readint(flag_addr + 0x14) or ""
                elseif key == 'x' then
                    local num = readint(t.BASE_ADDR + index * t.BASE_OFFSET + 0x14) + 0xB0
                    return readint(num) or ""
                elseif key == 'y' then
                    local num = readint(t.BASE_ADDR + index * t.BASE_OFFSET + 0x14) + 0xB4
                    return readint(num) or ""
                elseif key == 'size' then
                    local count = 0
                    for i = 1, 5 do
                        if ut.team[i].valid then
                            count = count + 1
                        end
                    end
                    return count
                elseif key == "name" then
                    return readstr(name_addr, t.STR_MAX_LENGTH) or ""
                elseif key == "fname" then
                    -- 先读标志位加偏移的指针指向的地址值ret_int
                    local ret_int = readint(flag_addr + 0x2C)
                    -- 指向的地址ret_int加偏移到人物副名
                    return readstr(ret_int + 0x55, t.STR_MAX_LENGTH) or ""
                else
                    print("无效的队员属性: " .. tostring(key))
                    return nil
                end
            end
        })

        return member -- team[i] 返回队员对象
    end
})

-- 元表逻辑(聊天信息)
setmetatable(ut.chat, {
    __index = function(t, n)
        -- if type(n) ~= "number" or n < 1 or n > t.max_lines then
        --     print("无效行索引")
        --     return nil
        -- end
        local start_addr = 0x544D88
        local offset     = 268
        local chat       = {}
        local chat_data = ''
        for i = 0, 19 do
            local s = readstr(start_addr + i * offset, 200)
            if s == '' then break end
            table.insert(chat, 1, s)
            chat_data = chat_data .. s
        end
        if n == 'data' then return chat_data end
        return not (n > #chat) and chat[n] or ''
    end
})

-- 元表逻辑(对话框)
setmetatable(ut.dialog, {
    -- OK       1 CANCEL   2<br>
    -- 确定     4 取消     8<br>
    -- 上一页   16 下一页   32<br>
    -- 输入框   64
    __index = function(t, key)
        -- 0. 当i为'id'时，返回对话框ID
        if key == 'valid' then return readint(t.has_dialog_addr) == 1 end
        if key == 'id' then return readint(t.dialog_id_addr) end
        if key == 'btn' then return readint(t.dialog_btn_addr) end
        if key == 'npc' then return readint(t.dialog_npc_addr) end
        if key == 'data' then
            local lines = {}
            if readint(t.has_dialog_addr) == 1 then
                for i = 1, t.max_index do
                    local s = readstr(t.base_addr + (i - 1) * t.base_offset, t.str_max_length)
                    if s ~= "" then lines[#lines + 1] = s end
                end
            end
            return table.concat(lines, "\n")
        end

        -- 2. 校验索引合法性
        if type(key) ~= "number" or key < 1 or key > t.max_index then
            return nil
        end
        -- 3. 判断是否有对话框（核心检查）
        local has_dialog = readint(t.has_dialog_addr)
        if has_dialog ~= 1 then
            return nil
        end
        -- 4. 计算地址并读取字符串
        local addr = t.base_addr + (key - 1) * t.base_offset
        local str = readstr(addr, t.str_max_length)

        -- 5. 过滤空字符串
        return str ~= "" and str or nil
    end
})

-- 元表逻辑(人物精灵)
setmetatable(ut.magic, {
    __index = function(t, idx)
        -- 1. 索引合法性校验（同item/pet的校验逻辑）
        if type(idx) ~= "number" or idx < 0 or idx > t.cfg.max_idx then
            print("无效精灵索引: " .. tostring(idx))
            return false
        end
        -- 2. 计算当前精灵的基准地址（标志位地址）
        local addr = t.cfg.base + idx * t.cfg.step

        -- 3. 读取标志位（复用item/pet的有效性判断）
        local flag = readint(addr + t.cfg.offset.flag)
        if flag ~= 1 then
            return {
                idx = "精灵无效",
                flag = 0,
                mp = "精灵无效",
                name = "精灵无效",
                memo = "精灵无效"
            }
        end

        -- 4. 读取各属性（与item/pet的属性读取逻辑一致）
        return {
            idx = idx,
            flag = flag,
            mp = readint(addr + t.cfg.offset.mp),
            name = readstr(addr + t.cfg.offset.name, t.cfg.str_len),
            memo = readstr(addr + t.cfg.offset.memo, t.cfg.str_len)
        }
    end
})

-- 元表逻辑(宠物技能)
setmetatable(ut.petskill, {
    __index = function(t, pet_idx)
        -- 1. 校验宠物索引是否有效（1-5）
        if type(pet_idx) ~= "number" or pet_idx < 1 or pet_idx > t.cfg.max_pet then
            return setmetatable({}, {
                __index = function() return { idx = "宠物不存在", name = "宠物不存在" } end
            })
        end

        -- 2. 通过pet[pet_idx].name判断宠物是否存在
        if not pet or pet[pet_idx - 1].name == "宠物不存在" then
            return setmetatable({}, {
                __index = function() return { idx = "宠物不存在", name = "宠物不存在" } end
            })
        end

        -- 3. 宠物存在：创建技能访问器（修正技能判断逻辑）
        return setmetatable({}, {
            __index = function(_, skill_idx)
                -- 技能索引无效（非1-7）
                if type(skill_idx) ~= "number" or skill_idx < 1 or skill_idx > t.cfg.max_skill then
                    return { idx = "技能不存在", name = "技能不存在" }
                end

                -- 4. 计算技能地址（适配第5只宠物）
                local name_addr
                if pet_idx <= 4 then
                    -- 前4只宠物：基准地址 + 宠物偏移 + 技能偏移
                    name_addr = t.cfg.base_1_4
                        + (pet_idx - 1) * t.cfg.pet_step_1_4
                        + (skill_idx - 1) * t.cfg.skill_step
                else
                    -- 第5只宠物：直接取配置的地址
                    name_addr = t.cfg.pet5[skill_idx]
                end

                -- 5. 仅通过地址是否有效判断技能是否存在（核心修正）
                if not name_addr or name_addr == 0 then
                    return { idx = "技能不存在", name = "技能不存在" }
                end

                -- 6. 地址有效：直接读取技能名称（不依赖标志位）
                local skill_name = readstr(name_addr, t.cfg.str_len)
                -- 若读取到空字符串，视为技能不存在（可选补充）
                if skill_name == "" then
                    return { idx = "技能不存在", name = "技能不存在" }
                end

                return {
                    idx = skill_idx,
                    name = skill_name
                }
            end
        })
    end
})

-- 元表逻辑(宠物装备)
setmetatable(ut.equip, {
    __index = function(t, key)
        if type(key) ~= "number" then
            return setmetatable({}, {
                __index = function(_, prop)
                    local keyType = type(key)
                    local keyStr = tostring(key)
                    if keyType == "string" and #keyStr > 10 then
                        keyStr = string.sub(keyStr, 1, 10) .. "..."
                    end
                    return string.format(
                        "无效索引类型: %s(值: %s), 请使用数字索引%d-%d",
                        keyType, keyStr, t.min_id, t.max_id
                    )
                end
            })
        end
        if key < t.min_id or key > t.max_id then
            return setmetatable({}, {
                __index = function()
                    return string.format("无效装备ID: %d(有效范围: %d-%d)", key, t.min_id, t.max_id)
                end
            })
        end
        local addrInfo = t.addresses[key]
        local flagValue = readint(addrInfo.flag)
        return setmetatable({}, {
            __index = function(_, prop)
                if flagValue ~= 1 then
                    return "装备不存在"
                end
                if not t.valid_props[prop] then
                    return string.format("无效属性名: %s(有效属性: flag, name, memo)", prop)
                end
                local addr = addrInfo[prop]
                if prop == "flag" then
                    return flagValue
                else
                    return readstr(addr, 50)
                end
            end
        })
    end
})

-- 加工料理共用函数(内部, cook/make 共用)
local function handle(self, skillName, name1, name2, name3, name4, name5)
    -- 检查最少两种食材
    if not name1 or not name2 then
        print("错误: 至少需要两种材料")
        return false
    end

    -- 查找具备对应技能的宠物(1-5号宠物, 1-7号技能)
    local petPos, skillLevel = self:find_pskill(skillName)
    if not petPos then
        print("错误: 没有找到具备" .. skillName .. "技能的宠物")
        return false
    end

    -- 收集所有材料
    local ingredients = { name1, name2, name3, name4, name5 }
    local positions = {}

    -- 处理每个材料, 转换为位置
    for _, ing in ipairs(ingredients) do
        if ing then
            local pos

            -- 如果是数字, 直接使用(原生槽位 9-23)
            if type(ing) == "number" then
                -- 兼容旧写法: 背包1-8 → 9-16
                if ing >= 1 and ing <= 8 then ing = ing + 8 end
                -- 验证位置有效性
                if ing >= 9 and ing <= 23 then
                    local itemName = item[ing].name
                    if itemName and itemName ~= "" then
                        pos = ing
                    else
                        print("错误: 位置" .. ing .. "的物品无效")
                        return false
                    end
                else
                    print("错误: 材料位置必须在9-23之间")
                    return false
                end
                -- 如果是字符串, 通过物品名获取位置
            elseif type(ing) == "string" then
                pos = it:idx(ing) -- 从第一个匹配项获取位置
                if not pos then
                    print("错误: 材料不存在于背包中 - " .. ing)
                    return false
                end
            else
                print("错误: 材料格式不正确(" .. tostring(ing) .. ")")
                return false
            end

            table.insert(positions, pos)
        end
    end

    -- 检查有效材料数量
    if #positions < 2 then
        print("错误: 有效材料不足两种")
        return false
    end

    -- 组织位置字符串, 用|分隔
    local posStr = table.concat(positions, "|")

    -- 发送协议(加工和料理使用相同封包)
    send(58, petPos, skillLevel, 0, posStr)

    sleep(500)
    print(string.format(
        "%s成功: 宠物%d(技能%d), 材料位置 - %s",
        skillName, petPos + 1, skillLevel + 1, posStr
    ))
    return true
end

-- =====================================================================
-- 交易协议辅助(内部, 供 62 trade / 63 accept 使用; 2026-12-05, 纯 Lua)
--   发起方 ut:trade(name, items, pets, gold, time)
--   接受方 ut:accept(name, items, pets, gold, time)
--   name : 对方名字, 模糊匹配(子串包含), name 和 fname 都试, 只认当前图玩家
--   items: 物品槽位 9-23, 支持 数字 / '9,10' / '9|10' / {9,10} / 名字 / 'all'
--   pets : 宠物槽位 0-4,  支持 数字 / '0,2' / {0,2} / 名字 / 'all'
--   gold : 石币数, 'all' = 全部; 0 或 nil 不放
--   time : 总超时(毫秒), 默认 15000
--   返回 true/false
--
--   依据: SaSH-master/SaSH/net/tcpserver.cpp (tradeStart / tradeAppend* /
--   tradeComfirm / tradeComplete) 与 WGCODE源码/gmsv/char/trade.c (CHAR_Trade)。
--   91=TD_SEND, 92=TD_RECV, 包体 | 分隔:
--     D|D                              发起(找前方一格玩家)
--     T|<fd>|<name>|I|1|<slot>        放物品(slot 9-23)
--     T|<fd>|<name>|G|3|<gold>       放石币
--     T|<fd>|<name>|P|3|<pet>|...    放宠物(pet 0-4)
--     T|<fd>|<name>|C|confirm        确认
--     T|<fd>|<name>|K|<我方>|<对方>  触发交换
--     W|<fd>|<name>                  取消/关闭
--   收包 92 号 C|<fd>|<name>|1 给双方, 是 oppfd/oppname 的唯一来源。
--   全程发包, 不碰 assa 控件: 交易开关走 48 号包 FS 位掩码(只发 32=交易位,
--   不发 48, 否则 48=32+16 会顺带打开 16=名片位), 交易动作走 91 号包,
--   读侧只用 rcvbag 抓 92 号短包; 不点原生交易窗按钮。
--   前提: 非战斗/非组队/非摆摊; 接受方预先站到发起方旁边(相邻一格) ——
--   服务端只检查发起方前方一格, 不检查接受方朝向。
--   双开请先启动接受方(ut:accept 待命), 再启动发起方(ut:trade)。
-- =====================================================================
ut.trade_cfg = {
    PKT      = 91,
    RECV     = 92,
    ITEM_MIN = 9, ITEM_MAX = 23,   -- 0-8 是装备, 不可交易
    PET_MIN  = 0, PET_MAX  = 4,
}

local TR = ut.trade_cfg

-- 按 | 切字段, 保留空字段(P 包里连续 || 不能丢)
local function tr_fields(s)
    local r = {}
    if type(s) ~= 'string' then return r end
    for v in string.gmatch(s .. '|', '([^|]*)|') do r[#r + 1] = v end
    return r
end

-- rcvbag 的 text 形如 '92;C|240|名字|1;15;' -> 取出包体 'C|240|名字|1'
local function tr_body(text)
    if type(text) ~= 'string' then return nil end
    local b = string.match(text, '^%d+;([^;]*);')
    if b then return b end
    local p = string.find(text, ';', 1, true)
    if p then
        local rest = string.sub(text, p + 1)
        local q = string.find(rest, ';', 1, true)
        return q and string.sub(rest, 1, q - 1) or rest
    end
    return text
end

-- 开一个只读的抓包窗口: 原来没抓就临时 resume(用完 pause 还原), 原来在抓则不动它
local function tr_bag_open(role)
    if type(rcvbag) ~= 'table' then return nil, 0, nil end
    local was = false
    pcall(function() was = rcvbag:paused() end)
    -- 接受方兜底: 双开时发起方可能先跑, C 包已到达; resume 会清空环,
    -- 所以先把最近几条里已经存在的 C|...|1 抢救出来(只接受方用)
    local pre = nil
    if role == 'take' then
        for i = 1, math.min(rcvbag.n or 0, 10) do
            local e = rcvbag:at(i)
            if type(e) == 'table' and e.op == TR.RECV then
                local f = tr_fields(tr_body(e.text))
                if f[1] == 'C' and f[4] == '1' and f[2] and f[3] then
                    pre = { fd = f[2], name = f[3] }
                    break
                end
            end
        end
    end
    local base = 0
    if was then
        -- resume 会清空环且序号归零, 之后的新包 seq 从 1 起, 基准固定 0
        pcall(function() rcvbag:resume() end)
    else
        -- 用户自己正在抓包: 不动他的窗口, 只认本次调用之后的新包
        local e = rcvbag:at(1)
        base = (type(e) == 'table' and e.seq) or 0
    end
    local cleanup = function()
        if was then pcall(function() rcvbag:pause() end) end
    end
    return cleanup, base, pre
end

-- 只看本次调用之后的新包(seq > base), 且只认 92 号
local function tr_bag_scan(base, pred)
    if type(rcvbag) ~= 'table' then return nil end
    for i = 1, (rcvbag.n or 0) do
        local e = rcvbag:at(i)
        if type(e) == 'table' and e.op == TR.RECV and (e.seq or 0) > base then
            local r = pred(tr_fields(tr_body(e.text)))
            if r then return r end
        end
    end
    return nil
end

-- 槽位参数解析: 数字 / '9,10' / '9|10' / {9,10} / 物品名 / 宠名 / 'all'
local function tr_slots(v, lo, hi, kind)
    local out, seen = {}, {}
    local function add(n)
        n = tonumber(n)
        if n and n == math.floor(n) and n >= lo and n <= hi and not seen[n] then
            seen[n] = true
            out[#out + 1] = n
        end
    end
    if v == nil then return out end
    if type(v) == 'number' then
        add(v)
    elseif type(v) == 'table' then
        for _, x in ipairs(v) do add(x) end
    elseif type(v) == 'string' then
        local s = v:gsub('^%s*(.-)%s*$', '%1')
        if s == 'all' or s == 'ALL' or s == '*' then
            for n = lo, hi do add(n) end
        else
            -- Lua 5.4 泛型 for 的控制变量是隐式 const, 不能重新赋值;
            -- 用 raw 接原串, 另建局部 w 存去空格后的值。
            for raw in string.gmatch(s, '[^,|;]+') do
                local w = raw:gsub('^%s*(.-)%s*$', '%1')
                local n = tonumber(w)
                if n then
                    add(n)
                elseif kind == 'item' then
                    local idx = ut:get_idx(w)
                    if idx then add(idx) end
                elseif kind == 'pet' and type(pet) == 'table' then
                    for p = lo, hi do
                        local q = pet[p]
                        if type(q) == 'table' and type(q.name) == 'string'
                            and string.find(q.name, w, 1, true) then add(p) end
                    end
                end
            end
        end
    end
    table.sort(out)
    return out
end

-- 8 邻格偏移, 下标即逻辑方向 0=北 1=东北 ... 7=西北 (同核心 at_dir_to)
local TR_OFF = {
    { 0, -1 }, { 1, -1 }, { 1, 0 }, { 1, 1 },
    { 0, 1 }, { -1, 1 }, { -1, 0 }, { -1, -1 },
}
local function tr_dir(fx, fy, tx, ty)
    local dx, dy = tx - fx, ty - fy
    if dx == 0 and dy == 0 then return 0 end
    if dy == 0 then return dx > 0 and 2 or 6 end
    if dx == 0 then return dy > 0 and 4 or 0 end
    if dx > 0 and dy < 0 then return 1 end
    if dx > 0 and dy > 0 then return 3 end
    if dx < 0 and dy > 0 then return 5 end
    return 7
end

-- 模糊找人: name / fname 任一包含关键字即命中, 玩家优先, 只看当前图
local function tr_find(key)
    if type(key) ~= 'string' or key == '' then return nil end
    local cm = (type(map) == 'table') and map.id or nil
    local best
    for k in pairs(unit) do
        local u = unit[k]
        if type(u) == 'table' and u.x and u.y then
            local hit = (type(u.name) == 'string' and u.name ~= ''
                         and string.find(u.name, key, 1, true))
                     or (type(u.fname) == 'string' and u.fname ~= ''
                         and string.find(u.fname, key, 1, true))
            if hit and (cm == nil or u.mapid == nil or u.mapid == 0 or u.mapid == cm) then
                if u.type == 1 then return u end
                if not best then best = u end
            end
        end
    end
    return best
end

-- 走到对方相邻可走格 -> 发 1 号包 W2 转向对方(服务端靠朝向找前方一格)
local function tr_stand(u, deadline)
    for _, o in ipairs(TR_OFF) do
        local x, y = u.x + o[1], u.y + o[2]
        local ok = (path.ispass(x, y) == 'pass')
        if ok then
            local wok = path.walk(x, y)
            if not wok then ok = false end
            if ok then
                local t = timer()
                while (char.x ~= x or char.y ~= y) and t.ms < 20000 do sleep(50) end
                if char.x ~= x or char.y ~= y then ok = false end
            end
        end
        if ok then
            local d = tr_dir(char.x, char.y, u.x, u.y)
            send(1, char.x, char.y, string.char(string.byte('A') + d))
            sleep(300)
            return true
        end
        if deadline and deadline() then return false end
    end
    return false
end

-- 【已废弃】K 包清单(15×I / 5×P / G)曾被拼在 K 后面; 2026-12-05 按用户
-- sash 老脚本实测确认: 后面那些【全部可以不要】, 只要 'T|fd|name|K|I|-1|' 前缀。
-- 保留这条说明, 免得以后又照 assa 原生抓包把清单拼回来。

-- P 包: 字段 7-13 七个技能名(留空), 14 宠名, 15 自由名
local function tr_pet_cmd(fd, oname, p)
    local f = { 'T', fd, oname, 'P', '3', tostring(p) }
    for _ = 1, 7 do f[#f + 1] = '' end
    local nm = ''
    if type(pet) == 'table' and type(pet[p]) == 'table' and type(pet[p].name) == 'string' then
        nm = pet[p].name
    end
    f[#f + 1] = nm
    f[#f + 1] = ''
    return table.concat(f, '|')
end

-- 交易开关: 用户抓包定案 (2026-12-05 23:37 更正 22:40 旧值)
--   #48: 32;32 = 只开交易      ← 本函数用这个 (32 = 交易位)
--   #48: 48;48 = 交易 + 名片  ← 旧值, 48 = 32 + 16, 16 = 名片位,
--                                会把名片一起打开(用户 23:35 反馈的问题)
-- 48 号包是绝对位掩码, 发什么就是什么: 发 32 只置交易位、不带名片位,
-- 也不保留其它开关(顺带把之前误开的名片关掉)。用户明确「只开交易, 其它的不用管」。
-- 不用读 char.etc 算位、不做 flg+N 累加 —— 那正是早先把名片带上的原因。
-- 服务端 WGCODE callfromcli.c:1994 lssproto_FS_recv 把 flg 逐位 CHAR_setFlg 后
-- 原样回传, 故发完回读 49 号包(FS_RECV)下发的 char.etc 即可确认。
-- 检查交易位(bit5=32): etc % 64 >= 32; 最多等 1.5s, 读不到只记日志不中断流程。
local function tr_trade_on()
    pcall(function() send(48, 32) end)
    local t = timer()
    local etc = nil
    while t.ms < 1500 do
        etc = (type(char) == 'table' and tonumber(char.etc)) or nil
        if etc and etc % 64 >= 32 then break end
        sleep(10)
    end
    local on = (etc ~= nil and etc % 64 >= 32)
    con('trade switch: ' .. (on and 'ON' or 'UNCONFIRMED') .. ' etc=' .. tostring(etc))
    return on
end

local function tr_run(role, name, items, pets, gold, time)
    -- accept 是待命循环: 默认等 5 分钟; time=0 表示一直等。
    -- trade 默认 15 秒(D|D 后服务端应立即回 C 包)。
    if time == nil then time = (role == 'take') and 300000 or 15000 end
    local wait_ms = (time == 0) and 86400000 or time
    local t0 = timer()
    local tr_base = 0
    -- 每步等待独立计时: 待命时间不吃掉后面"放东西/等确认"的预算
    local function wait_for(pred, ms, hint)
        local tw, last = timer(), 0
        local lim = ms or wait_ms
        while tw.ms < lim do
            local r = tr_bag_scan(tr_base, pred)
            if r then return r end
            if hint and tw.ms - last >= 10000 then
                last = tw.ms
                con(hint .. ' 已等待 ' .. tostring(math.floor(tw.ms / 1000)) .. 's')
            end
            sleep(10)
        end
        return nil
    end

    local iSlots = tr_slots(items, TR.ITEM_MIN, TR.ITEM_MAX, 'item')
    local pSlots = tr_slots(pets, TR.PET_MIN, TR.PET_MAX, 'pet')
    local g = 0
    if gold == 'all' or gold == 'ALL' then
        g = (type(char) == 'table' and char.gold) or 0
    else
        g = tonumber(gold) or 0
    end
    if g < 0 then g = 0 end

    -- 发起方是主动去找接受方交易的, 不用动自己的开关; 只有接受方需要开
    -- (用户 23:40/23:41 定案, 服务端只检查被交易方)。32 只开交易, 不带 16=名片位。
    if role == 'take' then tr_trade_on() end
    if role == 'take' then
        con('ut:accept 待命: 等待 ' .. tostring(name) .. ' 发起交易 ('
            .. ((time == 0) and '不限时' or ('最长 ' .. tostring(time) .. 'ms')) .. ')')
    end

    local cleanup, pre
    cleanup, tr_base, pre = tr_bag_open(role)
    if not cleanup then
        con('trade failed: rcvbag 不可用')
        return false
    end

    local fd, oname
    local function fail(why)
        if fd then pcall(function() send(TR.PKT, 'W|' .. fd .. '|' .. (oname or '')) end) end
        pcall(cleanup)
        con('trade failed: ' .. why)
        return false
    end

    -- 发起方: 模糊找人 -> 走到相邻格 -> 转向 -> D|D
    if role == 'give' then
        local u = tr_find(name)
        if not u then return fail('找不到玩家 ' .. tostring(name)) end
        if not tr_stand(u, function() return t0.ms >= 30000 end) then
            return fail('走不到对方旁边')
        end
        send(TR.PKT, 'D|D')
    end

    -- 等 92 号 C|<fd>|<name>|1 (双方都会收到, 这是 oppfd/oppname 唯一来源)
    -- 少数服务端先给 C|...|2 要接受方同意, 顺手回一个 C|...|1
    local agreed = false
    local r = pre or wait_for(function(f)
        if f[1] == 'C' and f[2] and f[3] then
            if f[4] == '2' and not agreed then
                agreed = true
                send(TR.PKT, 'C|' .. f[2] .. '|' .. f[3] .. '|1')
                return nil
            end
            if f[4] == '1' then return { fd = f[2], name = f[3] } end
        end
        return nil
    end, wait_ms, (role == 'take') and 'ut:accept 等待交易邀请' or 'ut:trade 等待交易开启')
    if not r then
        return fail('未收到交易开启包 —— 双开请先启动接受方(ut:accept), 再启动发起方(ut:trade); 另检查双方交易开关/距离')
    end
    fd, oname = r.fd, r.name

    -- 放东西必须在确认之前: 服务端 TRADE_HandleItem/Gold/Pet 在 confirm 后直接拒收
    for _, s in ipairs(iSlots) do
        send(TR.PKT, 'T|' .. fd .. '|' .. oname .. '|I|1|' .. s)
        sleep(40)
    end
    for _, p in ipairs(pSlots) do
        send(TR.PKT, tr_pet_cmd(fd, oname, p))
        sleep(40)
    end
    if g > 0 then
        send(TR.PKT, 'T|' .. fd .. '|' .. oname .. '|G|3|' .. tostring(g))
        sleep(40)
    end

    -- ★ 放好道具/宠物/石币之后,【双方各自】发锁定包 —— give/take 都会走到这里。
    --   格式与 assa 原生一致(用户抓包确认): T|<oppfd>|<oppname>|C|confirm
    --   服务端 TRADE_ShowItem case 'c' 把本方 CONNECT_confirm 置 TRUE,
    --   并给对方回 T|<fd>|<name>|C (日志里 92;T|199|asld002|C 就是它)。
    -- 2026-12-05 23:20 用户定案: 锁定包【前后各等 100ms】。
    --   连续交易时放东西(I/P/G)与 confirm 挨得太近, 服务端还没登记完
    --   就收到锁定, 表现就是"第 1 次成功、后面都失败"(用户判断: 交易太快)。
    --   23:04 先按 300ms 加, 排除绑定宠后连测 3 次全成功, 用户收窄为 100ms。
    --   每步 wait_for 是独立计时, 这两个 sleep 不吃掉等确认的预算。
    sleep(100)
    send(TR.PKT, 'T|' .. fd .. '|' .. oname .. '|C|confirm')
    con('trade lock sent: ' .. tostring(role) .. ' -> ' .. tostring(oname))
    sleep(100)

    -- 等对方也锁定; 超时【不取消交易】—— 旧版在这里 fail() 会发 W| 把
    -- 刚锁定的交易直接关掉, 表现就是"没有自动锁定交易"。
    local ack = wait_for(function(f)
        return (f[1] == 'T' and (f[4] == 'C' or f[4] == 'A')) and true or nil
    end, 15000)
    if not ack then con('trade lock: 未收到对方锁定通知(超时), 不取消交易') end

    -- ★ 最后的确认(K 包) —— 2026-12-05 22:54 用户抓包定案:
    --     send(91, 'T|133|asld002|K|I')   就这样就能确认交易
    --   WGCODE trade.c:788 TRADE_ShowItem 先取第 5 段(index 5)判空、
    --   再用第 4 段首字符分发 case 'k'(838); 'K|I' 里的 I 只为让第 5 段存在,
    --   后面 15×I / 5×P / G 清单服务端一律不读(新版 _ITEM_PILEFORTRADE
    --   从已登记 TradeList 交换, 老脚本 lua54/自动交易.lua:56 也只发 K|I|-1|)。
    --   case 'k' 要求【双方 CONNECT_get_confirm 都为 TRUE】才 TRADE_SwapItem,
    --   先到的 K 可能赶上对方还没锁定而空转, 所以老脚本 repeat...until 循环重发。
    --   give/take 双方都循环发(服务端 842 行有"防止第二次进入"保护, 重复无害),
    --   每 200ms 一次, 直到收到 W|/A 关窗或 10s 超时; 超时【不取消交易】。
    -- 先无条件发一次(保证"各自"都发到), 再按 W|/A 关窗决定是否重发
    local kcmd = 'T|' .. fd .. '|' .. oname .. '|K|I'   -- fd/oname 来自各自收到的 C 包 = 各自的对方
    local tk, closed = timer(), false
    send(TR.PKT, kcmd)
    while tk.ms < 10000 do
        sleep(200)
        if tr_bag_scan(tr_base, function(f)
            return (f[1] == 'W' or f[1] == 'A'
                or (f[1] == 'T' and f[4] == 'A')) and true or nil
        end) then
            closed = true
            break
        end
        send(TR.PKT, kcmd)
    end
    if not closed then con('trade K: 未收到关窗包(超时), 不取消交易') end

    pcall(cleanup)
    con('trade ok: ' .. tostring(oname))
    return true
end

-- 01 从商店买东西
-- name: 商品名或idx (string|number)
-- n: 数量,默认1 (number)
-- dlgid: 对话框id (number)
-- npcid: 对应npc的id (number)
-- 返回值: 是否购买成功 (boolean)
function ut:buy(name, n, dlgid, npcid)
    if not name then return false end
    n = n or 1
    local function chk_dlg() -- 检查是否已经打开对话框
        if peek(0x5676AC, 'u8') == 0 then
            print('请先跟npc交互')
            return false
        end
        return true
    end

    local function buy_dlg() -- 检查是否打开商品列表
        dlgid = dlgid or ut.dialog.id
        npcid = npcid or ut.dialog.npc
        sleep(100)
        -- print(dlgid)
        if dlgid ~= 242 then
            print('请先打开商品购买列表')
            return false
        end
        return true
    end

    local contains = function(str, substr)
        if not str or not substr then return false end
        return string.find(str, substr, 1, true) ~= nil
    end

    if dlgid ~= 242 then
        if not chk_dlg() then return false end
        if not buy_dlg() then return false end
    end

    local buy_idx, buy_str, buy_flag = 0, '', false
    local items = it:count(name, 1)
    if type(name) == 'number' then -- 索引购买
        buy_str = name .. '\\z' .. n
        local x = char.x
        local y = char.y
        send(67, x, y, dlgid, npcid, 0, buy_str)
        buy_flag = true
    else -- 字符串购买,通过内存读取商品列表,计算索引
        repeat
            local name_addr, offset = ut.shop.name_addr, ut.shop.offset
            local memo_addr = ut.shop.memo_addr
            local item_name = readstr(name_addr + offset * buy_idx, 50)
            local item_memo = readstr(memo_addr + offset * buy_idx, 50)
            -- print(name)
            if contains(item_name, name) or
                contains(item_memo, name)
            then
                buy_str = buy_idx + 1 .. '\\z' .. n
                local x = char.x
                local y = char.y
                send(67, x, y, dlgid, npcid, 0, buy_str)
                buy_flag = true
                break
            end
            if item_name == '' then break end
            if item_memo == '' then break end
            buy_idx = buy_idx + 1
        until false
    end
    sleep(100)
    -- print(items, it:count(name, 1))
    if items + n == it:count(name, 1) then
        print('购买成功: ' .. name)
        return true
    else
        print('购买失败: ' .. name)
        print('请检查一下,背包是否已满')
        print('或者可能需要打开商品列表')
        print('或者可能根本不存在目标商品')
        return false
    end
end

-- 02 移动到指定坐标(注意:容易被障碍挡住)
-- x: 目标x坐标 (number)
-- y: 目标y坐标 (number)
-- time: 超时时间,单位毫秒,默认5000 (number)
-- 返回值: 是否到达 (boolean)
function ut:move(x, y, time)
    -- print(x .. ', ' .. y)
    time = time or 5000
    local i = 0
    repeat
        i = i + 1
        writeint(0x456024C, x)
        writeint(0x4560250, y)
        writeint(0x45829E0, 1)
        sleep(10)
        if i > time / 100 then return false end
        local xx = char.x
        local yy = char.y
    until (xx == x and yy == y)
    return true
end

-- 03 清屏
-- 返回值: 是否成功 (boolean)
function ut:cls()
    local BASE_ADDRESS           = 0x400000
    local CHAT_BUFFER_START_ADDR = BASE_ADDRESS + 0x144D88
    local CHAT_BUFFER_END_ADDR   = BASE_ADDRESS + 0x146278
    local CHAT_SIZE_ADDR         = BASE_ADDRESS + 0x14A4F8
    local BUFFER_ENTRY_SIZE      = 268

    for current_addr = CHAT_BUFFER_START_ADDR, CHAT_BUFFER_END_ADDR - 1, BUFFER_ENTRY_SIZE do
        poke(current_addr, 0x00, 'u8')
    end
    if not writeint(CHAT_SIZE_ADDR, 0) then
        print("清屏失敗")
        return false
    end
    return true
end

-- 04 等待切换地图
-- mapid: 目标地图ID (number)
-- time: 超时时间,单位毫秒,默认5000 (number)
-- 返回值: 是否切换成功 (boolean)
function ut:chmap(mapid, time)
    time = time or 5000
    local i = 0
    repeat
        i = i + 1
        sleep(100)
        if i > time / 100 then return false end
    until (char.map == mapid)
    return true
end

-- 05 料理制作(最少2种材料)
-- name1: 材料1,模糊名称/说明或位置9-23,不可为空 (string|number)
-- name2: 材料2,同上,不可为空 (string|number)
-- name3: 材料3,同上,可选 (string|number)
-- name4: 材料4,同上,可选 (string|number)
-- name5: 材料5,同上,可选 (string|number)
-- 返回值: 是否成功 (boolean)
function ut:cook(name1, name2, name3, name4, name5)
    return handle(self, "料理", name1, name2, name3, name4, name5)
end

-- 06 加工制作(最少2种材料)
-- name1: 材料1,模糊名称/说明或位置9-23,不可为空 (string|number)
-- name2: 材料2,同上,不可为空 (string|number)
-- name3: 材料3,同上,可选 (string|number)
-- name4: 材料4,同上,可选 (string|number)
-- name5: 材料5,同上,可选 (string|number)
-- 返回值: 是否成功 (boolean)
function ut:make(name1, name2, name3, name4, name5)
    return handle(self, "加工", name1, name2, name3, name4, name5)
end

-- 07 查找具备指定技能的宠物(1-5号宠,1-7号技能)
-- skillName: 技能名,模糊匹配 (string)
-- 返回值: petPos 宠物索引0-4, skillLevel 技能索引0-6;未找到返回nil (number,number)
function ut:find_pskill(skillName)
    -- 遍历1-5号宠物
    for petIndex = 1, 5 do
        -- 检查宠物是否存在
        local petName = pet[petIndex - 1].name
        if petName ~= "宠物不存在" then
            -- 遍历1-7号技能
            for skillIndex = 1, 7 do
                -- 检查该技能是否为目标技能
                local currentSkillName = ut.petskill[petIndex][skillIndex].name
                if currentSkillName and string.find(currentSkillName, skillName) then
                    -- 索引减1后返回(转为0开始的索引)
                    return petIndex - 1, skillIndex - 1
                end
            end
        end
    end
    return nil -- 未找到具备目标技能的宠物
end

-- 08 模拟 f-string 格式化
-- str: 格式化串,如 "{name}今年{age}岁" (string)
-- vars: 变量表,键为占位符名;未给则从全局取 (table)
-- 返回值: 格式化后的字符串 (string)
function ut:f(str, vars)
    vars = vars or {}
    return (str:gsub('{([^}:]*)(:?)([^}]-)}',
        function(key, colon, format)
            local value = _G[key] --先从全局表取变量值
            if value == nil then value = vars[key] end
            if value == nil then  -- 处理未定义变量
                return '{' .. key .. (colon ~= '' and
                    colon .. format or '') .. '}'
            end
            if colon ~= '' then -- 处理带格式说明符的情况
                if format == 's' then
                    return tostring(value)
                elseif format == 'd' then
                    return type(value) == 'number' and
                        string.format('%d', value) or tostring(value)
                elseif format:match('^%d+$') then
                    return type(value) == 'number' and
                        string.format('%.' .. format .. 'f', value) or
                        tostring(value)
                end
            end
            return tostring(value) -- 默认直接转换为字符串
        end))
end

-- 09 分配升级点到四属性
-- str: 体力(vit)|腕力(str)|耐力(tgh)|速度(dex) (string)
-- num: 加点数量,须为正数 (number)
-- 返回值: 是否成功 (boolean)
function ut:skup(str, num)
    -- 验证参数有效性
    if not str or not num then
        print("错误: 加点位置和数量不能为空")
        return false
    end
    if type(num) ~= "number" or num <= 0 then
        print("错误: 加点数量必须是正数")
        return false
    end

    -- 定义属性对应关系表（中文、英文缩写、封包ID）
    local attrMap = {
        ["体力"] = { id = 0, en = "vit", cn = "体力" },
        ["vit"] = { id = 0, cn = "体力", en = "vit" },
        ["腕力"] = { id = 1, en = "str", cn = "腕力" },
        ["str"] = { id = 1, cn = "腕力", en = "str" },
        ["耐力"] = { id = 2, en = "tgh", cn = "耐力" },
        ["tgh"] = { id = 2, cn = "耐力", en = "tgh" },
        ["速度"] = { id = 3, en = "dex", cn = "速度" },
        ["dex"] = { id = 3, cn = "速度", en = "dex" }
    }
    -- 查找属性信息
    local attrInfo = attrMap[str]
    if not attrInfo then
        print("错误: 无效的加点位置 - " .. str)
        print("有效位置: 体力(vit), 腕力(str), 耐力(tgh), 速度(dex)")
        return false
    end
    -- 发送加点协议（循环处理多次加点）
    repeat
        if char[attrInfo.en] >= num then break end
        send(64, attrInfo.id)
        sleep(50)                        -- 加点间隔，避免操作过快
        if char.skup == 0 then break end -- 检查是否还有升级点
    until false
    -- 输出加点结果
    print(string.format(
        "成功为%s(%s)分配了%d点属性",
        attrInfo.cn, attrInfo.en, num
    ))
    return true
end

-- 10 给人物或宠物改副名
-- name: 新名字 (string)
-- idx: 宠物索引0-4;不传为人物改名 (number)
-- 返回值: 是否成功 (boolean)
function ut:rename(name, idx)
    -- 验证名字有效性
    if not name or type(name) ~= "string" then
        print("错误: 名字不能为空字符串")
        return false
    end

    -- 无参视为人物改名
    if idx == nil then
        send(62, name)
        print("人物改名成功: " .. name)
        sleep(300)
        if char.fname == name then
            return true
        else
            print("人物改名失败")
            return false
        end
    end

    -- 验证索引有效性
    if type(idx) ~= "number" then
        print("错误: 索引必须是数字")
        return false
    end

    -- 宠物改名（0-4，协议同样使用0-4）
    if idx >= 0 and idx <= 4 then
        send(65, idx, name)
        sleep(300)
        if pet[idx].fname == name then
            print("宠物" .. idx .. "改名成功: " .. name)
            return true
        else
            print("宠物" .. idx .. "改名失败")
            return false
        end
    end

    -- 无效索引处理
    print("错误: 无效的索引 " .. idx .. "（人物不传索引，宠物请用0-4）")
    return false
end

-- 11 判断是否包含
-- a: 待检查的表或字符串 (string|table)
-- b: 待检查值;字符串支持|分隔多关键词 (string|table|any)
-- 返回值: 是否包含 (boolean)
function ut:contains(a, b)
    -- 空值防护：nil/空字符串/空表直接返回 false
    -- print(a, b)
    if a == nil or b == nil then return false end
    if type(a) == "string" and a == "" then return false end
    if type(b) == "string" and b == "" then return false end
    if type(a) == "table" and next(a) == nil then return false end
    if type(b) == "table" and next(b) == nil then return false end

    local typeA, typeB = type(a), type(b)
    -- print(typeA, typeB)
    -- 处理 a 是字符串的情况
    if typeA == "string" then
        local keywords = {}
        -- 统一将 b 转为「待匹配的关键词列表」（兼容字符串|分割、表、单个值）
        if typeB == "string" then
            -- b 是带|的多关键词，分割成列表；否则直接作为单个关键词
            if b ~= '|' and string.find(b, '|') then
                for keyword in string.gmatch(b, '[^|]+') do
                    if keyword ~= "" then -- 过滤空关键词（比如 b="a||b" 时的空值）
                        table.insert(keywords, keyword)
                    end
                end
            else
                table.insert(keywords, b)
            end
        elseif typeB == "table" then
            -- b 是表，遍历所有值作为关键词（兼容数组/哈希表）
            for _, v in ipairs(b) do
                if type(v) == "string" and v ~= "" then
                    table.insert(keywords, v)
                end
            end
        else
            -- b 是数字/布尔等非字符串/表，转为字符串匹配（可选逻辑，原函数无此处理）
            table.insert(keywords, tostring(b))
        end
        -- print(keywords)
        -- 遍历关键词，只要匹配到一个就返回 true
        for _, keyword in ipairs(keywords) do
            -- print(a, keyword)
            -- sleep(5000)
            if string.find(a, keyword, 1, true) ~= nil then
                return true
            end
        end
        return false
    end

    -- 处理 a 是表的情况
    if typeA == "table" then
        -- 统一将 b 转为「待匹配的值列表」
        local targets = {}
        if typeB == "table" then
            for _, v in ipairs(b) do
                table.insert(targets, v)
            end
        else
            table.insert(targets, b)
        end

        -- 遍历 a 的所有元素（兼容数组/哈希表），匹配到任意值返回 true
        for _, v1 in ipairs(a) do
            for _, v2 in ipairs(targets) do
                if v1 == v2 then
                    return true
                end
            end
        end
        return false
    end

    -- 非字符串/表类型，返回 false
    return false
end

-- 12 查询任务日志
-- name: 任务名称,可模糊匹配 (string)
-- 返回值: 日志文本,未开始为"未开始" (string|nil)
function ut:task_log(name)
    send(121, "dyedye") -- 日志查询
    sleep(500)
    for k, v in i(ut.task_map) do
        if ut:contains(k, name) then
            local res = readstr(v[2], 50)
            if res == '' then res = '未开始' end
            print(k .. ': ' .. res)
            return res
        end
    end
end

-- 13 自动[滋润]给人宠加血
-- time: 每次施法间隔,单位毫秒,默认100;有免气时设1-10 (number)
-- 返回值: 无
function ut:add_hp(time)
    time = time or 100
    local target, magic_idx = {}, -1
    -- 查找所有需要加血的对象,人或宠物
    if char.hp < char.max_hp then target[#target + 1] = 0 end
    for i = 1, 5 do
        local p = pet[i - 1]
        if p.valid then
            if p.hp < p.max_hp then
                target[#target + 1] = i
            end
        end
    end

    if #target == 0 then
        print('人物和宠物都是健康的,并不需要补血')
        return nil
    end

    for i = it.SLOT_START, it.SLOT_END do -- 查找可用的滋润道具
        if self:contains(item[i].memo, '滋润') then
            magic_idx = i
            break
        end
    end

    if magic_idx == -1 then -- 查找可用的滋润精灵
        for i = 0, 4 do
            if self:contains(ut.magic[i].name, "滋润") then
                magic_idx = i
            end
        end
    end

    if magic_idx == -1 then
        print("没有可用的精灵")
        return nil
    end

    -- print(target)
    -- print(magic_idx)
    --send(57, 23, 26, 0, 0)--治愈位置0,只能是自己
    --send(57, 80, 51, 2, 3)--滋润位置2,可以是人宠
    for _, idx in ipairs(target) do -- 开始循环加血
        local mp = char.mp          -- 记录加血前人物mp
        repeat                      -- 循环检查并加血
            if idx == 0 and char.hp == char.max_hp then break end
            if idx > 0 and pet[idx - 1].hp == pet[idx - 1].max_hp then break end
            send(57, char.x, char.y, magic_idx, idx)
            sleep(time)
        until char.mp < 30 and mp == char.mp -- 检查mp前后是否有变化
        if char.mp < 30 and mp == char.mp then
            print('没有可用mp了')
            return
        end --mp不再变化说明要返回了
    end
end

-- 14 宠装的穿脱
-- pet_idx: 宠物索引0-4 (number)
-- idx1: 源槽位: 宠装0-6或背包9-23 (number)
-- idx2: 目标槽位: 宠装0-6或背包9-23 (number)
-- 返回值: 是否发包成功 (boolean)
-- 说明: 背包→宠装为穿, 宠装→背包为脱
function ut:puton(pet_idx, idx1, idx2)
    if type(pet_idx) ~= "number" or
        type(idx1) ~= "number" or
        type(idx2) ~= "number"
    then
        return false
    end
    -- send(127, char.x, char.y, petidx, form_idx, toidx)
    send(127, char.x, char.y, pet_idx, idx1, idx2)
    return true
end

-- 15 字串截取(数字按1起索引,负数从结尾算;字串按子串位置当边界)
-- str: 源字符串 (string)
-- idx1: 起始位置或起始分隔子串 (number|string)
-- idx2: 结束位置或结束分隔子串 (number|string)
-- 返回值: 截取后的字符串 (string)
-- 例: ut:find("hello",2,4) -> "ell"; ut:find("a=123=b","=","=") -> "123"
function ut:find(str, idx1, idx2)
    str = tostring(str or '')
    local len = #str
    local function pos(v)
        if type(v) == 'number' then
            if v < 0 then return len + v + 1 end
            return v
        end
        local a = string.find(str, tostring(v), 1, true)
        return a
    end
    local p1, p2 = 1, len
    if idx1 ~= nil then
        local a = pos(idx1)
        if type(idx1) == 'string' then
            if not a then return '' end
            p1 = a + #tostring(idx1)
        elseif a then
            p1 = a
        end
    end
    if idx2 ~= nil then
        local b = pos(idx2)
        if type(idx2) == 'string' then
            if not b then return str end
            p2 = b - 1
        elseif b then
            p2 = b
        end
    end
    if p1 < 1 then p1 = 1 end
    if p2 > len then p2 = len end
    if p1 > p2 then return '' end
    return string.sub(str, p1, p2)
end

-- 16 分割字符串成数组
-- str: 源字符串 (string)
-- sep: 分隔符;空或nil时按字符拆分 (string)
-- 返回值: 分割后的字符串数组 (table)
function ut:split(str, sep)
    if type(str) ~= "string" or str == "" then
        return {}
    end
    local result = {}

    -- 分割符为空时，按字符拆分（保留原逻辑）
    if sep == nil or sep == "" then
        for char in string.gmatch(str, "[%z\1-\127\194-\255][\128-\191]*") do
            -- 去空格后插入
            local trimmed = char:gsub("^%s*(.-)%s*$", "%1")
            table.insert(result, trimmed)
        end
        return result
    end

    sep = tostring(sep)
    local start_idx = 1
    while true do
        local end_idx = string.find(str, sep, start_idx)
        if not end_idx then
            -- 取出最后一段 + 去空格
            local part = string.sub(str, start_idx)
            local trimmed = part:gsub("^%s*(.-)%s*$", "%1")
            table.insert(result, trimmed)
            break
        end
        -- 取出中间段 + 去空格
        local part = string.sub(str, start_idx, end_idx - 1)
        local trimmed = part:gsub("^%s*(.-)%s*$", "%1")
        table.insert(result, trimmed)

        start_idx = end_idx + #sep
    end
    return result
end

-- 17 物品名转槽位索引列表(原生槽位: 0-8装备, 9-23背包)
-- name: 物品名/说明,支持,或|分隔多个;数字按旧写法兼容 (string)
-- 返回值: 槽位索引数组 (table)
function ut:split_name(name)
    local item_list, arr = {}, {}
    if ut:has(name, ',') then
        item_list = self:split(name, ',')
    else
        item_list = self:split(name, '|')
    end
    con(item_list)
    for i = 1, #item_list do
        local n = tonumber(item_list[i])
        if n then
            -- 兼容旧写法: 背包1-8 → 9-16, 装备101-109 → 0-8
            if n >= 1 and n <= 8 then n = n + 8 end
            if n >= 101 and n <= 109 then n = n - 101 end
            if item[n] and item[n].valid then
                arr[#arr + 1] = n
            end
        else
            arr[#arr + 1] = self:get_idx(item_list[i])
        end
    end
    return arr
end
-- 18 提取字符串中的数字组(连在一起的数字合成一个,支持小数)
-- str: 源字符串 (string)
-- 返回值: 数字数组 (table), 无数字时返回空表
function ut:get_nums(str)
    if type(str) ~= "string" then
        return {}
    end
    local result = {}
    for raw in string.gmatch(str, "%d+%.?%d*") do
        local num = raw:gsub("%.+$", "")
        local n = tonumber(num)
        if n then
            result[#result + 1] = n
        end
    end
    return result
end


-- 19 获取道具在背包中的槽位索引
-- name_memo: 物品名称/说明模糊字 (string)
-- 返回值: 槽位索引,未找到返回nil (number|nil)
function ut:get_idx(name_memo)
    if not name_memo or name_memo == '' then
        return
    end
    for i = it.SLOT_START, it.SLOT_END do
        if item[i].valid then
            if self:has(item[i].name, name_memo) or
                self:has(item[i].memo, name_memo)
            then
                return i
            end
        end
    end
end

-- 20 根据模糊字查找周围单位
-- name: 单位主名/副名/ID/model,多个用|分隔,或数字ID (string|number)
-- mode: 0不打印,1打印信息,2诊断(打印char.map/map.id/unit等) (number)
-- ignore_map: 为true时忽略地图过滤 (boolean)
-- 返回值: 单位数据表或false (table|false)
-- 返回值字段: unitid,modelid,x,y,dir,level,floor,name,family,fname
-- 注: floor对应核心mapid, family对应核心fmname;字段源自核心unit[id]
function ut:unit(name, mode, ignore_map)
    mode = mode or 0
    if mode == 2 then
        local n = 0
        for _ in pairs(unit) do n = n + 1 end
        print('ut.UNIT_VER=' .. tostring(ut.UNIT_VER)
            .. ' char.map=' .. tostring(char.map)
            .. ' map.id=' .. tostring(map and map.id)
            .. ' unit.n=' .. tostring(unit.n)
            .. ' pairs=' .. tostring(n))
        if n ~= unit.n then
            print('注意: pairs(unit) 只产出 ' .. n .. ' 条, unit.n=' .. tostring(unit.n)
                .. '; 目标不在下面时, 用 unit:find(名字) 或 unit[ID] 直接验证')
        end
        for id, u in pairs(unit) do
            print('id=' .. tostring(id)
                .. ' name=' .. tostring(u.name)
                .. ' fname=' .. tostring(u.fname)
                .. ' fmname=' .. tostring(u.fmname)
                .. ' mapid=' .. tostring(u.mapid)
                .. ' model=' .. tostring(u.model)
                .. ' lv=' .. tostring(u.lv)
                .. ' x=' .. tostring(u.x) .. ' y=' .. tostring(u.y))
        end
        return false
    end
    if name == nil then
        print('name不能为nil')
        return false
    end
    local function my_print(npc)
        -- local npc = ut:unit('法术')
        if npc then
            print('主名: ' .. npc.name)
            print('方向: ' .. npc.dir)
            print('u_id: ' .. npc.unitid)
            print('m_id: ' .. npc.modelid)
            print('posX: ' .. npc.x)
            print('posY: ' .. npc.y)
            print('等级: ' .. npc.level)
            print('地图: ' .. npc.floor)
            print('副名: ' .. npc.fname)
            print('家族: ' .. npc.family)
        end
    end

    -- unit.mapid 与 map.id 同源(46C 的 g_map_id); char.map 是内存图号。
    -- 快速通道消费 46C 时不碰 Lua, map.id 可能滞后, 所以两个当前图号都接受。
    local map_id = (map and map.id) or 0
    -- 兼容 GBK/UTF-8 混用: 再试一次转码后的关键词, 正常 UTF-8 环境下这两次不会命中。
    local keys = { name }
    if type(name) == 'string' then
        if type(gbk2utf8) == 'function' then
            local v = gbk2utf8(name)
            if v ~= '' and v ~= name then keys[#keys + 1] = v end
        end
        if type(utf82gbk) == 'function' then
            local v = utf82gbk(name)
            if v ~= '' and v ~= name then keys[#keys + 1] = v end
        end
    end
    local function same_map(v)
        if ignore_map or v.id == char.id then return true end
        if map_id == 0 then return true end
        if v.mapid == nil or v.mapid == 0 or v.mapid == map_id then return true end
        if char.map ~= nil and char.map ~= 0 and v.mapid == char.map then return true end
        return false
    end
    local function make(v)
        return {
            name = v.name or '',
            unitid = v.id,
            modelid = v.model,
            x = v.x,
            y = v.y,
            dir = v.dir,
            level = v.lv,
            floor = v.mapid or char.map or map_id,
            family = v.fmname,
            fname = v.fname or '',
        }
    end
    local function done(v)
        local info = make(v)
        if mode == 1 then my_print(info) end
        return info
    end
    local fallback
    -- 1) 先用核心 unit:find（C 侧直接遍历, 不依赖 __pairs, 也不受 pairs 兼容性影响）
    if type(name) == 'string' and type(unit.find) == 'function' then
        for _, k in ipairs(keys) do
            local v = (map_id ~= 0) and unit:find(k, map_id) or nil
            if v and v.id ~= nil then
                if same_map(v) then return done(v) end
                fallback = fallback or v
            end
        end
        for _, k in ipairs(keys) do
            local v = unit:find(k)
            if v and v.id ~= nil then
                if same_map(v) then return done(v) end
                fallback = fallback or v
            end
        end
    end
    -- 2) 数字 ID 直取（model 由下面的 pairs 兜底）
    if type(name) == 'number' then
        local v = unit[name]
        if v and v.id ~= nil then
            if same_map(v) then return done(v) end
            fallback = fallback or v
        end
    end
    -- 3) 兜底: pairs(unit)（名称+副名+id+model）
    for _, v in pairs(unit) do
        if v.id ~= nil then
            local names = (v.name or '') .. (v.fname or '')
                .. tostring(v.id) .. tostring(v.model or 0)
            local hit = false
            for _, k in ipairs(keys) do
                if ut:contains(names, k) then
                    hit = true
                    break
                end
            end
            if hit then
                if same_map(v) then return done(v) end
                fallback = fallback or v
            end
        end
    end
    if fallback then
        print('当前图未找到, 跨图命中: ' .. tostring(fallback.name)
            .. ' mapid=' .. tostring(fallback.mapid)
            .. ' (map.id=' .. tostring(map_id) .. ' char.map=' .. tostring(char.map) .. ')')
        return done(fallback)
    end
    print('并没有找到单位: ' .. name)
    return false
end

-- 21 菜单弹出(直接发包)
-- value: 协议号: 新菜单202, 老菜单208 (number)
-- idx: 菜单参数: 如1打开随身背包, 2查看活动信息 (number)
-- 返回值: 无
function ut:menu(value, idx)
    send(value, idx)
end

-- 22 随身仓存取
-- idx_name: 背包槽位9-23或物品名/说明 (number|string)
-- mode: nil为存, -1为取 (number)
-- 返回值: 是否成功 (boolean)
function ut:bag(idx_name, mode)
    if idx_name == nil then
        print('idx不能为nil')
        return false
    end
    if bagid == nil or bagnpc == nil then
        send(208, 1)
        sleep(300)
        send(67, char.x, char.y, char.dlgid, char.npcid, 0, "C")
        bagid = char.dlgid
        bagnpc = char.npcid
    end
    -- send(67, char.x, char.y, 650, 1834, 0, "SI|9|-1")
    -- send(67, char.x, char.y, 650, 1834, 0, "TI|10|-1")
    local str
    local idx = it:empty()           -- 获取空位
    if type(idx_name) == 'number' then --按位置存取
        if mode == nil then            -- 存: idx_name 为背包原生槽位 9-23(兼容旧写法1-8)
            if idx_name >= 1 and idx_name <= 8 then idx_name = idx_name + 8 end
            str = "SI|" .. idx_name .. "|-1"
            send(67, char.x, char.y, bagid, bagnpc, 0, str)
            sleep(100)
            if item[idx_name].name == '' then return true end
            print('存随身仓失败,可能已经满了')
        elseif mode == -1 then -- 取: idx_name 为随身仓位置(1 起, 与背包槽位无关)
            -- print('取东西')
            str = "TI|" .. idx_name - 1 .. "|-1"
            send(67, char.x, char.y, bagid, bagnpc, 0, str)
            sleep(100)
            if item[idx].name ~= '' then return true end
            print('取随身仓失败,可能该位置没有物品')
        else
            print('mode值错误')
        end
        return false
    elseif type(idx_name) == 'string' then -- 按名称存取
        if mode == nil then                -- 存
            for i = it.SLOT_START, it.SLOT_END do -- 遍历背包,找对应的物品
                if ut:contains(item[i].name, idx_name) then
                    ut:bag(i)
                    sleep(100)
                    if item[idx].name == '' then return true end
                    print('存随身仓失败,可能已经满了')
                    return false
                end
            end
            print('并没有找到你要存取的物品')
            return false
        elseif mode == -1 then -- 取
            for i = 1, 30 do
                str = "TI|" .. i - 1 .. "|-1"
                send(67, char.x, char.y, bagid, bagnpc, 0, str)
                sleep(100)
                if ut:contains(item[idx].name, idx_name) then
                    return true
                end
                ut:bag(idx)
            end
        end
    else
        print('idx_name值错误')
        return false
    end
    return false
end

-- 23 转向指定方向
-- idx: 方向0-7,屏左上为正北0,顺时针递增 (number)
-- str: nil转向即返回; ""等待对话框; 其它等待含该字的对话框 (string)
-- 返回值: 是否成功,默认3秒超时 (boolean)
function ut:dir(idx, str)
    if not str then
        send(34, idx)
        return true
    end
    for i = 1, 3 do
        send(34, idx)
        local t = timer()
        repeat
            sleep(10)
            if ut.dialog.valid then
                if str == '' then return true end
                if ut:contains(ut.dialog.data, str) then return true end
            end
        until t.ms > 1100
        ut:say('buy')
    end
    return false
end

-- 24 对话框按钮点击
-- idx: 按钮选择,详见下方说明 (number|string)
-- 返回值: 无
-- idx说明: 无参自动点OK/确定/下一页/cancel/取消; -2上一页; -1下一页;
--   0确定/OK; 空串取消; >0为行索引(非按钮行也算); 字符串则输入并自动OK
function ut:btn(idx)
    --[[OK       1    -- CANCEL   2
    -- 确定     4    -- 取消     8
    -- 上一页   16    -- 下一页   32
    -- 输入框   64]]

    local function btn_send(select, s) -- 发包按下按钮
        local npcid = ut.dialog.npc
        if npcid > 99999 then npcid = 0 end
        -- print(select, s)
        send(67, char.x, char.y, ut.dialog.id, npcid, select, s)
        ut.dialog:close()
    end

    local btn = ut.dialog.btn
    if not idx then              -- 无参自动点击
        if btn & 32 == 32 then   -- 下一页
            btn_send(32, '')
        elseif btn & 1 == 1 then -- OK
            btn_send(1, '')
        elseif btn & 4 == 4 then -- 确定
            btn_send(4, '')
        elseif btn & 2 == 2 then -- cancel
            btn_send(2, '')
        elseif btn & 8 == 8 then -- 取消
            btn_send(8, '')
        elseif btn == 0 then
            btn_send(0, '1')
        end
        return
    end
    if type(idx) == 'string' then -- 输入框,自动OK或确定
        -- print(idx)
        if btn & 1 == 1 then      -- 输入,OK
            btn_send(1, idx)
        elseif btn & 4 == 4 then  -- 输入,确定
            btn_send(4, idx)
        end
    elseif idx == -2 then -- 上一页
        btn_send(16, '0')
    elseif idx == -1 then -- 下一页
        btn_send(32, '0')
    elseif idx == 0 then  -- 确定/OK
        if btn & 4 == 4 then
            btn_send(4, '')
        elseif btn & 1 == 1 then
            btn_send(1, '')
        end
    elseif idx == '' then        -- 取消/cancel
        if btn & 2 == 2 then     -- CANCEL
            btn_send(2, '')
        elseif btn & 8 == 8 then -- 取消
            btn_send(8, '')
        end
    elseif idx > 0 then -- 数字12345为行索引
        btn_send(0, tostring(idx))
    end
end

-- 25 聊天说话(随机颜色)
-- text: 说话内容,默认"buy" (string)
-- mode: nil正常; 0家族; 1队伍; 2世界; 3星球; 字符串为私聊对象名 (number|string)
-- 返回值: 无
function ut:say(text, mode)
    local color = math.random(0, 10)
    text = text or 'buy'
    send(48, 33) -- 关闭所有开关
    -- send(48, 41) --开启队伍开关
    sleep(10)
    if not mode then --正常说话
        local str = 'P|' .. text
        send(35, char.x, char.y, str, color, 5)
    elseif mode == 0 then -- 家族说话
        local str = 'P|/FM' .. text
        send(35, char.x, char.y, str, color, 5)
    elseif mode == 2 then -- 世界说话
        local str = 'P|/WD ' .. text
        send(35, char.x, char.y, str, color, 5)
    elseif mode == 3 then -- 星球说话
        -- send(48, 33)
        local str = 'P|/XQ ' .. text
        send(35, char.x, char.y, str, color, 5)
    elseif mode == 1 then --队伍说话
        send(48, 41)
        local str = 'P|' .. text
        send(35, char.x, char.y, str, color, 5)
    elseif type(mode) == 'string' then -- 私聊说话
        local str = string.format('P|/tell %s %s', mode, text)
        send(35, char.x, char.y, str, color, 5)
    else
        print('mode值错误')
    end
end

-- 26 设置聊天开关(48号包位掩码)
-- arg: 开关值: 密语0x61|家族0xA1|世界0x121|存储0x221|队伍0x29|关全部0x21; 多个用位或组合 (number)
-- 返回值: 无
function ut:switch(arg)
    -- 校验必传参数 arg1
    if not arg then
        print('参数错误')
        return
    end
    -- local value = arg1
    -- if arg2 then value = value | arg2 end
    -- if arg3 then value = value | arg3 end
    -- if arg4 then value = value | arg4 end
    -- if arg5 then value = value | arg5 end
    -- 发送组合后的协议值
    send(48, arg)
end

-- 27 登出或回记录点
-- mode: 1回记录点(默认), 0登出 (number)
-- 返回值: 无
function ut:logback(mode)
    mode = mode or 1
    if mode == 0 then
        send(81, 0)
    elseif mode == 1 then
        send(81, 1)
    else
        print('参数错误')
    end
    -- return mode == 0 and send(81, 0) or send(81, 1)
end

-- 28 同步换号登录(写内存账密,按需设下拉,再等进图)
-- account: 账号,非空 (string)
-- password: 密码,非空 (string)
-- host: 主机下拉索引,0基,可选 (number)
-- sub: 副机下拉索引,0基,可选 (number)
-- person: 人物下拉索引,0基,可选 (number)
-- 返回值: ok 是否成功 (boolean); err 错误码bad_arg|timeout|ok (string)
function ut:chgid(account, password, host, sub, person)
    local ADDR_WORLD, ADDR_GAME = 0x4630DD8, 0x4630DF0
    local ADDR_ACCT, ADDR_PWD   = 0x454F278, 0x455AA58

    if type(account) ~= 'string' or account == '' or type(password) ~= 'string' or password == '' then
        return false, 'bad_arg'
    end
    if (host ~= nil and type(host) ~= 'number')
        or (sub ~= nil and type(sub) ~= 'number')
        or (person ~= nil and type(person) ~= 'number') then
        return false, 'bad_arg'
    end

    -- 1. 先关自动登陆, 再写内存退登
    set('自动登陆', 0)
    writeint(ADDR_WORLD, 7)
    writeint(ADDR_GAME, 0)

    -- 2. 等客户端回登录页, 再写账密
    sleep(500)
    writestr(ADDR_ACCT, account)
    writestr(ADDR_PWD, password)

    -- 3. 等账密落地, 下拉只设传入的
    sleep(500)
    if host ~= nil then set('主机', host) end
    if sub ~= nil then set('副机', sub) end
    if person ~= nil then set('人物', person) end

    -- 4. 勾自动登陆, 由 assa 起号
    set('自动登陆', 1)

    -- 5. 等进图: GAME==3 且 WORLD in {9,10}, 最多 60 秒
    local t = timer()
    while t.ms <= 60000 do
        local g = peek(ADDR_GAME, 'u8')
        local w = peek(ADDR_WORLD, 'u8')
        if g == 3 and (w == 9 or w == 10) then
            return true, 'ok'
        end
        sleep(100)
    end
    return false, 'timeout'
end
-- ut.chgid = chgid

-- 29 回记录点并等待
-- mapid: 目标地图ID,默认2000 (number)
-- x: 回记录点后的目标x坐标,默认89 (number)
-- time: 每次等待间隔,单位毫秒,默认300 (number)
-- 返回值: 无(到达目标后自行返回)
function ut:go_home(mapid, x, time)
    con(char.map, char.x)
    mapid = mapid or 2000
    time = time or 300
    x = x or 89
    repeat
        ut:logback(1)
        sleep(time)
        con(char.map, char.x)
        if char.map == mapid and char.x == x then return end
    until false
end

-- 30 判断是否包含(字符串或数组)
-- source: 源字符串或数组 (string|table)
-- patterns: 匹配串,|分隔多个,或数组 (string|table)
-- 返回值: 是否包含 (boolean)
function ut:has(source, patterns)
    if patterns == "" or source == '' then return false end
    if not patterns or not source then return false end
    if type(source) == "table" then
        source = table.concat(source, '')
    end
    if type(patterns) == "table" then
        patterns = table.concat(patterns, '|')
    end
    for pattern in string.gmatch(patterns, "([^|]+)") do
        if string.find(source, pattern) then return true end
    end
    return false
end

-- 31 延时函数
-- t: 延时时间,单位毫秒 (number)
-- 返回值: 无
function ut:delay(t)
    local time = timer()
    print('启动计时器')
    while time.ms < t do
        sleep(10)
    end
end

-- 32 获取游戏状态GAME值
-- 返回值: GAME值,3为游戏平时 (number)
-- 地址: 0x4630DF0
function ut:game()
    return peek(0x4630DF0, 'u8')
    --  状态名  world世界   game游戏    说明
    --  地址    0x4630DD8   0x4630DF0
    --  值      1          2        账密界面
    --  值      2          2        选主线路
    --  值      2          3        选分线路
    --  值      3          11       选择人物
    --  值      4          3        建立人物
    --  值      4          12       角色设置
    --  值      4          21       选出生村
    --  值      9          3        游戏平时
end

-- 33 获取世界状态WORLD值
-- 返回值: WORLD值,9平时,10自动战斗 (number)
-- 地址: 0x4630DD8
function ut:world()
    return peek(0x4630DD8, 'u8')
    --  状态名  world世界   game游戏    说明
    --  地址    0x4630DD8   0x4630DF0
    --  值      1          2        账密界面
    --  值      2          2        选主线路
    --  值      2          3        选分线路
    --  值      3          11       选择人物
    --  值      4          3        建立人物
    --  值      4          12       角色设置
    --  值      4          21       选出生村
    --  值      9          3        游戏平时
end

-- 34 获取主机序号
-- 返回值: 服务器序号0,1,2... (number)
function ut:get_host()
    return peek(0x455EF28, 'u8')
end

-- 35 获取副机名
-- 返回值: 副机名字符串 (string)
function ut:get_sub()
    local str = readstr(0x455B120, 50)
    -- print(str)
    str = ut:find(str, 1, '服务器')
    return str
end

-- 36 万能打印(支持table递归展开)
-- ...: 任意个待打印值 (any)
-- 返回值: 无
function ut:cout(...)
    -- ============================
    -- 给 ut 添加万能打印 cout
    -- ============================
    local function format_value(v, indent, seen)
        indent = indent or 0
        seen = seen or {}
        local t = type(v)

        if t == "nil" then return "nil" end
        if t == "boolean" then return tostring(v) end
        if t == "number" then return tostring(v) end
        if t == "string" then
            return "'" .. v:gsub("'", "\\'") .. "'"
        end
        if t == "function" then return "<function>" end
        if t == "thread" then return "<thread>" end
        if t == "userdata" then return "<userdata>" end

        if t == "table" then
            if seen[v] then return "<循环引用>" end
            seen[v] = true
            local sp = string.rep("  ", indent)
            local s = "{\n"
            for k, val in pairs(v) do
                local kk = type(k) == "string" and k or "[" .. tostring(k) .. "]"
                s = s .. sp .. "  " .. kk .. " = " .. format_value(val, indent + 1, seen) .. ",\n"
            end
            return s .. sp .. "}"
        end
        return tostring(v)
    end
    local out = ""
    for i = 1, select("#", ...) do
        out = out .. format_value(select(i, ...)) .. "  "
    end
    print(out)
end

-- 37 格式化打印标题(=自动对齐,左右各5空格)
-- title: 标题文本 (string)
-- 返回值: 无
function ut:format(title)
    -- 计算字符串显示宽度（中文占2，英文/数字/符号占1）
    local function getStringWidth(str)
        local width = 0
        for uchar in string.gmatch(str, "([%z\1-\127\194-\244][\128-\191]*)") do
            width = width + (#uchar == 1 and 1 or 2)
        end
        return width
    end

    -- 核心规则：左右各固定 5 个空格
    local fixedSpace = 5
    local textWidth = getStringWidth(title)
    -- 总长度 = 左5空格 + 文字宽度 + 右5空格 + 左右2个|
    local totalWidth = fixedSpace + textWidth + fixedSpace + 2

    -- 生成边框和空格
    local border = string.rep("=", totalWidth)
    local spaces = string.rep(" ", fixedSpace)

    -- 输出
    print(border)
    print("|" .. spaces .. title .. spaces .. "|")
    print(border)
end

-- 38 魔术笔给装备改名(支持白名装备)
-- idx: 装备/背包索引: 1-9装备, 10-24背包 (number|string)
-- name: 重命名后的名字 (string)
-- 返回值: 无
function ut:item_ren(idx, name)
    idx = tostring(idx)
    name = tostring(name)
    if ut.dialog.id ~= 14 then
        local item_idx = it:idx('魔术笔')
        if not item_idx then
            print('没有找到魔术笔,请去萨24(25,15)购买一只')
            return
        end
        -- item:idx 已返回原生槽位(9-23), 直接发包
        repeat
            send(17, char.x, char.y, item_idx, 0)
            sleep(500)
            ut.dialog:close()
            sleep(500)
            send(67, char.x, char.y, 10, 0, 0, idx)
            sleep(300)
        until ut.dialog.id == 14
        ut.dialog:close()
        sleep(500)
    end
    send(67, char.x, char.y, 14, 0, 0, name)
end

-- 39 建立人物(须在选人物界面)
-- idx: 人物序号: 左0右1 (number)
-- name: 人物名称 (string)
-- uid: 人物图档 (number)
-- mid: 头像图档 (number)
-- vit: 体力 (number)
-- str: 力量 (number)
-- tgh: 耐力 (number)
-- dex: 敏捷 (number)
-- earth: 土属性 (number)
-- water: 水属性 (number)
-- fire: 火属性 (number)
-- wind: 风属性 (number)
-- place: 出生地点1-4 (number)
-- 返回值: 无
-- 人物图档/头像图档对照(须在选人物界面才能建立和删除):
--   红豆丁100000/30000 绿豆丁100005/30025 金豆丁100010/30050 黄豆丁100015/30075
--   红老萨100025/30125 绿老萨100030/30150 金老萨100035/30175 黄老萨100020/30100
--   红辫子100055/30275 绿辫子100050/30250 金辫子100045/30225 黄辫子100040/30200
--   红刺猬100060/30300 绿刺猬100065/30325 金刺猬100070/30350 黄刺猬100075/30375
--   红大叔100095/30475 绿大叔100085/30425 金大叔100090/30450 黄大叔100080/30400
--   红大力100100/30500 绿大力100115/30575 金大力100110/30550 黄大力100105/30525
--   红豆女100135/30675 绿豆女100120/30600 金豆女100125/30625 黄豆女100130/30650
--   红MM100145/30725 绿MM100140/30700 金MM100150/30750 黄MM100155/30775
--   红帽子100165/30825 绿帽子100170/30850 金帽子100160/30800 黄帽子100175/30875
--   红发夹100190/30950 绿发夹100195/30975 金发夹100185/30925 黄发夹100180/30900
--   红手套100200/31000 绿手套100210/31050 金手套100215/31075 黄手套100205/31025
--   红比基100230/31150 绿比基100225/31125 金比基100220/31100 黄比基100235/31175
-- 例: send(73, 1, "名字", 100120, 30600, 10, 10, 0, 0, 0, 10, 0, 0, 1)
function ut:create(idx, name, uid, mid, vit, str, tgh, dex, earth, water, fire, wind, place)
    send(73, idx, name, uid, mid, vit, str, tgh, dex, earth, water, fire, wind, place)
end

-- 40 删除人物(须在选人物界面)
-- name: 人物名称 (string)
-- psw: 密码 (string)
-- 返回值: 无
function ut:delete(name, psw)
    send(203, name, psw)
    -- send(203, '聖火⺌喵神教教主', '123456')
end

-- 41 查询声望(清屏后发包)
-- 返回值: 无
function ut:send_rep()
    ut:cls()
    send(94, 'S|P')
end

-- 42 往商店批量出售物品
-- name_idx: 物品名/说明/背包索引,如"羽毛,13,飞行"或"13|飞行|羽毛" (string)
-- num: 出售数量,默认1 (number)
-- 返回值: 无
function ut:sell_item(name_idx, num)
    if not name_idx or name_idx == '' then
        return
    end
    num = num or 1

    local time, idxs = 100, {}
    idxs = ut:split_name(name_idx)
    self:cout(idxs)
    repeat
        ut:say('出售')
        sleep(300)
        self:btn(2)
    until self:waitdlg('卖')
    local dlg = self.dialog

    for i = 1, #idxs do
        -- self:cout(idxs[i])
        send(67, char.x, char.y, dlg.id, dlg.npc, 0, tostring(idxs[i]) .. '\\z1')
        sleep(300)
    end
end

-- 43 往仓库批量放东西
-- name_idx: 物品名/说明/背包索引,格式同41 (string)
-- mode: 0小仓(默认), 1大仓 (number)
-- 返回值: 无
function ut:put_item(name_idx, mode)
    if not name_idx or name_idx == '' then
        return
    end
    mode = mode or 0
    local time, idxs = 100, {}
    idxs = ut:split_name(name_idx)
    self:cout(idxs)
    repeat
        ut:say('寄放')
        sleep(300)
        if mode == 0 then
            self:btn(1)
        else
            self:btn(3)
            sleep(300)
            self:btn(1)
            time = 600
        end
    until self:waitdlg('你要')
    local dlg = self.dialog

    for i = 1, #idxs do
        self:cout(idxs[i])
        send(67, char.x, char.y, dlg.id, dlg.npc, 0, tostring(idxs[i] + 1))
        sleep(time)
    end
end

-- 44 从仓库批量取东西
-- name_memo: 物品名称/说明模糊字,格式同41 (string)
-- type: 0小仓(默认), 1-4大仓1-4 (number)
-- mode: 0取出(默认), 1仅查看 (number)
-- 返回值: 无
function ut:get_item(name_memo, type, mode)
    if not name_memo or name_memo == '' then
        return
    end
    mode = mode or 0
    type = type or 0
    local names = {}
    if self:has(name_memo, ',') then
        names = ut:split(name_memo, ',')
    else
        names = ut:split(name_memo, '|')
    end
    repeat
        ut:say('取')
        sleep(300)
        if type == 0 then
            self:btn(2)
        else
            self:btn(3)
            sleep(300)
            self:btn(type + 1)
        end
    until self:waitdlg('什么')
    local datas = ut:split(ut:split(self.dialog.data, '？|')[3], '|')
    local i, len, n = 1, #datas, 1
    local items, idxs = {}, {}
    while i <= len - 4 do
        items[datas[i]] = { n, datas[i + 4], datas[i + 5], datas[i + 6] }
        i = i + 7
        n = n + 1
    end
    self:cls()
    self:cout('仓库共有' .. n .. '个物品')
    self:cout('本次要取出[查看]的物品有：')
    for _, name in ipairs(names) do
        for k, v in pairs(items) do
            if self:has(k, name) or
                self:has(v[3], name)
            then
                ut:cout('索引[' .. v[1] .. ']名称[' .. k .. ']数量[' .. v[4] .. ']')
                table.insert(idxs, v[1])
                break
            end
        end
    end
    table.sort(idxs, function(a, b)
        return a > b -- 关键：大于号就是降序
    end)
    if mode == 0 then
        for i = 1, #idxs do
            local dlg = self.dialog
            send(67, char.x, char.y, dlg.id, dlg.npc, 0, tostring(idxs[i]))
            sleep(100)
        end
    end
end

-- 45 等待聊天出现指定文字
-- str: 对话内容关键字 (string)
-- time: 超时时间,单位毫秒,默认5000 (number)
-- 返回值: 是否出现 (boolean)
function ut:waitsay(str, time)
    time = time or 5000
    local start_time = timer()
    repeat
        for i = 1, ut.dialog.max_index do
            if ut:contains(ut.chat[i], str) then return true end
        end
        sleep(10)
    until start_time.ms > time
    return false
end

-- 46 等待对话框
-- str: 对话框内容关键字;空或nil表示只要出现对话框 (string)
-- time: 超时时间,单位毫秒,默认5000 (number)
-- 返回值: 是否出现 (boolean)
function ut:waitdlg(str, time)
    time = time or 5000
    local start_time = timer()
    repeat
        if str == nil or str == '' then
            -- print(ut.dialog.valid)
            if ut.dialog.valid then return true end
        else
            for i = 1, ut.dialog.max_index do
                if ut:contains(ut.dialog[i], str) then return true end
            end
        end
        sleep(10)
    until start_time.ms > time
    return false
end

-- 47 等待切换到指定地图
-- mapid: 地图编号 (number)
-- time: 超时时间,单位毫秒,默认5000 (number)
-- 返回值: 是否到达 (boolean)
function ut:waitmap(mapid, time)
    time = time or 5000
    if type(mapid) ~= "number" then return false end
    local start_time = timer()
    repeat
        if char.map == mapid then return true end
        sleep(10)
    until start_time.ms > time
    return false
end

-- 48 等待多个物品出现
-- items: 物品名/说明关键字,表或|分隔字符串 (table|string)
-- time: 超时时间,单位毫秒,默认3000 (number)
-- 返回值: 物品槽位索引数组,少一个则返回false (table|false)
function ut:waititems(items, time)
    time = time or 3000
    local arr
    local idxs = {}
    if type(items) == "string" then
        if ut:contains(items, '|') then
            arr = ut:split(items, '|')
        else
            arr = { items }
        end
    elseif type(items) == "table" then
        arr = items
    else
        return false
    end
    local start_time = timer()
    repeat -- 模糊判断物品名或说明
        local total = 0
        for j = 1, #arr do
            for i = it.SLOT_START, it.SLOT_END do
                if item[i].valid then
                    if ut:contains(item[i].name, arr[j])
                        or ut:contains(item[i].memo, arr[j]) then
                        total = total + 1
                        table.insert(idxs, i)
                        break
                    end
                end
            end
        end
        sleep(10)
        if total == #arr then return idxs end
    until start_time.ms > time
    return false
end

-- 49 等待多个宠物出现
-- names: 宠物主/副名关键字,表或|分隔字符串 (table|string)
-- time: 超时时间,单位毫秒,默认3000 (number)
-- 返回值: 宠物索引数组(1-5),少一个返回false (table|false)
function ut:waitpets(names, time)
    time = time or 3000
    local pets
    local arr = {}
    if type(names) == "string" then
        if ut:contains(names, '|') then
            pets = ut:split(names, '|')
        else
            pets = { names }
        end
    elseif type(names) == "table" then
        pets = names
    else
        return false
    end
    local start_time = timer()
    -- print(pets)
    repeat -- 模糊宠物主副名
        local total = 0
        for j = 1, #pets do
            for i = 1, 5 do
                local p = pet[i - 1]
                if p.name ~= '' then
                    if ut:contains(p.name, pets[j]) or
                        ut:contains(p.fname, pets[j]) then
                        total = total + 1
                        table.insert(arr, i)
                        break
                    end
                end
            end
        end
        sleep(10)
        if total == #pets then return arr end
    until start_time.ms > time
    return false
end

-- 50 等待人物到达坐标
-- x: 目标x坐标 (number)
-- y: 目标y坐标 (number)
-- time: 超时时间,单位毫秒,默认5000 (number)
-- 返回值: 是否到达 (boolean)
function ut:waitpos(x, y, time)
    time = time or 5000
    if type(x) ~= "number" and
        type(y) ~= "number" then
        return false
    end
    local start_time = timer()
    repeat -- 判断坐标
        if char.x == x and char.y == y then return true end
        sleep(10)
    until start_time.ms > time
    return false
end

-- 51 等待队员出现
-- name: 队伍成员名字关键字 (string)
-- time: 超时时间,单位毫秒,默认5000 (number)
-- 返回值: 是否出现 (boolean)
function ut:waitteam(name, time)
    time = time or 5000
    if type(name) ~= "string" then return false end
    local start_time = timer()
    repeat -- 判断队伍成员名
        if ut:contains(ut.team[1], name) then return true end
        sleep(10)
    until start_time.ms > time
    return false
end

-- 52 等待进入战斗状态
-- time: 超时时间,单位毫秒,默认100 (number)
-- 返回值: 是否进入战斗 (boolean)
function ut:waitfight(time)
    --[[
    -- local flag = readint(0x45829AC) --快速战斗为1,平时为0
    -- local flag = readint(0x4560258) --自动战斗为1,平时为0
    -- local flag = readint(0x0564C50) --自动战斗为1,平时为0
    -- local flag = readint(0x4630DD8) --世界状态平时10,战斗为9
    -- local flag = readint(0x4630DF0) --游戏状态平时10,战斗为9
    --
    --  状态名  world世界   game游戏    说明
    --  地址    0x4630DD8   0x4630DF0
    --  值      1          2        账密界面
    --  值      2          2        选主线路
    --  值      2          3        选分线路
    --  值      3          11       选择人物
    --  值      4          3        建立人物
    --  值      4          12       角色设置
    --  值      4          21       选出生村
    --  值      9          3        游戏平时
    --  0x45829AC 快战地址 1为战斗中,0为平时
    --  0x4630DD8 世界状态 9为平时,10为自动战斗
    --  0x4582A30 自动战斗为1,平时为0
    --  0x04B83EC   对话类型 字节 255 无对话
    --  0x462E3D8   骑宠索引 字节 0-4 无则为255
    --  0x462BF3E   宠邮索引 字节 0-4 无则为255
    --  0x462BF32   战宠索引 字节 0-4 无则为255
    --  0x462BF34   宠1 战斗或等待 值为1,休息为0
    --  0x462BF36   宠2 战斗或等待 值为1,休息为0
    --  0x462BF38   宠3 战斗或等待 值为1,休息为0
    --  0x462BF3A   宠4 战斗或等待 值为1,休息为0
    --  0x462BF3C   宠5 战斗或等待 值为1,休息为0
    --  0x462BF40   所有等待战斗值之和 字节 1,2,4,8,16 的和

    -- 它很多值,对照找吧
    ]]
    time = time or 100
    local start_time = timer()
    repeat                               -- 状态判断
        -- 全走内存标志, 不依赖 luna 的 game.state
        local flag1 = readint(0x45829AC) --快速战斗为1,平时为0
        local flag2 = readint(0x4560258) --自动战斗为1,平时为0
        -- if flag1 ~= 1 or flag2 ~= 1 then return true end
        if flag1 + flag2 > 0 then return true end
        sleep(10)
    until start_time.ms > time
    return false
end

-- 53 等待回到非战斗状态
-- time: 超时时间,单位毫秒,默认100 (number)
-- 返回值: 是否非战斗 (boolean)
function ut:waitnormal(time)
    -- local flag = readint(0x45829AC) --快速战斗为1,平时为0
    -- local flag = readint(0x4582A30) --自动战斗为1,平时为0
    time = time or 100
    local start_time = timer()
    repeat                               -- 状态判断
        -- 全走内存标志, 不依赖 luna 的 game.state
        local flag1 = readint(0x45829AC) --快速战斗为1,平时为0
        local flag2 = readint(0x4560258) --自动战斗为1,平时为0
        -- if flag1 ~= 0 and flag2 ~= 0 then return true end
        if flag1 + flag2 == 0 then return true end
        sleep(10)
    until start_time.ms > time
    return false
end

-- 54 是否处于战斗状态
-- 返回值: 是否战斗中 (boolean)
function ut:iffight()
    local flag1 = readint(0x45829AC) --快速战斗为1,平时为0
    local flag2 = readint(0x4560258) --自动战斗为1,平时为0
    -- if flag1 ~= 1 or flag2 ~= 1 then return true end
    return flag1 + flag2 > 0
end

-- 55 是否处于非战斗状态
-- 返回值: 是否非战斗 (boolean)
function ut:ifnormal()
    local flag1 = readint(0x45829AC) --快速战斗为1,平时为0
    local flag2 = readint(0x4560258) --自动战斗为1,平时为0
    -- if flag1 ~= 1 or flag2 ~= 1 then return true end
    return flag1 + flag2 == 0
end

-- 56 人物是否位于指定坐标
-- x: 目标x坐标 (number)
-- y: 目标y坐标 (number)
-- 返回值: 是否位于 (boolean)
function ut:ifpos(x, y)
    local pos_x = char.x
    local pos_y = char.y
    return pos_x == x and pos_y == y
end

-- 57 是否出现对话框
-- str: 内容关键字;空或nil表示仅判断有无对话框 (string)
-- 返回值: 是否出现 (boolean)
function ut:ifdlg(str)
    --0x5676AC
    if not str then
        return readint(0x5676AC) == 1
    elseif type(str) == "string" then
        for i = 1, ut.dialog.max_index do
            if ut:contains(ut.dialog[i], str) then return true end
        end
    end
    return false
end

-- 58 人物是否位于指定地图
-- ...: 地图ID,可多个,如200,2100,3000 (number)
-- 返回值: 是否位于任一地图 (boolean)
function ut:ifmaps(...)
    local mapids = { ... }
    for _, mapid in ipairs(mapids) do
        if char.map == mapid then return true end
    end
    return false
end

-- 59 是否出现聊天信息
-- str: 聊天内容关键字 (string)
-- 返回值: 是否出现 (boolean)
function ut:ifsay(str)
    for i = 1, ut.dialog.max_index do
        if ut:contains(ut.chat[i], str) then return true end
    end
end

-- 60 是否在队伍中
-- 返回值: 是否有队员 (boolean)
function ut:ifteam()
    return ut.team.size > 0
end

-- 61 是否存在指定宠物
-- names: 宠物名关键字,多个用|分隔 (string)
-- 返回值: 是否存在 (boolean)
function ut:ifpets(names)
    names = self:split(names, '|')
    for _, name in ipairs(names) do
        for i = 1, 5 do
            local p = pet[i - 1]
            if p.valid then
                if ut:contains(p.name, name) or
                    ut:contains(p.fname, name) then
                    return true
                end
            end
        end
    end
    return false
end

-- 62 是否拥有指定道具
-- names: 道具名/说明关键字,多个用|分隔 (string)
-- mode: -1仅装备, 0或nil仅背包, 1全部 (number)
-- 返回值: 是否拥有 (boolean)
function ut:ifitems(names, mode)
    if not names then return false end
    names = self:split(names, '|')
    mode = mode or 0
    function chk_item(idx1, idx2) --遍历是否有道具
        for _, name in ipairs(names) do
            for i = idx1, idx2 do
                if item[i].valid then
                    if ut:contains(item[i].name, name) or
                        ut:contains(item[i].memo, name) then
                        return true
                    end
                end
            end
        end
        return false
    end

    if mode == -1 then    -- 只检查身上(装备0-8)
        return chk_item(it.EQUIP_START, it.EQUIP_END)
    elseif mode == 1 then -- 检查背包和身上
        return chk_item(it.SLOT_START, it.SLOT_END) or chk_item(it.EQUIP_START, it.EQUIP_END)
    else
        return chk_item(it.SLOT_START, it.SLOT_END) -- 只检查背包
    end
end

-- 63 发起交易(纯Lua,与63 accept配合)
-- name: 对方名字,主/副名模糊匹配,只认当前图玩家 (string)
-- items: 物品槽位9-23: 数字/"9,10"/"9|10"/{9,10}/名字/"all" (number|string|table)
-- pets: 宠物槽位0-4: 同上格式 (number|string|table)
-- gold: 石币数; "all"为全部, 0或nil不放 (number|string)
-- time: 总超时毫秒,默认15000, 0为一直等 (number)
-- 返回值: 是否成功 (boolean)
-- 前提: 非战斗/非组队/非摆摊, 双方相邻一格; 双开先启动accept再启动trade
-- 协议: 91=TD_SEND, 92=TD_RECV, 详见下方交易协议说明
function ut:trade(name, items, pets, gold, time)
    return tr_run('give', name, items, pets, gold, time)
end

-- 64 接受交易(待命等待发起方,与62 trade配合)
-- name: 发起方名字,主/副名模糊匹配 (string)
-- items: 物品槽位9-23: 数字/"9,10"/"9|10"/{9,10}/名字/"all" (number|string|table)
-- pets: 宠物槽位0-4: 同上格式 (number|string|table)
-- gold: 石币数; "all"为全部, 0或nil不放 (number|string)
-- time: 总超时毫秒,默认300000(5分钟), 0为不限时 (number)
-- 返回值: 是否成功 (boolean)
-- 前提: 非战斗/非组队/非摆摊; 双开请先启动本函数待命
function ut:accept(name, items, pets, gold, time)
    return tr_run('take', name, items, pets, gold, time)
end

-- 65 宠邮(给名片对象寄道具)
-- name_idx: 收件人: 数字按addr索引1基(须在线)或名字模糊; 支持多个轮换 (number|string|table)
-- item: 道具索引0-23(兼容旧写法1-8→9-16)或名字/说明模糊, |分隔多个挨个发 (number|string)
-- pet: 宠物索引0-4或名字/称号模糊, |分隔多个挨个用 (number|string)
-- 返回值: 实际发出的封数,0表示无有效对象 (number)
-- 说明: 每封间隔7秒(服务端限流), 一次一只宠带一个道具, 三者各自轮换
function ut:pmail(name_idx, item, pet)
    local function fuzzy(s, key)
        return type(s) == 'string' and s ~= '' and string.find(s, key, 1, true) ~= nil
    end

    -- 1. 收件人: 数字先按 addr 索引(1基)取且该槽须在线, 否则退回名字模糊匹配 -> 通讯录格号(0基 = slot-1)
    local function find_addr(x)
        if type(addr) ~= 'table' then return nil end
        local idx
        if type(x) == 'number' then
            idx = math.floor(x)
        elseif type(x) == 'string' and x ~= '' then
            local n = tonumber(x)
            if n then idx = math.floor(n) end
        end
        -- 数字索引: 仅当该槽存在、有效、且在线(online>0, 0=离线)时才采纳
        if idx then
            local a = addr[idx]
            if type(a) == 'table' and a.valid and (tonumber(a.online) or 0) > 0 then
                local slot = tonumber(a.slot)
                if slot then return slot - 1 end
            end
            idx = nil
        end
        -- 非数字 / 数字槽无效或不在线: 退回按名字模糊找
        if type(x) == 'string' and x ~= '' then
            if type(addr.find) == 'function' then
                idx = addr:find(x)
            else
                for i = 1, (addr.n or 0) do
                    local a = addr[i]
                    if type(a) == 'table' and fuzzy(a.name, x) then idx = i break end
                end
            end
        end
        local a = idx and addr[idx]
        if type(a) ~= 'table' or not a.valid then return nil end
        local slot = tonumber(a.slot)
        if not slot then return nil end
        return slot - 1
    end

    -- 2. 展开列表: number / 'a|b,c' / {a,b}
    local function to_list(v)
        local out = {}
        if v == nil then return out end
        if type(v) == 'number' then out[1] = v return out end
        if type(v) == 'table' then
            for _, x in ipairs(v) do out[#out + 1] = x end
            return out
        end
        for raw in tostring(v):gmatch('[^|,;]+') do
            out[#out + 1] = raw:gsub('^%s*(.-)%s*$', '%1')
        end
        return out
    end

    -- 3. 道具: 索引或模糊名, 多个挨个发
    local items, seen_item = {}, {}
    -- 注意: 参数名 item/pet 会遮蔽同名全局表, 故访问全局表一律走 _G.item / _G.pet
    local function add_item(n)
        n = tonumber(n)
        if not n then return end
        n = math.floor(n)
        if n >= 1 and n <= 8 then n = n + 8 end  -- 兼容旧写法: 背包1-8 → 9-16
        if n >= 0 and n <= 23 and type(_G.item) == 'table' and _G.item[n]
            and _G.item[n].valid and not seen_item[n] then
            seen_item[n] = true
            items[#items + 1] = n
        end
    end
    for _, x in ipairs(to_list(item)) do
        local n = tonumber(x)
        if n then
            add_item(n)
        elseif type(_G.item) == 'table' then
            for i = 0, 23 do
                local it = _G.item[i]
                if it and it.valid and (fuzzy(it.name, x) or fuzzy(it.memo, x)) then add_item(i) end
            end
        end
    end

    -- 4. 宠物: 索引或模糊名, 多个挨个用
    local pets, seen_pet = {}, {}
    local function add_pet(n)
        n = tonumber(n)
        if not n then return end
        n = math.floor(n)
        if n >= 0 and n <= 4 and type(_G.pet) == 'table' and _G.pet[n]
            and _G.pet[n].valid and not seen_pet[n] then
            seen_pet[n] = true
            pets[#pets + 1] = n
        end
    end
    for _, x in ipairs(to_list(pet)) do
        local n = tonumber(x)
        if n then
            add_pet(n)
        elseif type(_G.pet) == 'table' then
            for i = 0, 4 do
                local p = _G.pet[i]
                if p and p.valid and (fuzzy(p.name, x) or fuzzy(p.fname, x)) then add_pet(i) end
            end
        end
    end

    -- 5. 收件人: 支持多个(数字/模糊名/数组/|分隔), 挨个轮换
    local mails, seen_mail = {}, {}
    for _, x in ipairs(to_list(name_idx)) do
        local mail = find_addr(x)
        if mail and not seen_mail[mail] then
            seen_mail[mail] = true
            mails[#mails + 1] = mail
        end
    end
    if #mails == 0 then con('pmail: 找不到名片 ' .. tostring(name_idx)) return 0 end
    if #items == 0 then con('pmail: 没有可用道具') return 0 end
    if #pets == 0 then con('pmail: 没有可用宠物') return 0 end

    -- 6. 挨个发: 每封 = 一个道具 + 一只宠 + 一个收件人; 三者各自轮换; 间隔 7 秒
    local sent, pi, mi = 0, 1, 1
    for _, it_idx in ipairs(items) do
        send(27, mails[mi], pets[pi], it_idx, '你有新的宠邮..', 0)
        sent = sent + 1
        pi = pi + 1
        if pi > #pets then pi = 1 end
        mi = mi + 1
        if mi > #mails then mi = 1 end
        sleep(7000)
    end
    return sent
end

-- 66 对话框对象(ut.dialog表, 含close方法)
-- 返回值: 无
-- 表属性: valid是否有对话框, id对话框ID, btn按钮位, npc的ID, data全部文本, 1..max_index行文本
-- 方法close: 关闭当前对话框(内存驱动, 不依赖luna), 无参数, 无返回值
function ut.dialog:close()
    poke(0x5676AC, 0, 'u8')
end


-- 67 取模块版本号
-- 返回值: 版本号字符串 (string), 如 '2026-12-07d'
-- 说明: 写在函数体内, ASC 混编投影下字段会丢, 函数可稳定取值
function ut:ver()
    return '2026-12-07d'
end

-- 68 通用条件原语·谓词求值器(cond: 函数/判断函数名/布尔)
-- cond: 条件。function直接调用; string按ut的if*方法名调用(透传后续参数); boolean直接取值 (function|string|boolean)
-- ...: cond为判断函数名时透传给该函数的参数 (any)
-- 返回值: 条件真值原样透传(可带出数据,如槽位号); 假返回 false/nil (any)
function ut:ifc(cond, ...)
    if type(cond) == 'function' then
        for k, v in next, ut do
            if v == cond then
                return cond(ut, ...)
            end
        end
        return cond(...)
    elseif type(cond) == 'string' then
        local fn = ut[cond]
        if type(fn) == 'function' then
            return fn(ut, ...)
        end
        return false
    end
    return cond
end

-- 69 通用条件原语·轮询等待器(cond: 函数/判断函数名/布尔)
-- cond: 条件。function直接调用; string按ut的if*方法名调用(透传后续参数); boolean直接取值 (function|string|boolean)
-- time: 超时时间,单位毫秒,默认10000; 0表示无限等待 (number)
-- ...: cond为判断函数名时透传给该函数的参数 (any)
-- 返回值: 条件成立返回cond真值(原样透传); 超时返回 false (any)
function ut:wtc(cond, time, ...)
    time = time or 10000
    local start_time = timer()
    repeat
        local r = ut:ifc(cond, ...)
        if r then return r end
        sleep(10)
    until time > 0 and start_time.ms > time
    return false
end

return ut
