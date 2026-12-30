# Luna 模块 — pet.lua API（表名 `pt`）

**版本:** 1.0.0 | **作者:** eric | **授权:** MIT
---

## 目录

- [API 速查表](#api-速查表)
- [API 详细说明（表格形式）](#api-详细说明表格形式)
- [元表与索引访问说明](#元表与索引访问说明)
- [示例](#示例)

---

## API 速查表

| API | 功能说明 | 返回值 | 备注 |
|-----|----------|--------|------|
| `pt:get_pet_data(idx)` | 获取指定索引宠物基本数据 | `table` | `idx` 0-4；包含 `is_valid,name,fname,idx_offset` |
| `pt:contains(name)` | 判断是否有宠物（模糊匹配） | `boolean` | 无参检查是否有任意宠物 |
| `pt:count(name)` | 宠物计数 | `number` | 可模糊匹配 |
| `pt:idx(name)` | 获取宠物索引 | `number/nil` | 返回 0-4 或 nil |
| `pt:ride_idx()` / `pt:battle_idx()` | 骑宠/战宠索引 | `number/nil` | 返回 0-4；无则 nil |
| `pt:space()` | 剩余宠物空位数 | `number` | 0-5 |
| `pt:power(idx_or_name)` | 计算宠物战力并打印 | `number` | 会输出调试信息 |
| `pt:doff(idx_or_name)` | 丢弃宠物 | `boolean` | 支持索引或模糊名 |
| `pt:chpet(idx,status)` | 设置宠物状态 | `boolean` | `idx` 为 0-4（省略=出战第 1 只空闲/休息宠）；`-1` 上马、`-2` 下马、`-3` 全部休息、`0` 取消战宠（保留参数）；出战 0 号宠用 `pt:chpet(0,'battle')` |
| `pt:auto_chpet(lv)` | 自动换宠练级 | `nil` | 依次切宠，直到每只都达到 `lv` 级 |
| `pt:sell(idx_or_name, dlgid, npcid)` | 出售宠物 | `nil` | 支持多种输入格式，发送协议 |
| `pt:has(name)` | 查询宠物是否存在 | `number/nil` | 返回 0-4 索引或 nil |
| `pt:mail(pet_idx, mail_idx, item_idx)` | 给宠物发送邮件 | `nil` | `pet_idx` 0-4，支持多种参数格式 |
| `pt:attr(idx)` | 获取主属性（地/火/水/风） | `string` | `idx` 0-4 |
| `pt:idx_store(name)` / `pt:get_pet(name)` | 宠物仓查询/取出 | `number/boolean` | 仓库接口；`idx_store` 返回 0-4 仓库槽位 |

---

## API 详细说明（表格形式）

### `pt:get_pet_data`
| 项目 | 说明 |
|------|------|
| 签名 | `pt:get_pet_data(idx)` |
| 参数 | `idx`(number) — 0-4 的宠物位置 |
| 返回 | `table` — 包含 `is_valid,name,fname,idx_offset` |
| 说明 | 读取内存并组装宠物基本信息供上层使用 |

示例:
```lua
local info = pt:get_pet_data(0)
print(info.name, info.is_valid)
```

---

### `pt:contains` / `pt:count`
| 项目 | 说明 |
|------|------|
| 签名 | `pt:contains(target_name)` / `pt:count(target_name)` |
| 返回 | `boolean` / `number` |
| 说明 | `contains` 支持模糊匹配主/副名；`count` 返回匹配数量 |

示例:
```lua
print(pt:contains('小黑'))
print('宠物数量', pt:count())
```

---

### `pt:idx` / `pt:ride_idx` / `pt:battle_idx`
| 项目 | 说明 |
|------|------|
| 签名 | `pt:idx(name_or_nil)` / `pt:ride_idx()` / `pt:battle_idx()` |
| 返回 | `number|nil` |
| 说明 | `idx` 返回指定名字的 0-4 索引或 nil；ride/battle 返回 0-4，无则 nil |

示例:
```lua
local i = pt:idx('伊朵')
print('索引', i)
```

---

### `pt:space` / `pt:power` / `pt:doff`
| 项目 | 说明 |
|------|------|
| 签名 | `pt:space()` / `pt:power(idx_or_name)` / `pt:doff(idx_or_name)` |
| 返回 | `number` / `number` / `boolean` |
| 说明 | `space` 返回空位数；`power` 计算并打印战力；`doff` 丢弃宠物并做校验 |

示例:
```lua
print('空位', pt:space())
pt:power(0)
pt:doff(0)
```

---

### 其它函数（概览）
| 项目 | 说明 |
|------|------|
| `pt:chpet(idx,status)` | 切换/设置宠物状态：`idx`=0-4（省略则出战第 1 只空闲/休息宠）；特殊参数 `-1` 上马、`-2` 下马、`-3` 全部休息、`0` 取消战宠；出战 0 号宠用 `pt:chpet(0,'battle')` |
| `pt:auto_chpet(lv)` | 自动换宠练级：从第 1 只开始，低等级的切到战斗位练到 `lv` 级，全部达标后返回 |
| `pt:sell(idx_or_name, dlgid, npcid)` | 出售宠物，支持字符串/索引/列表等多种输入 |
| `pt:mail(pet_idx, mail_idx, item_idx)` | 给宠物发送邮件（可带附件）；`pet_idx` 为 0-4，`item_idx` 为背包原生槽位 9-23（兼容旧写法 1-8），支持 `|` 与 `a-b` |
| `pt:attr(idx)` | 返回宠物主属性（地/火/水/风） |
| `pt:idx_store(name)` / `pt:get_pet(name)` | 宠物仓查询与取出（需打开仓库界面） |

示例:
```lua
pt:chpet(0,'battle')
pt:sell('小小|伊朵')
pt:mail('0', '3', '17|20')
```

---

## 元表与索引访问说明

- 使用 `pt[i]` (i=0..4) 访问宠物对象，与核心 `pet[]` 的 0 基保持一致；对象支持 `.valid, .name, .fname, .attr, .hp, .lv, .skill[...]` 等。
- `pt.skill` 在无效宠物时返回占位文本，访问 `pt[i].skill[j]` 可读技能名（技能索引 1-7）。
- `pt[i].state` 的 `ride/battle/mail` 判断直接使用协议索引 0-4；`pt:ride_idx()` / `pt:battle_idx()` 返回 0-4，无则 nil。

示例:
```lua
print(pt[0].name, pt[0].skill[1])
```

---

## 使用示例

```lua
-- 列出所有宠物并打印主名
for i = 0,4 do
  if pt[i].valid then print(i, pt[i].name) end
end

-- 卖掉所有名含'小小'的宠物
pt:sell('小小')
```