# status.lua 使用说明

`status.lua` 是战斗单位状态位图工具，用于把 `battle[pos].status` 拆成中文状态名、按名称取状态位值，以及判断单位是否带有某个状态。

文件位置：`script\data\status.lua`

完整的位值对照另见 `docs\人物状态表.md`。

## 1. 加载模块

```lua
local status = require("data.status")
```

模块不会自动打印，也不会创建全局 `stname()`。

## 2. 快速使用

```lua
local status = require("data.status")

con(status.name(1028))        -- 玩家+反转
con(status.name(8))           -- 中毒
con(status.name(0))           -- 无状态
con(status.bit("中毒"))       -- 8
con(status.is(1028, "玩家"))  -- true
con(status.is(1028, "中毒"))  -- false
```

## 3. 函数接口

### 3.1 `status.name(value)`

把一个完整状态值转换成中文状态文本。

| 参数 | 类型 | 说明 |
|---|---|---|
| `value` | number | 原始状态位图，例如 `u.status` |

返回：

- 有状态：按位值从低到高用 `+` 连接的名称
- `value == 0`：`"无状态"`
- 参数不是数字：`nil`

```lua
con(status.name(4))     -- 玩家
con(status.name(6))     -- 死亡+玩家
con(status.name(12))    -- 玩家+中毒
con(status.name(1028))  -- 玩家+反转
con(status.name(1030))  -- 死亡+玩家+反转
```

如果状态值含有模块未登记的更高位，那些位会被忽略，已知名称仍正常返回。

### 3.2 `status.names(value)`

把完整状态值拆成名称数组。

返回：

- 数字参数：新数组；无状态时为空表 `{}`
- 非数字参数：`nil`

```lua
local names = status.names(1028)

con(#names)    -- 2
con(names[1])  -- 玩家
con(names[2])  -- 反转
```

遍历所有状态：

```lua
local names = status.names(u.status) or {}
for i = 1, #names do
    con(i, names[i])
end
```

返回值是新表，可以安全修改，不会影响模块数据。

### 3.3 `status.bit(name)`

按中文状态名取位值。

```lua
con(status.bit("死亡"))  -- 2
con(status.bit("玩家"))  -- 4
con(status.bit("中毒"))  -- 8
con(status.bit("反转"))  -- 1024
con(status.bit("未知"))  -- nil
```

适合需要自行做位运算的场景：

```lua
local poison = status.bit("中毒")
if u.status & poison ~= 0 then
    con(u.name, "中毒了")
end
```

### 3.4 `status.is(value, name)`

判断状态值中是否包含指定状态。

| 参数 | 类型 | 说明 |
|---|---|---|
| `value` | number | 完整状态位图 |
| `name` | string | 完整中文状态名 |

返回：布尔值。状态不存在、名称未登记或 `value` 不是数字时均返回 `false`。

```lua
if status.is(u.status, "剧毒") then
    con(u.name, "需要处理剧毒")
end

if status.is(u.status, "死亡") then
    con(u.name, "已经死亡")
end
```

一次只判断一个状态。多个条件使用 `and/or`：

```lua
-- 同时是玩家并且中毒
if status.is(u.status, "玩家") and status.is(u.status, "中毒") then
    con("人物中毒")
end

-- 中毒或剧毒，满足任意一个即可
if status.is(u.status, "中毒") or status.is(u.status, "剧毒") then
    con("需要解毒")
end
```

## 4. 直接读取数据表

### 4.1 `status.byBit`

结构：`byBit[位值] = 中文状态名`

```lua
con(status.byBit[4])     -- 玩家
con(status.byBit[1024])  -- 反转
```

### 4.2 `status.byName`

结构：`byName[中文状态名] = 位值`

```lua
con(status.byName["中毒"])  -- 8
con(status.byName["石化"])  -- 64
```

### 4.3 `status.bits`

按从低位到高位排列的位值数组，共 31 项：

```lua
for i = 1, #status.bits do
    local bit = status.bits[i]
    con(i, bit, status.byBit[bit])
end
```

这个顺序也是 `name()` 和 `names()` 的输出顺序。

## 5. 战斗中的完整示例

### 5.1 打印全场单位状态

```lua
local status = require("data.status")

for pos = 0, 19 do
    local u = battle[pos]
    if u then
        con(pos, u.name, u.status, status.name(u.status))
    end
end
```

可能输出：

```text
0  玩家甲  12   玩家+中毒
5  乌力    8    中毒
15 敌人宠  1024 反转
```

### 5.2 找出所有中毒或剧毒单位

```lua
local status = require("data.status")

for pos = 0, 19 do
    local u = battle[pos]
    if u and not u.dead then
        if status.is(u.status, "中毒") or status.is(u.status, "剧毒") then
            con("需要解毒:", pos, u.name, status.name(u.status))
        end
    end
end
```

### 5.3 区别人物和宠物

状态位中只有“玩家”位，没有专门的“宠物”位：

```lua
if status.is(u.status, "玩家") then
    con(u.name, "是人物")
else
    con(u.name, "是宠物")
end
```

直接使用引擎拆好的 `u.player` 更简洁：

```lua
if u.player then
    con("人物")
else
    con("宠物")
end
```

## 6. 位运算说明

luna 使用 Lua 5.5.1，可以直接使用 `&` 和 `|`：

```lua
-- 检查状态：位与 &
if u.status & 8 ~= 0 then
    con("中毒")
end

-- 组合状态：位或 |
local value = 4 | 1024  -- 1028 = 玩家+反转
con(status.name(value))
```

不同位值没有重叠时，`4 + 1024` 也能得到 `1028`，但表达组合状态时推荐写 `|`。

## 7. 易错点

1. **传完整状态值**：使用 `status.name(u.status)`，不要传整个单位表 `u`。
2. **状态是位图，不是编号**：`12` 是 `4+8`，表示“玩家+中毒”，不是独立的第十二号状态。
3. **不能用 `==` 判断单个状态**：`u.status == 8` 只在“只有中毒位”时成立，应使用 `status.is()` 或 `u.status & 8 ~= 0`。
4. **名称必须完整**：`status.is(u.status, "毒")` 返回 `false`，应写 `"中毒"` 或 `"剧毒"`。
5. **优先使用现成布尔字段**：`u.dead`、`u.poison`、`u.stone`、`u.player` 等已经由引擎拆好，常用状态不必重复位运算。
