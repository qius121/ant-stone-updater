# Luna 模块 — char.lua API（表名 `ch`）

**版本:** 1.0.0 | **作者:** eric | **授权:** MIT
---

## 目录

- [字段速查表](#字段速查表)
- [字段说明（表格）](#字段说明表格)
- [读取规则与注意事项](#读取规则与注意事项)
- [示例](#示例)

---

## 字段速查表

| 字段 | 含义 | 类型 | 备注 |
|------|------|------|------|
| `id` | 角色唯一 ID | number | 只读 |
| `dir` | 朝向 | number | 0-7 |
| `hp` / `max_hp` | 当前/最大生命值 | number | |
| `mp` / `max_mp` | 当前/最大魔力值 | number | |
| `hpp` / `mpp` | 血/魔 百分比（派生） | string/number | 由 `hp/max_hp` 计算 |
| `lv` / `exp` / `next_exp` | 等级与经验 | number | |
| `vit`,`str`,`tgh`,`dex` | 基础属性 | number | |
| `atk`,`def`,`agi`,`charm`,`luck` | 战斗相关属性 | number | |
| `earth`,`water`,`fire`,`wind`,`stone` | 元素属性/抗性 | number | |
| `fame`,`dp` | 声望 / 点数 | number | |
| `name`,`fname`,`title` | 名称 / 昵称 / 称号 | string | |
| `x`,`y`,`mapid`,`mapname` | 坐标与地图 | number/string | |
| `ride`,`battle` | 骑宠 / 战宠 索引 | number | 内存值 +1 后返回（1 起，0 表示无）；发包要求 0 起时需自行 -1 |
| `dlgid`,`npcid` | 当前对话框 / NPC 的 ID | number | 对话相关，无对话时为 0 |
| `turn`,`skup` | 队伍回合 / 升级点 | number | `turn` 读单字节 |
| `magic[i]` | 精灵（宠物）信息 | table | 返回 `{idx,flag,mp,name,memo}` |

---

## 字段说明（表格）

### 基本定位/识别
| 项目 | 说明 |
|------|------|
| `id` | 角色唯一标识符（数值） |
| `name` / `fname` / `title` | 名称、别名与称号（字符串） |
| `x` / `y` / `mapid` / `mapname` | 地图与坐标信息，用于寻路与定位 |

---

### 属性与状态
| 项目 | 说明 |
|------|------|
| `hp` / `max_hp` / `hpp` | 当前与最大生命，`hpp` 为百分比（源码会格式化） |
| `mp` / `max_mp` / `mpp` | 当前与最大魔力，`mpp` 为百分比 |
| `lv` / `exp` / `next_exp` | 等级与经验数值 |
| `dir` | 角色朝向（0-7） |

---

### 战斗/数值属性
| 项目 | 说明 |
|------|------|
| `vit`,`str`,`tgh`,`dex` | 基础属性（体质/力量/韧性/敏捷） |
| `atk`,`def`,`agi`,`charm`,`luck` | 战斗与辅助属性 |
| `earth`,`water`,`fire`,`wind`,`stone` | 元素属性或抗性值 |

---

### 精灵（magic）与载具
| 项目 | 说明 |
|------|------|
| `magic[i]` | 精灵条目，返回 `{idx,flag,mp,name,memo}`（i=1..5） |
| `ride` / `battle` | 当前骑宠/战宠索引（内存值 +1，1 起，0 表示无）；`send(127, ...)` 等 0 起协议需自行 -1 |

---

## 读取规则与注意事项

- 普通字段通过 `ch.keys` 中的 `offset` 或 `addr` 从内存读取。
- 某些字段为派生字段（如 `hpp`, `mpp`），按 `hp/max_hp*100` 等方式计算与格式化。
- 字段偏移可能随客户端版本变化，建议按只读方式使用并在版本更新后复核。
- `magic_inner_offset` / `skill_inner_offset` 是精灵/技能块内部偏移表（不是可直接读的字段），改版时连同 `keys` 一起核对。
- 避免在运行时直接写入内存字段，可能导致状态不一致或客户端异常。

---

## 示例

```lua
print(ch.name, ch.x, ch.y)
print(string.format('HP: %d/%d (%.1f%%)', ch.hp, ch.max_hp, tonumber(ch.hpp) or 0))
print('精灵1名:', ch.magic[1] and ch.magic[1].name)
```
