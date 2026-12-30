# status.lua 使用说明

`status.lua` 用于解析战斗单位的原始状态值 `battle[pos].status`。

状态值不是普通编号，而是一个**位图**：多个状态可以同时存在。例如：

```text
1028 = 1024 + 4 = 反转 + 玩家
1030 = 1024 + 4 + 2 = 反转 + 玩家 + 死亡
```

模块可以把状态值拆成中文名称，也可以按中文名称判断状态。

## 1. 加载模块

```lua
local status = require("data.status")
```

建议局部变量命名为 `status`、`st` 或 `statedata`，不要再定义全局 `stname()`。

## 2. 接口速查

| 接口 | 作用 | 返回 |
|---|---|---|
| `status.name(value)` | 状态值转成 `+` 连接的中文文本 | 字符串；无状态为 `"无状态"`；非数字为 `nil` |
| `status.names(value)` | 状态值拆成名称数组 | 新表；无状态为空表；非数字为 `nil` |
| `status.bit(name)` | 中文状态名查位值 | 数字；未知名称为 `nil` |
| `status.is(value, name)` | 判断是否包含指定状态 | 布尔值；参数无效也为 `false` |
| `status.bits` | 按低位到高位排列的全部位值 | 数组 |
| `status.byBit` | 位值到名称的映射 | 表 |
| `status.byName` | 名称到位值的映射 | 表 |

## 3. 把状态值转成文本

```lua
local status = require("data.status")

con(status.name(8))     -- 中毒
con(status.name(12))    -- 玩家+中毒
con(status.name(1028))  -- 玩家+反转
con(status.name(1030))  -- 死亡+玩家+反转
con(status.name(0))     -- 无状态
```

多个状态按**位值从小到大**排列，所以 `1030` 显示为“死亡+玩家+反转”，不是按数值表达式里的书写顺序排列。

读取战场单位：

```lua
local status = require("data.status")

for pos = 0, 19 do
    local u = battle[pos]
    if u then
        con(pos, u.name, u.status, status.name(u.status))
    end
end
```

## 4. 拆成名称数组

```lua
local status = require("data.status")

local names = status.names(1028)
-- names = {"玩家", "反转"}

for i = 1, #names do
    con(i, names[i])
end
```

无状态时返回空表，不是 `nil`：

```lua
local names = status.names(0)
con(#names)  -- 0
```

每次调用都会返回一个新表，可以安全修改：

```lua
local names = status.names(1028)
names[1] = "测试"  -- 不会影响模块原始映射
```

## 5. 按中文名称取位值

```lua
local status = require("data.status")

con(status.bit("玩家"))  -- 4
con(status.bit("中毒"))  -- 8
con(status.bit("反转"))  -- 1024
con(status.bit("剧毒"))  -- 4096
con(status.bit("未知"))  -- nil
```

也可以直接使用双向表：

```lua
con(status.byName["中毒"]) -- 8
con(status.byBit[8])       -- 中毒
```

`byName`、`byBit` 和 `bits` 应当只读，避免影响其他脚本。

## 6. 判断是否包含某个状态

```lua
local status = require("data.status")

con(status.is(1028, "玩家"))  -- true
con(status.is(1028, "反转"))  -- true
con(status.is(1028, "中毒"))  -- false
```

战场中的实际用法：

```lua
local status = require("data.status")

for _, u in ipairs(battle.allies) do
    if status.is(u.status, "中毒") then
        con(u.name, "需要解毒")
    end
    if status.is(u.status, "死亡") then
        con(u.name, "需要复活")
    end
end
```

一次 `is()` 只判断一个状态。判断“同时具有多个状态”：

```lua
local status = require("data.status")

local value = 1030
local deadPlayer = status.is(value, "死亡") and status.is(value, "玩家")
con(deadPlayer)  -- true
```

判断“至少具有其中一个状态”：

```lua
local abnormal = status.is(value, "中毒")
    or status.is(value, "麻痹")
    or status.is(value, "昏睡")
```

