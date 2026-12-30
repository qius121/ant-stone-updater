# Luna 模块 — item.lua API（表名 `it`）

**版本:** 1.0.6 | **作者:** eric | **授权:** MIT
---

## 概要

`it` 提供对游戏物品（装备栏 0-8 与 背包 9-23，即内存原生槽位）读取与操作的封装：索引访问、计数、丢弃、使用、移动、交换与仓库读取等。

模块通过元表动态返回每格物品的字段：`name`, `memo`, `dura`, `stack`, `valid`。

---

## API 速查表

| API | 功能说明 | 返回值 | 备注 |
|-----|----------|--------|------|
| `ut:contains(str, substr)` | 字符串模糊匹配 | `boolean` | 模块内部用它匹配名称/说明（注意是 `ut` 的方法，不是 `it`） |
| `it:idx(str, n)` | 查找道具索引 | `number/nil` | 返回原生槽位：装备(0-8)、背包(9-23)，n: 0 背包+身上, -1 装备 |
| `it:empty()` | 第一个空格索引 | `number/nil` | 背包范围 9-23，满时返回 `nil` |
| `it:is_full()` | 背包是否已满 | `boolean` | 背包满返回 `true` |
| `it:is_empty()` | 背包是否为空 | `boolean` | 等价于 `not it:is_full()` |
| `it:space()` | 背包空位数 | `number` | 统计 9-23 间空位数量 |
| `it:count(str, n)` | 统计物品数量 | `number` | n: 模式（0/1/-1），详见说明 |
| `it:count_single(idx, str, need_stack)` | 统计单格物品数量 | `number` | 名称/说明不匹配返回 0；装备固定 1 |
| `it:bank(n, mode)` | 个人/家族银行存入或取出石币 | `nil` | mode: 1=个人银行, 2=家族银行 |
| `it:doff(name_or_idx, n)` | 丢弃物品或石币 | `nil` | 支持索引或模糊名、多项 `|` 分隔；`stone` 专用逻辑 |
| `it:swap(idx1, idx2)` | 交换格子道具 | `nil` | 支持背包与装备间交换，协议号23 |
| `it:use(str, target, count)` | 使用道具 | `nil` | 支持跨格子使用、目标为0-5，count 支持 -1(全部) |
| `it:move(str, idx)` | 移动物品到目标空格 | `boolean` | idx 可省（默认第1空位），支持字符串模糊匹配 |
| `it:stone(n)` | 丢/拾 石币 | `nil` | n>0 丢 n 个；n<=0 则拾周边 |
| `it:has(str)` | 是否拥有任何列举物品 | `boolean` | 支持 `|` 分隔多项检查 |
| `it:idx_store(name)` | 仓库中查找物品索引 | `number/nil` | 仓库索引从1开始，未找到返回 `nil` |
| `it:get_item(name)` | 从仓库取物品 | `boolean/nil` | 需在仓库界面打开时调用，成功返回 `true` |

---

## API 详细说明（表格 + 示例）

### `ut:contains`
| 项目 | 说明 |
|------|------|
| 签名 | `ut:contains(str, substr)` |
| 参数 | `str`(string)、`substr`(string) |
| 返回 | `boolean` |
| 说明 | 字符串原生的简单模糊包含检测，内部用 `string.find(..., 1, true)` 实现；`it` 模块内部即用它做匹配 |

示例:
```lua
print(ut:contains('新手棍棒','棍棒')) -- true
```

---

### `it:idx`
| 项目 | 说明 |
|------|------|
| 签名 | `it:idx(str, n)` |
| 参数 | `str`(string 名称或说明片段), `n`(number 可选: 0或nil 背包, -1 装备) |
| 返回 | `number|nil` |
| 说明 | 返回匹配的第一个索引；如未找到返回 `nil`。`n` 指定搜索范围。 |

示例:
```lua
print(it:idx('新手棍棒', 0)) -- 可能返回 9..23(背包) 或 0..8(装备)
```

