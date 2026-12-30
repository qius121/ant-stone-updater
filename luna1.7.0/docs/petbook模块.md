# petbook.lua 使用说明

`petbook.lua` 是宠物图号（`grano`）与宠物品种名称的双向查询模块。

文件位置：`script\data\petbook.lua`

## 1. 加载模块

```lua
local book = require("data.petbook")
```

模块加载后不会自动打印，也不会修改宠物数据，只提供查询表和函数。

## 2. 快速使用

```lua
local book = require("data.petbook")

con(book.name(100250))       -- 乌力
con(book.granos("乌力")[1])  -- 100250
con(book.is(pet[1], "乌力")) -- 战斗宠是否是乌力，true/false
```

## 3. 函数接口

### 3.1 `book.name(grano)`

按宠物图号查询品种名称。

| 参数 | 类型 | 说明 |
|---|---|---|
| `grano` | number | 宠物图号，例如 `100250` |

返回：

- 找到：字符串形式的品种名称
- 未找到：`nil`

```lua
con(book.name(100250))  -- 乌力
con(book.name(999999))  -- nil
```

适合把宠物列表里的图号转成可读名称：

```lua
for i = 1, 5 do
    local p = pet[i]
    if p and p.grano then
        con(i, p.name, book.name(p.grano) or "未知品种")
    end
end
```

这里 `p.name` 可能是玩家给宠物改的名字，`book.name(p.grano)` 才是图号对应的原品种名。

### 3.2 `book.granos(name)`

按品种名称查询该品种的全部图号。

| 参数 | 类型 | 说明 |
|---|---|---|
| `name` | string | 完整品种名，例如 `"乌力"`，不支持模糊匹配 |

返回：

- 找到：图号数组，即使只有一个图号也返回表
- 未找到：`nil`

```lua
local list = book.granos("乌力")
if list then
    con(list[1])  -- 100250
    con(#list)    -- 该名称对应的图号数量
end
```

不同宠物可能共用同一个品种名称，所以不要假设结果永远只有一个：

```lua
local list = book.granos("克隆人宠")
if list then
    for i = 1, #list do
        con(i, list[i])
    end
end
```

**返回值是新复制的数组**，修改它不会改动模块里的原始 `byName` 表：

```lua
local list = book.granos("乌力")
list[1] = 12345  -- 只修改这次返回的副本
```

### 3.3 `book.is(ent, name)`

判断一只宠物是不是指定品种。

| 参数 | 类型 | 说明 |
|---|---|---|
| `ent` | table | 含 `grano` 字段的宠物表，通常是 `pet[i]` |
| `name` | string | 完整品种名 |

返回：布尔值 `true/false`。

```lua
if book.is(pet[1], "乌力") then
    con("战斗宠是乌力")
end
```

以下情况都返回 `false`：

- `ent` 不是表
- `ent.grano` 不存在
- 品种名不存在
- 图号不属于这个品种

该函数按**图号**判断，不看玩家修改后的宠物名：

```lua
-- 即使把乌力改名为“无敌战神”，只要图号没变，仍然返回 true
con(book.is(pet[1], "乌力"))
```

## 4. 直接读取数据表

### 4.1 `book.byGrano`

结构：`byGrano[图号] = 品种名`

```lua
con(book.byGrano[100250])  -- 乌力
```

一般情况下使用 `book.name(grano)` 即可。

### 4.2 `book.byName`

结构：`byName[品种名] = {图号1, 图号2, ...}`

```lua
local list = book.byName["乌力"]
con(list[1])
```

`byName` 是模块原始数据，**不要直接增删改**。需要修改返回数组时，使用会返回副本的 `book.granos()`。

## 5. 常见实战写法

### 5.1 找出背包中所有乌力

```lua
local book = require("data.petbook")

for i = 1, 5 do
    if book.is(pet[i], "乌力") then
        con("发现乌力，宠物槽:", i, "名字:", pet[i].name)
    end
end
```

### 5.2 显示宠物原名和当前名

```lua
local book = require("data.petbook")
local p = pet[1]

if p and p.grano then
    con("当前名字:", p.name)
    con("原始品种:", book.name(p.grano) or "未知")
    con("图号:", p.grano)
end
```

### 5.3 判断名称是否存在于图鉴

```lua
local book = require("data.petbook")

if book.byName["乌力"] then
    con("图鉴中有乌力")
else
    con("没有这个品种名")
end
```

## 6. 易错点

1. **品种名需要完整一致**：`book.granos("乌力")` 正确，`book.granos("乌")` 不会做模糊搜索。
2. **`granos()` 返回数组**：应写 `book.granos("乌力")[1]`，不要把整个表当数字使用。
3. **改名不影响 `is()`**：它只看 `grano`，不看 `name`。
4. **参数必须是宠物表**：`book.is(pet[1], "乌力")` 正确；`book.is(pet[1].name, "乌力")` 错误。
5. **未收录返回 `nil/false`**：输出前可用 `or "未知品种"` 兜底。