## 7. 完整状态表

| 位值（十进制） | 中文名称 | 备注 |
|---:|---|---|
| 1 | 新 | 新入场/复位标志 |
| 2 | 死亡 | 死亡 |
| 4 | 玩家 | 置位是人物；不置位是宠物 |
| 8 | 中毒 | 中毒 |
| 16 | 麻痹 | 麻痹 |
| 32 | 昏睡 | 昏睡 |
| 64 | 石化 | 石化 |
| 128 | 酒醉 | 酒醉 |
| 256 | 混乱 | 混乱 |
| 512 | 隐藏 | 地球一周等隐藏状态 |
| 1024 | 反转 | 反转 |
| 2048 | 虚弱 | 受服务端功能配置影响 |
| 4096 | 剧毒 | 受服务端功能配置影响 |
| 8192 | 魔障 | 受服务端功能配置影响 |
| 16384 | 沉默 | 受服务端功能配置影响 |
| 32768 | 毒煞蔓延 | 受服务端功能配置影响 |
| 65536 | 晕眩 | 受服务端功能配置影响 |
| 131072 | 树根缠绕 | 受服务端功能配置影响 |
| 262144 | 天罗地网 | 受服务端功能配置影响 |
| 524288 | 冰爆术 | 受服务端功能配置影响 |
| 1048576 | 遗忘 | 受服务端功能配置影响 |
| 2097152 | 冰箭 | 受服务端功能配置影响 |
| 4194304 | 嗜血蛊 | 受服务端功能配置影响 |
| 8388608 | 一针见血 | 受服务端功能配置影响 |
| 16777216 | 挑拨 | 受服务端功能配置影响 |
| 33554432 | 火附体 | 受服务端功能配置影响 |
| 67108864 | 冰附体 | 受服务端功能配置影响 |
| 134217728 | 雷附体 | 受服务端功能配置影响 |
| 268435456 | 水附体 | 受服务端功能配置影响 |
| 536870912 | 恐惧 | 受服务端功能配置影响 |
| 1073741824 | 雷尔变身 | 受服务端功能配置影响 |

**没有“宠物”专用位。** 判断宠物应写：

```lua
if not status.is(u.status, "玩家") then
    con(u.name, "是宠物")
end
```

luna 单位表也已经提供 `u.player`，直接写 `if not u.player then` 更简洁。

## 8. 与位运算的关系

模块内部使用位与检查状态：

```lua
value & mask ~= 0
```

以下写法等价：

```lua
status.is(value, "中毒")
value & status.bit("中毒") ~= 0
value & 8 ~= 0
```

组合多个不同状态使用位或：

```lua
local value = 4 | 1024  -- 1028：玩家+反转
```

因为这些状态位互不重复，不同位组合时 `4 + 1024` 也得到 `1028`；但表达状态组合时推荐 `|`。

## 9. 优先使用 luna 已拆好的字段

常用状态不必每次经过本模块：

```lua
if u.dead then ... end
if u.poison then ... end
if u.paralysis then ... end
if u.sleep then ... end
if u.stone then ... end
if u.drunk then ... end
if u.confuse then ... end
if u.hide then ... end
```

`status.lua` 主要用于：

- 显示完整状态文本；
- 处理 luna 没有单独拆成布尔字段的状态；
- 按中文名称做通用状态判断；
- 编写状态调试、统计和筛选工具。

## 10. 易错点

1. **不要用 `value == 8` 判断中毒**：`12` 也包含中毒，但它是“玩家+中毒”。
2. **不要用位或 `|` 判断状态**：位或用于组合，判断使用 `status.is()` 或位与 `&`。
3. **未知位会被忽略**：如果服务器使用模块表之外的新状态位，`names()` 不会为它编造名称。
4. **非数字输入返回 `nil`**：调用 `name()` 前先确认 `u.status` 存在。
5. **高位状态受服务端配置影响**：表中有定义，不代表当前服务器一定启用了该功能。
