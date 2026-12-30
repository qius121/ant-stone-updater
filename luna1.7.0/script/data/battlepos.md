# battlepos.lua 使用说明

`battlepos.lua` 是战场位置编号、位置中文名称和协议 14 目标字面值之间的转换模块。

它包含：

- `0..19`：20 个人物、宠物单位站位；
- `20..22`：我方全体、敌方全体、全场三个群体目标；
- 我方/敌方、前排/后排、人物/宠物分类判断；
- 十进制位置与协议十六进制字面值的互查。

## 1. 加载模块

```lua
local bp = require("data.battlepos")
```

模块只处理**位置定义**，不会读取或修改全局 `battle` 表。需要单位数据时，把 `battle[pos]` 或 `u.pos` 传给它即可。

## 2. 接口速查

| 接口 | 作用 | 返回 |
|---|---|---|
| `bp.name(pos)` | 十进制位置查完整名称 | 字符串；非法位置为 `nil` |
| `bp.hex(pos)` | 十进制位置转协议目标字面值 | 字符串；非法位置为 `nil` |
| `bp.pos(value)` | 协议字面值/完整名称反查十进制位置 | 数字；无法识别为 `nil` |
| `bp.is(pos, name)` | 判断位置名称或类别 | `true` / `false` |
| `bp.byPos` | 十进制位置到完整位置记录的映射 | 表 |
| `bp.byName` | 完整名称到十进制位置的映射 | 表 |
| `bp.byHex` | 协议字面值到十进制位置的映射 | 表 |

## 3. 战场布局

列的实际书写顺序是“中、左1、右1、左2、右2”，不是从左到右连续编号。

| 区域 | 中 | 左1 | 右1 | 左2 | 右2 |
|---|---|---|---|---|---|
| 敌方人物后排 | `A` | `B` | `C` | `D` | `E` |
| 敌方宠物前排 | `F` | `10` | `11` | `12` | `13` |
| 我方宠物前排 | `5` | `6` | `7` | `8` | `9` |
| 我方人物后排 | `0` | `1` | `2` | `3` | `4` |

对应的十进制位置：

| 十进制范围 | 协议字面值范围 | 含义 |
|---|---|---|
| `0..4` | `0..4` | 我方人物后排 |
| `5..9` | `5..9` | 我方宠物前排 |
| `10..14` | `A..E` | 敌方人物后排 |
| `15..19` | `F、10、11、12、13` | 敌方宠物前排 |
| `20` | `14` | 我方全体 |
| `21` | `15` | 敌方全体 |
| `22` | `16` | 全场 |

## 4. 十进制位置查名称

```lua
local bp = require("data.battlepos")

con(bp.name(0))   -- 我方后排中
con(bp.name(5))   -- 我方前排中
con(bp.name(10))  -- 敌方后排中
con(bp.name(15))  -- 敌方前排中
con(bp.name(16))  -- 敌方前排左1
con(bp.name(20))  -- 我方全体
con(bp.name(22))  -- 全场
con(bp.name(23))  -- nil
```

打印当前战斗中所有单位的位置：

```lua
local bp = require("data.battlepos")

for pos = 0, 19 do
    local u = battle[pos]
    if u then
        con(pos, bp.name(pos), u.name, u.hp .. "/" .. u.maxhp)
    end
end
```

## 5. 转协议 14 目标字面值

```lua
local bp = require("data.battlepos")

con(bp.hex(0))   -- 0
con(bp.hex(10))  -- A
con(bp.hex(15))  -- F
con(bp.hex(16))  -- 10
con(bp.hex(20))  -- 14
con(bp.hex(21))  -- 15
con(bp.hex(22))  -- 16
```

生成普通攻击指令：

```lua
local bp = require("data.battlepos")

return "H|" .. bp.hex(15)  -- H|F：攻击敌方前排中
```

攻击当前第一个有效敌人：

```lua
local bp = require("data.battlepos")

for _, u in ipairs(battle.enemies) do
    if u.valid then
        return "H|" .. bp.hex(u.pos)
    end
end
```

使用群体目标：

```lua
local bp = require("data.battlepos")

local allies = bp.hex(20)  -- 14
local enemies = bp.hex(21) -- 15
local everyone = bp.hex(22) -- 16
```

## 6. 反查十进制位置

### 按协议字面值反查

```lua
local bp = require("data.battlepos")

con(bp.pos("0"))   -- 0
con(bp.pos("A"))   -- 10
con(bp.pos("F"))   -- 15
con(bp.pos("10"))  -- 16
con(bp.pos("14"))  -- 20
con(bp.pos("16"))  -- 22
```

输入字母时不区分大小写：

```lua
con(bp.pos("a"))  -- 10
con(bp.pos("f"))  -- 15
```

### 按完整位置名称反查

