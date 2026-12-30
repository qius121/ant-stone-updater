# petbook.lua 使用说明

`petbook.lua` 是宠物图号 `grano` 与宠物原始品种名称的双向查询模块。

它判断的是宠物的**图号/品种**，不是玩家后来修改的名字。例如一只被改名为“战斗主力”的乌力，仍然可以通过 `petbook.is(pet[1], "乌力")` 识别出来。

## 1. 加载模块

```lua
local book = require("data.petbook")
```

模块不会自动打印，也不会创建全局变量。每次 `require` 返回同一个模块表。

## 2. 接口速查

| 接口 | 作用 | 成功返回 | 未找到/不适用 |
|---|---|---|---|
| `book.name(grano)` | 按图号查品种名 | 字符串 | `nil` |
| `book.granos(name)` | 按品种名查全部图号 | 图号数组的新拷贝 | `nil` |
| `book.is(ent, name)` | 判断单位是否属于指定品种 | `true` / `false` | `false` |
| `book.byGrano` | 图号到名称的原始映射表 | 表 | 查不到为 `nil` |
| `book.byName` | 名称到图号数组的原始映射表 | 表 | 查不到为 `nil` |

## 3. 按图号查名称

```lua
local book = require("data.petbook")

con(book.name(100250))  -- 乌力
con(book.name(100251))  -- 乌力乌力
con(book.name(0))       -- nil，未知图号
```

读取战场单位的品种：

```lua
local book = require("data.petbook")

for pos = 0, 19 do
    local u = battle[pos]
    if u then
        local grano = u.modelid or u.grano
        con(u.name, grano, book.name(grano))
    end
end
```

注意：战场单位使用的图号字段通常是 `modelid`；宠物栏实体使用 `grano`。以实际表内字段为准。

## 4. 按名称查全部图号

同一个品种名可能对应多个图号，所以返回的是数组，而不是单个数字：

```lua
local book = require("data.petbook")

local list = book.granos("乌力")
if list then
    for i = 1, #list do
        con(i, list[i])
    end
else
    con("没有这个名字")
end
```

返回结果是一个**新表**。修改它不会污染模块内的原始数据：

```lua
local a = book.granos("乌力")
local b = book.granos("乌力")

a[1] = 0
con(b[1])  -- 仍是原来的图号
```

## 5. 判断宠物品种

```lua
local book = require("data.petbook")

if book.is(pet[1], "乌力") then
    con("第一只宠物是乌力")
end
```

`book.is(ent, name)` 要求：

- `ent` 是表；
- `ent.grano` 有有效图号；
- `name` 必须和图鉴中的品种名完全一致。

以下情况都返回 `false`，不会报错：

```lua
book.is(nil, "乌力")
book.is({}, "乌力")
book.is(pet[1], "不存在的品种")
```

遍历宠物栏，找出指定品种：

```lua
local book = require("data.petbook")

for i = 0, 4 do
    local p = pet[i]
    if p and book.is(p, "乌力") then
        con("找到乌力，宠物栏索引:", i)
    end
end
```

## 6. 直接使用双向表

### `byGrano`：图号 → 名称

```lua
con(book.byGrano[100250])  -- 乌力
```

与 `book.name()` 等价，函数写法更适合统一处理查询逻辑。

### `byName`：名称 → 图号数组

```lua
local list = book.byName["乌力"]
if list then
    con("第一个图号:", list[1])
end
```

`byName` 和 `byGrano` 是模块暴露的**原始表**，应当只读。若需要修改返回的图号列表，请使用 `book.granos(name)` 获取拷贝。

## 7. 组合示例：按品种筛选战场宠物

```lua
local book = require("data.petbook")

for pos = 0, 19 do
    local u = battle[pos]
    if u and not u.player and u.modelid then
        local kind = book.name(u.modelid)
        if kind then
            con("位置:", pos, "当前名字:", u.name, "品种:", kind)
        end
    end
end
```

这里不能用 `book.is(u, "乌力")` 代替所有场景，因为 `is()` 固定读取 `ent.grano`；战场单位如果只有 `modelid`，应先查 `book.name(u.modelid)`，或自行比较图号。

## 8. 易错点

1. **名称必须完全匹配**：不支持模糊搜索，也不会自动匹配玩家改名。
2. **一个名称可以有多个图号**：所以 `granos()` 和 `byName[name]` 都是数组。
3. **图号不是宠物栏索引**：`grano` 是品种造型编号，`pet[i]` 的 `i` 是栏位。
4. **`is()` 固定读取 `grano`**：战场表通常使用 `modelid`，不要混用字段。
5. **查询失败返回 `nil` 或 `false`**：使用前应判断，不要把 `nil` 直接拼进字符串。