---

### `it:empty`
| 项目 | 说明 |
|------|------|
| 签名 | `it:empty()` |
| 参数 | 无 |
| 返回 | `number|nil` |
| 说明 | 返回背包中第一个空位索引，若无空位返回 `nil` |

示例:
```lua
print(it:empty()) -- 例如 9 或 nil
```

---

### `it:is_full` / `it:is_empty`
| 项目 | 说明 |
|------|------|
| 签名 | `it:is_full()` / `it:is_empty()` |
| 参数 | 无 |
| 返回 | `boolean` |
| 说明 | `is_full` 背包满返回 true；`is_empty` 返回其相反值 |

示例:
```lua
print(it:is_full(), it:is_empty())
```

---

### `it:space`
| 项目 | 说明 |
|------|------|
| 签名 | `it:space()` |
| 参数 | 无 |
| 返回 | `number` |
| 说明 | 返回背包剩余空位数量（9-23） |

示例:
```lua
print('空位:', it:space())
```

---

### `it:count`
| 项目 | 说明 |
|------|------|
| 签名 | `it:count(str, n)` |
| 参数 | `str`(string 名称或说明片段 或 nil), `n`(number 模式: nil/0/1/-1) |
| 返回 | `number` |
| 说明 | 多模式统计：
- 无参或 `nil`：返回已占背包格子数（不计堆叠）；
- `n=1`：统计背包(9-23)的堆叠总数；
- `n=-1`：统计装备栏(0-8)格数；
- `n=0`：统计身上与背包的格数（不计堆叠）。

示例:
```lua
print(it:count('回复药', 1)) -- 背包中回复药的总堆叠数
```

---

### `it:count_single`
| 项目 | 说明 |
|------|------|
| 签名 | `it:count_single(idx, str, need_stack)` |
| 参数 | `idx`(number 原生槽位)、`str`(string 名称/说明片段)、`need_stack`(boolean 是否返回堆叠数) |
| 返回 | `number` |
| 说明 | 只统计指定格子：名称/说明不匹配返回 `0`；装备(0-8)固定返回 `1`；背包在该格按 `need_stack` 返回堆叠数或 `1` |

示例:
```lua
print(it:count_single(14, '回复药', true))
```

---

### `it:bank`
| 项目 | 说明 |
|------|------|
| 签名 | `it:bank(n, mode)` |
| 参数 | `n`(number 石币数量，负数=取出)、`mode`(number 1=个人银行(默认), 2=家族银行) |
| 返回 | `nil` |
| 说明 | 需先打开对应银行对话框（`ut:switch("银行")`），发包 94：`B|G|数量` / `B|T|数量` |

示例:
```lua
it:bank(1000)      -- 个人银行存入 1000 石币
it:bank(-500, 2)   -- 家族银行取出 500 石币
```

---

### `it:doff`
| 项目 | 说明 |
|------|------|
| 签名 | `it:doff(name_or_idx, n)` |
| 参数 | `name_or_idx`(string 支持 `|` 多项 或 数字原生槽位 0-23；旧写法 101-109 = 装备0-8), `n`(number 要丢的数量) |
| 返回 | `nil` |
| 说明 | 支持：
- 丢指定格子/指定名称（模糊匹配）；
- 支持多项 `|` 分隔，同一次调用可匹配多个目标；
- 对字符串 `'石币'` 或 `'stone'` 使用专用协议：`n>0` 丢币，`n<=0` 拾周围石币；
- 对普通物品发送协议并按重试机制确认是否丢弃成功。

示例:
```lua
it:doff('羽毛|棍棒', 1) -- 丢匹配到的羽毛或棍棒每种1个
it:doff('stone', 500) -- 丢500石币
```

---

### `it:swap`
| 项目 | 说明 |
|------|------|
| 签名 | `it:swap(idx1, idx2)` |
| 参数 | `idx1`/`idx2` (number 原生槽位 0-8 装备 / 9-23 背包；兼容旧写法 101-109) |
| 返回 | `nil` |
| 说明 | 交换两个格子的物品（支持背包与身上交叉），会发送协议号23 |