```lua
con(bp.pos("敌方前排中")) -- 15
con(bp.pos("我方后排中")) -- 0
con(bp.pos("我方全体"))   -- 20
```

名称必须完整一致，不支持“前排中”等省略写法。

### 数字输入只做合法性校验

```lua
con(bp.pos(10))  -- 10
con(bp.pos(15))  -- 15
con(bp.pos(22))  -- 22
con(bp.pos(23))  -- nil
```

**最容易混淆的地方：**

```lua
con(bp.pos(10))    -- 10：数字就是十进制位置，即敌方后排中
con(bp.pos("10"))  -- 16：字符串按协议十六进制字面值解释，即敌方前排左1
```

因此，从战斗指令里拆出的目标应保留为字符串再调用 `bp.pos()`。

## 7. 判断位置类别

支持完整名称和以下六种类别：

| 类别 | 判断含义 |
|---|---|
| `我方` | 自己这一侧，包括我方全体 |
| `敌方` | 对方一侧，包括敌方全体 |
| `前排` | 宠物前排 |
| `后排` | 人物后排 |
| `人物` | 人物单位位置 |
| `宠物` | 宠物单位位置 |

示例：

```lua
local bp = require("data.battlepos")

con(bp.is(15, "敌方"))     -- true
con(bp.is(15, "前排"))     -- true
con(bp.is(15, "宠物"))     -- true
con(bp.is(15, "我方"))     -- false
con(bp.is(15, "后排"))     -- false
con(bp.is(15, "敌方前排中")) -- true
```

实际筛选：

```lua
local bp = require("data.battlepos")

for pos = 0, 19 do
    local u = battle[pos]
    if u and bp.is(pos, "敌方") and bp.is(pos, "后排") then
        con("敌方人物:", bp.name(pos), u.name)
    end
end
```

群体目标的特殊行为：

```lua
con(bp.is(20, "我方"))   -- true
con(bp.is(21, "敌方"))   -- true
con(bp.is(22, "全场"))   -- true
con(bp.is(20, "前排"))   -- false，全体目标不属于单独某一排
con(bp.is(20, "人物"))   -- false，全体目标不属于单独某一类单位
```

## 8. 完整位置记录 `byPos`

```lua
local bp = require("data.battlepos")
local p = bp.byPos[15]
```

`p` 的内容：

| 字段 | 示例值 | 含义 |
|---|---|---|
| `pos` | `15` | 十进制位置 |
| `name` | `敌方前排中` | 完整中文名称 |
| `hex` | `F` | 协议 14 目标字面值 |
| `side` | `enemy` | 阵营：`ally` 我方 / `enemy` 敌方 |
| `row` | `front` | 排：`front` 前排 / `back` 后排 |
| `kind` | `pet` | 单位类型：`char` 人物 / `pet` 宠物 |
| `column` | `0` | 列序号 |

列序号固定为：

| `column` | 位置 |
|---:|---|
| 0 | 中 |
| 1 | 左1 |
| 2 | 右1 |
| 3 | 左2 |
| 4 | 右2 |

群体目标只有 `pos`、`name`、`hex` 和适用的 `side`；`row`、`kind`、`column` 为 `nil`。

直接使用映射表：

```lua
con(bp.byName["敌方前排中"]) -- 15
con(bp.byHex["F"])           -- 15
con(bp.byHex["10"])          -- 16
```

这些表应当只读，避免影响同进程中其他使用模块的脚本。

## 9. 综合示例：按位置选择攻击目标

优先攻击敌方后排人物，没有有效人物时再攻击敌方前排宠物：

```lua
local bp = require("data.battlepos")

local function firstValid(wantRow)
    for _, u in ipairs(battle.enemies) do
        if u.valid and bp.is(u.pos, wantRow) then
            return u
        end
    end
    return nil
end

local target = firstValid("后排") or firstValid("前排")
if target then
    con("攻击:", target.name, bp.name(target.pos))
    return "H|" .. bp.hex(target.pos)
end
```

## 10. 易错点

1. **协议目标是十六进制字面值**：十进制 `15` 对应 `F`，十进制 `16` 对应字符串 `10`。
2. **数字 `10` 和字符串 `"10"` 不同**：前者是位置 10，后者是协议值 `10`，反查得到位置 16。
3. **`battle[pos]` 使用十进制位置**：直接 `battle[15]`；不要写 `battle["F"]`。
4. **生成指令时需要 `bp.hex()`**：单位表的 `u.pos` 是十进制，不能直接把 15 拼成 `H|15` 来攻击前排中；`H|15` 实际是敌方全体。
5. **空位与位置定义是两回事**：`bp.byPos[pos]` 永远有定义，`battle[pos]` 只有该位置当前有单位时才存在。
6. **查询失败返回 `nil`**：拼接指令前应确认 `bp.hex()` 的返回值有效。