示例:
```lua
it:swap(103, 23) -- 交换装备2(旧写法103)与背包最后1格(原生23)
it:swap(2, 9)    -- 等价写法: 装备2 与背包第1格
```

---

### `it:use`
| 项目 | 说明 |
|------|------|
| 签名 | `it:use(str, target, count)` |
| 参数 | `str`(number 背包槽位 9-23，兼容旧写法 1-8；或 string 模糊名), `target`(0-5), `count`(number, -1=全部) |
| 返回 | `nil` |
| 说明 | 支持跨格子取用堆叠，按顺序从匹配到的格子取用直到满足 `count`。`target` 默认为 0(自己)。每次使用发送协议号17。 |

示例:
```lua
it:use('回复', 1, 2) -- 给宠物1使用两次回复药
```

---

### `it:move`
| 项目 | 说明 |
|------|------|
| 签名 | `it:move(str, idx)` |
| 参数 | `str`(number 原生槽位 或 string), `idx`(目标索引 可省，原生槽位) |
| 返回 | `boolean` |
| 说明 | 将匹配到的第一个道具移动到目标空格（若 `idx` 为空则移动到第1个空位），内部通过 `it:swap` 实现交换以完成移动。 |

示例:
```lua
it:move('渔村羽毛', 20) -- 将匹配到的渔村羽毛移动到背包第20格
```

---

### `it:stone`
| 项目 | 说明 |
|------|------|
| 签名 | `it:stone(n)` |
| 参数 | `n`(number 可选) |
| 返回 | `nil` |
| 说明 | `n>0` 丢 `n` 个石币；`n<=0` 或无参时拾取周边8方向的石币（发送拾币协议18）。 |

示例:
```lua
it:stone() -- 拾周围石币
it:stone(500) -- 丢500个石币
```

---

### `it:has`
| 项目 | 说明 |
|------|------|
| 签名 | `it:has(str)` |
| 参数 | `str`(string, 多项用 `|` 分隔) |
| 返回 | `boolean` |
| 说明 | 只要拥有任意一项则返回 `true`，用于快速判断是否携带某类物品 |

示例:
```lua
print(it:has('羽毛|药')) -- true/false
```

---

### `it:idx_store` / `it:get_item`
| 项目 | 说明 |
|------|------|
| 签名 | `it:idx_store(name)` / `it:get_item(name)` |
| 参数 | `name`(string) |
| 返回 | `number|nil` / `boolean|nil` |
| 说明 | `idx_store` 在仓库内通过内存读取匹配并返回仓库索引（1起）；`get_item` 发送协议（67）请求取出，需在仓库界面时调用。 |

示例:
```lua
local idx = it:idx_store('赤金石')
if idx then it:get_item('赤金石') end
```

---

## 小贴士与注意事项

- 索引统一为内存原生槽位：**0-8 装备、9-23 背包**（与 luna 的 `it` 表一致）；旧写法 `101-109` 在 `doff/swap/use/move` 中自动映射为装备 `0-8`，`use/move` 的数字 `1-8` 视为旧背包写法自动 +8。
- `it[...]` 通过元表动态返回每格的属性，访问不存在的索引会返回 `nil`。
- 对堆叠数量的统计与使用在 `count`/`use`/`doff` 中有不同语义，使用时注意 `n` 参数代表的模式。
- `doff` 与 `stone` 对石币有特殊协议处理，丢/拾石币与普通道具不同。

---

## 快速示例

```lua
-- 查询背包中回复药数量
print('回复药总数:', it:count('回复', 1))

-- 使用3个某类道具给自己
it:use('至渔村', 0, 3)

-- 丢掉一个索引为12的物品
it:doff('12', 1)

-- 将背包第12格移动到第1个空位
it:move(12)

-- 从仓库取出物品
it:get_item('赤金石')
```