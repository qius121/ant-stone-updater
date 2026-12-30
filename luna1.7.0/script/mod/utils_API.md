# Utils 工具库（表名 `ut`）

> Luna-Assa 专用基础功能函数库

**版本:** 1.1.0 | **作者:** eric | **授权:** MIT
---

## 目录

- [功能索引](#功能索引)
- [API 参考](#api-参考)
  - [移动与寻路](#移动与寻路)
  - [物品与制作](#物品与制作)
  - [角色与宠物](#角色与宠物)
  - [对话与交互](#对话与交互)
  - [队伍与方向](#队伍与方向)
  - [等待判断](#等待判断)
  - [条件判断](#条件判断)
  - [工具函数](#工具函数)
  - [系统控制](#系统控制)
  - [交易相关](#交易相关)
  - [宠物邮件](#宠物邮件)
- [资料结构](#资料结构)
- [使用范例](#使用范例)

---

## 功能索引

| 分类 | 函数 |
|---|---|
| 移动寻路 | `move`, `chmap`, `go_home` |
| 物品制作 | `buy`, `cook`, `make`, `bag`, `puton`, `split_name`, `get_idx`, `sell_item`, `put_item`, `get_item`, `item_ren` |
| 角色宠物 | `skup`, `rename`, `create`, `delete`, `add_hp`, `find_pskill` |
| 对话交互 | `btn`, `menu`, `say`, `cls`, `switch`, `dir` |
| 等待判断 | `waitsay`, `waitdlg`, `waitmap`, `waitpos`, `waititems`, `waitpets`, `waitteam`, `waitfight`, `waitnormal`, `wtc` |
| 条件判断 | `iffight`, `ifnormal`, `ifmaps`, `ifpos`, `ifpets`, `ifitems`, `ifdlg`, `ifsay`, `ifteam`, `ifc` |
| 工具函数 | `contains`, `has`, `find`, `split`, `get_nums`, `f`, `cout`, `format`, `unit` |
| 系统控制 | `delay`, `game`, `world`, `logback`, `chgid`, `task_log`, `get_host`, `get_sub`, `send_rep` |
| 交易相关 | `trade`, `accept` |
| 宠物邮件 | `pmail` |

---

## API 参考

### 移动与寻路

#### `ut:move(x, y, time)`

移动到指定座标（单图内，可能被障碍阻挡）。

| 参数 | 类型 | 预设值 | 说明 |
|---|---|---|---|
| `x` | number | - | 目标 X 座标 |
| `y` | number | - | 目标 Y 座标 |
| `time` | number | 10000 | 超时时间（毫秒） |

**返回值:** `boolean` - 成功返回 `true`，超时返回 `false`

```lua
-- 移动到座标 (100, 200)，最多等待 5 秒
ut:move(100, 200, 5000)
```

---

#### `ut:chmap(mapid, time)`

等待地图切换完成（每 100ms 查一次 `char.map`）。

| 参数 | 类型 | 预设值 | 说明 |
|---|---|---|---|
| `mapid` | number | - | 目标地图 ID |
| `time` | number | 5000 | 超时时间（毫秒） |

**返回值:** `boolean` - 到达目标地图返回 `true`，超时返回 `false`

```lua
ut:chmap(1400, 8000)
```

---

#### `ut:go_home(mapid, x, time)`

反复调用 `logback(1)` 回记录点，直到人物坐标满足条件（本函数不返回，条件满足后 `return`）。

| 参数 | 类型 | 预设值 | 说明 |
|---|---|---|---|
| `mapid` | number | 2000 | 目标地图 ID |
| `x` | number | 89 | 目标 X 坐标（与 `mapid` 一起判定） |
| `time` | number | 300 | 每次回点后的等待间隔（毫秒） |

**返回值:** 无

```lua
ut:go_home(2000, 89, 500)
```

---

### 物品与制作

#### `ut:buy(name, n, dlgid, npcid)`

购买物品。

| 参数 | 类型 | 预设值 | 说明 |
|---|---|---|---|
| `name` | string/number | - | 物品名称或索引 |
| `n` | number | 1 | 购买数量 |
| `dlgid` | number | 自动 | 对话框 ID |
| `npcid` | number | 自动 | NPC ID |

**返回值:** `boolean`

```lua
-- 按名称购买 5 个
ut:buy("回复药", 5)

-- 按索引购买
ut:buy(3, 10)
```

---

#### `ut:cook(name1, name2, name3, name4, name5)`

料理制作（至少需要 2 种材料）。

| 参数 | 类型 | 说明 |
|---|---|---|
| `name1-5` | string/number | 材料名称、说明（模糊）或背包位置（原生槽位 9-23，兼容旧写法 1-8） |

**返回值:** `boolean`

```lua
ut:cook("肉", "香草")
ut:cook(10, 11, 12)  -- 使用背包位置(原生槽位 9-23)
```

---

#### `ut:make(name1, name2, name3, name4, name5)`

加工制作（参数同 `cook`）。

```lua
ut:make("木材", "石头")
```

---

#### `ut:bag(idx_name, mode)`

随身仓存取。

| 参数 | 类型 | 说明 |
|---|---|---|
| `idx_name` | string/number | 存：物品名称或背包槽位（原生 9-23，兼容旧写法 1-8）；取：随身仓位置（1 起） |
| `mode` | number | nil=存入，-1=取出 |

**返回值:** `boolean`

```lua
-- 存入背包第 13 格物品(原生槽位)
ut:bag(13)

-- 取出随身仓第 1 个位置的物品
ut:bag(1, -1)

-- 按名称存入
ut:bag("回复药")
```

---

#### `ut:puton(pet_idx, idx1, idx2)`

穿脱宠物装备。

| 参数 | 类型 | 说明 |
|---|---|---|
| `pet_idx` | number | 宠物索引（0-4） |
| `idx1` | number | 来源位置（宠装 0-6，背包 9-23） |
| `idx2` | number | 目标位置 |

```lua
-- 将背包第 9 格装备穿到宠物 0 的第 0 格
ut:puton(0, 9, 0)
```

---

#### `ut:split_name(name)`

把物品名/索引字符串解析成槽位数组（原生槽位 0-8 装备 / 9-23 背包，数字兼容旧写法 1-8、101-109）。

| 参数 | 类型 | 说明 |
|---|---|---|
| `name` | string | `|` 或 `,` 分隔，可混写名称与数字，如 `'羽毛|14|棍棒'` |

**返回值:** `table` - 槽位数组（匹配不到的项会被跳过）

```lua
local idxs = ut:split_name('羽毛|14|棍棒')
```

---

#### `ut:get_idx(name_memo)`

在背包(9-23)里找第一个名称或说明模糊匹配的槽位。

| 参数 | 类型 | 说明 |
|---|---|---|
| `name_memo` | string | 物品名称或说明的模糊字 |

**返回值:** `number/nil` - 原生槽位

```lua
local idx = ut:get_idx('回复')
```

---

#### `ut:sell_item(name_idx, num)`

在商店批量出售（自动说「出售」后逐个发包 67）。

| 参数 | 类型 | 预设值 | 说明 |
|---|---|---|---|
| `name_idx` | string | - | 名称/说明模糊字或槽位，如 `'羽毛,13,飞行'` |
| `num` | number | 1 | 出售数量 |

```lua
ut:sell_item('羽毛|14', 1)
```

---

#### `ut:put_item(name_idx, mode)`

把物品寄放到随身仓（自动说「寄放」后发包 67）。

| 参数 | 类型 | 预设值 | 说明 |
|---|---|---|---|
| `name_idx` | string | - | 名称/说明模糊字或槽位 |
| `mode` | number | 0 | 预留参数 |

```lua
ut:put_item('龙骨|19')
```

---

#### `ut:get_item(name_memo, type, mode)`

从仓库批量取出物品（先说「取」打开仓库列表，再逐个发包 67）。

| 参数 | 类型 | 预设值 | 说明 |
|---|---|---|---|
| `name_memo` | string | - | 名称/说明模糊字，`|` 或 `,` 分隔 |
| `type` | number | 0 | 0=小仓，1-4=大仓 1-4 |
| `mode` | number | 0 | 0=取出，1=只查看不取 |

```lua
ut:get_item('羽毛|龙骨', 0, 0)
```

---

#### `ut:item_ren(idx, name)`

用魔术笔给物品改名（会自动用背包里的「魔术笔」打开改名框，再发包 67）。

| 参数 | 类型 | 说明 |
|---|---|---|
| `idx` | number | 物品原生槽位 |
| `name` | string | 新名称 |

```lua
ut:item_ren(14, '新名字')
```

---

### 角色与宠物

#### `ut:skup(str, num)`

角色加点。

| 参数 | 类型 | 说明 |
|---|---|---|
| `str` | string | 属性名称 |
| `num` | number | 加点数量 |

**属性对照表:**

| 中文 | 英文 |
|---|---|
| 体力 | vit |
| 腕力 | str |
| 耐力 | tgh |
| 速度 | dex |

```lua
ut:skup("速度", 10)
ut:skup("vit", 5)
```

---

#### `ut:rename(name, idx)`

修改角色或宠物副名。

| 参数 | 类型 | 预设值 | 说明 |
|---|---|---|---|
| `name` | string | - | 新名称 |
| `idx` | number | 无参 | 无参=角色；0-4=宠物索引（与核心 `pet[]` 一致） |

```lua
ut:rename("新名字")      -- 改角色名
ut:rename("小黑", 0)     -- 改第 1 只宠物名
```

---

#### `ut:create(idx, name, uid, mid, vit, str, tgh, dex, earth, water, fire, wind, place)`

建立新人物（协议 73，只能在选人物界面调用）。

| 参数 | 类型 | 说明 |
|---|---|---|
| `idx` | number | 人物序号（左 0 / 右 1） |
| `name` | string | 人物名称 |
| `uid` / `mid` | number | 人物图档 / 头像图档（如绿豆女 `100120` / `30600`） |
| `vit` `str` `tgh` `dex` | number | 体力 / 力量 / 耐力 / 敏捷 |
| `earth` `water` `fire` `wind` | number | 四属性点数 |
| `place` | number | 出生地点 1-4 |

```lua
ut:create(1, '新角色', 100120, 30600, 10, 10, 0, 0, 0, 10, 0, 0, 1)
```

---

#### `ut:delete(name, psw)`

删除人物（协议 203，只能在选人物界面调用）。

| 参数 | 类型 | 说明 |
|---|---|---|
| `name` | string | 人物名称 |
| `psw` | string | 该人物的密码 |

```lua
ut:delete('旧角色', '123456')
```

---

#### `ut:add_hp()`

自动补血（使用滋润或治愈精灵/道具）。

```lua
ut:add_hp()
```

---

#### `ut:find_pskill(skillName)`

查找具备特定技能的宠物。

**返回值:** `petIndex, skillIndex` 或 `nil`（索引已减 1 处理）

```lua
local pet_idx, skill_idx = ut:find_pskill("料理")
```

---

### 对话与交互

#### `ut:btn(idx, str)`

点击对话框按钮。

| idx 值 | 行为 |
|---|---|
| `0` | 自动点击（优先顺序：OK > 确定 > 下一页） |
| `0` + `str` | 输入文字并确认 |
| `'-1'` | 上一页 |
| `'1'` | 下一页 |
| `'0'` | 确定 |
| `''` | 取消 |
| `1-8` | 点击对应行索引 |

```lua
ut:btn(0)           -- 自动点击
ut:btn(0, "答案")   -- 输入文字
ut:btn(3)           -- 点击第 3 行
ut:btn('-1')        -- 上一页
```

---

#### `ut:menu(value, idx)`

开启游戏选单。

```lua
ut:menu(208, 1)  -- 开启随身背包
ut:menu(208, 2)  -- 查看活动资讯
```

---

#### `ut:say(text, mode)`

聊天说话（随机颜色）。

| 参数 | 类型 | 预设值 | 说明 |
|---|---|---|---|
| `text` | string | - | 聊天内容 |
| `mode` | number | 0 | 说话方式：0=密语, 1=家族, 2=世界, 3=星球, 4=队伍 |

```lua
ut:say("你好")                  -- 密语
ut:say("组队了", 4)           -- 队伍聊天
ut:say("收材料", 2)           -- 世界聊天
```

---

#### `ut:cls()`

清除聊天画面。

```lua
ut:cls()
```

---

#### `ut:switch(...)`

开关函数，用于控制队伍、密语、家族、世界、对话存储等功能。

```lua
ut:switch("队伍", 1)        -- 开启队伍聊天
ut:switch("密语", 0)        -- 关闭密语聊天
ut:switch("对话存储", 1)     -- 开启对话存储
```

---

### 队伍与方向

#### `ut:dir(idx)`

转向指定方向。

| idx | 方向 |
|---|---|
| 0 | 北（萤幕左上） |
| 1 | 东北 |
| 2 | 东 |
| 3 | 东南 |
| 4 | 南 |
| 5 | 西南 |
| 6 | 西 |
| 7 | 西北 |

```lua
ut:dir(0)  -- 面向北方
```

---

### 等待判断

所有等待函数预设超时时间为 5000 毫秒，返回 `boolean`。

#### `ut:waitsay(str, time)`

等待聊天出现关键字。

```lua
ut:waitsay("组队成功", 10000)
```

---

#### `ut:waitdlg(str, time)`

等待对话框出现（或包含关键字）。

```lua
ut:waitdlg()           -- 等待任意对话框
ut:waitdlg("确认", 3000)  -- 等待包含「确认」的对话框
```

---

#### `ut:waitmap(mapid, time)`

等待到达指定地图。

```lua
ut:waitmap(1400, 10000)
```

---

#### `ut:waitpos(x, y, time)`

等待到达指定座标。

```lua
ut:waitpos(100, 200, 5000)
```

---

#### `ut:waititems(items, time)`

等待背包出现指定物品。

| 参数格式 | 范例 |
|---|---|
| 字串（`|` 分隔） | `"护身|双头|驱散"` |
| 表 | `{"护身", "双头", "驱散"}` |

**返回值:** 物品索引列表 或 `false`

```lua
local idxs = ut:waititems("护身|双头", 5000)
```

---

#### `ut:waitpets(names, time)`

等待拥有指定宠物。

**返回值:** 宠物索引列表 或 `false`

```lua
local idxs = ut:waitpets("小黑|小白", 5000)
```

---

#### `ut:waitteam(name, time)`

等待队伍里出现指定成员名（读 `ut.team[1]`，需先 `ut:switch("队伍", 1)` 存储队伍资讯）。

| 参数 | 类型 | 预设值 | 说明 |
|---|---|---|---|
| `name` | string | - | 队员名称（非字符串直接返回 `false`） |
| `time` | number | 5000 | 超时时间（毫秒） |

**返回值:** `boolean`

```lua
ut:waitteam("队员A", 10000)
```

---

#### `ut:waitfight(time)`

等待进入战斗状态。

```lua
ut:waitfight(10000)
```

---

#### `ut:waitnormal(time)`

等待回到正常状态（非战斗）。

```lua
ut:waitnormal(10000)
```

---

### 条件判断

#### `ut:iffight()`

判断是否处于战斗状态。

**返回值:** `boolean`

```lua
if ut:iffight() then
    print("正在战斗中")
else
    print("处于正常状态")
end
```

---

#### `ut:ifmaps(...)`

判断是否处于指定地图之一。

**返回值:** `boolean`

```lua
if ut:ifmaps(1400, 1401) then
    print("在卡坦村")
end
```

---

#### `ut:ifpos(x, y, range)`

判断是否在指定位置范围内。

**返回值:** `boolean`

```lua
if ut:ifpos(100, 200, 5) then
    print("在目标位置附近")
end
```

---

#### `ut:ifnormal()`

判断是否处于正常状态（非战斗）。

**返回值:** `boolean`

```lua
if ut:ifnormal() then
    print("处于正常状态")
end
```

---

### 工具函数

#### `ut:contains(a, b)`

判断是否包含。

| a 类型 | b 类型 | 说明 |
|---|---|---|
| string | string | 支援 `|` 分隔多关键字 |
| string | table | 匹配任一元素 |
| table | any | 检查表中是否存在该值 |

```lua
ut:contains("hello world", "world")        -- true
ut:contains("hello", "a|e|i")              -- true
ut:contains({"a", "b", "c"}, "b")          -- true
```

---

#### `ut:has(source, patterns)`

判断是否包含（功能同 `contains`）。

```lua
ut:has("hello", "ell")  -- true
```

---

#### `ut:get_nums(str)`

> 18 号 API：提取字符串中的数字组，连在一起的数字合成一个数字（含小数）。

**参数：**

- `str` (string)：源字符串

**返回：** `table` 数字数组，无数字时返回空表。

```lua
local a = ut:get_nums('HP 123/456 坐标 12.5, 7')
-- a = { 123, 456, 12.5, 7 }   (连在一起的数字合并, 支持小数点)
```

#### `ut:find(str, idx1, idx2)`

字串截取（支援负索引与子串定位）。

| 参数类型 | 行为 |
|---|---|
| 数字 | 按索引截取（支援负数） |
| 字串 | 以该子串为界截取 |

```lua
ut:find("hello", 2, 4)           -- "ell"
ut:find("hello", -2)             -- "lo"(从倒数第 2 个字符到结尾)
ut:find("a=123=b", "=", "=")     -- "123"
```

---

#### `ut:split(str, sep)`

分割字串为阵列。

```lua
ut:split("a,b,c", ",")    -- {"a", "b", "c"}
ut:split("hello", "")     -- {"h", "e", "l", "l", "o"}
```

---

#### `ut:f(str, vars)`

格式化字串（类似 Python f-string）。

| 格式 | 说明 |
|---|---|
| `{var}` | 直接输出 |
| `{var:s}` | 字串 |
| `{var:d}` | 整数 |
| `{var:2}` | 保留 2 位小数 |

```lua
local name = "玩家"
print(ut:f("你好 {name}"))  -- "你好 玩家"

local score = 3.14159
print(ut:f("{score:2}", {score = score}))  -- "3.14"
```

---

#### `ut:cout(...)`

万能打印：可一次传入任意多个任意类型的值（表会递归展开），直接输出到 luna 控制台/DBG。

```lua
ut:cout('索引', 14, { a = 1, b = { 2, 3 } })
```

---

#### `ut:format(title)`

生成对齐的标题行（中文按 2 宽、英文/数字按 1 宽计算），用于控制台输出分节。

| 参数 | 类型 | 说明 |
|---|---|---|
| `title` | string | 标题文字 |

**返回值:** `string` - 补齐后的标题行

```lua
print(ut:format('开始执行脚本'))
```

---

#### `ut:unit(name, mode, ignore_map)`

查找周围单位。

> 注意：这是本模块**唯一**仍借用 luna `unit` 表的地方（单位列表由 luna 维护），其余表与函数全部读内存完成。
> 核心 `unit` 是 **ID 键门面表**（`unit[id]`，id 不是 1..n 连续序号）。查找顺序：**先用核心 `unit:find`（C 侧直接遍历，不依赖 `__pairs`）**，再用 `pairs(unit)` 兜底；这样即使 `pairs(unit)` 因环境原因产出 0 条，也能找到。
> 当前图过滤同时接受 `map.id` 和 `char.map`：`unit.mapid` 与 `map.id` 同源于 46C 的 `g_map_id`，`char.map` 是内存图号；快速通道消费 46C 时 `map.id` 可能滞后，所以两个都认。`mapid` 为 0/nil、或 `map.id` 为 0 时不做图过滤。当前图没命中但全表有同名单位时，会打印「跨图命中」并返回，便于确认是过滤问题。

| 参数类型 | 说明 |
|---|---|
| string | 单位名称（模糊匹配 `name`/`fname`；编码不一致时自动用 `gbk2utf8`/`utf82gbk` 再试） |
| number | unitid 或 modelid |

**mode:** `0` 不打印（默认）；`1` 找到后打印详情；`2` 诊断模式，打印 `ut.UNIT_VER`、`char.map`、`map.id`、`unit.n`、`pairs(unit)` 实际条数，以及每个单位的 `id/name/fname/fmname/mapid/model/lv/x/y`，返回 `false`。

**ignore_map:** `true` 时忽略地图过滤，直接按名字全表找；用来判断「找不到」是地图过滤还是名字/遍历问题。

> 诊断三步：
> 1. `cout(ut:ver())`：应为 `2026-12-07d`；不是就说明 mod 没重新加载（脚本开头先 `package.loaded['utils'] = nil` / `package.loaded['mod.utils'] = nil` 再 `require`，或用脚本菜单「重新加载」，或重启 luna）。ASC 混编下字段（`ut.UNIT_VER`）会被投影丢弃，**必须用 `ut:ver()` 函数取值**。
> 2. `ut:unit('老师', 2)`：看 `pairs` 实际条数、NPC 的真实 `name/fname/mapid`。
> 3. `cout(ut:unit('老师', 0, true))`：忽略地图过滤；能出来就是过滤问题，出不来就是名字/表里没有。

**返回值:** 单位资讯表 或 `false`

| 栏位 | 说明 |
|---|---|
| `name` | 名称 |
| `fname` | 副名 |
| `unitid` | 单位 ID |
| `modelid` | 模型 ID |
| `x`, `y` | 座标 |
| `dir` | 方向 |
| `level` | 等级（核心 `lv`） |
| `floor` | 地图 ID（核心 `mapid`，未给时用 `char.map`） |
| `family` | 家族名（核心 `fmname`） |

```lua
local npc = ut:unit("村长")       -- 按名称查找
local monster = ut:unit(1001)     -- 按 ID 查找
if npc then
    print(npc.x, npc.y)
end
```

---

#### `ut:ifsay()`

判断是否有新聊天信息。

**返回值:** `boolean`

---

#### `ut:ifdlg()`

判断是否有对话框。

**返回值:** `boolean`

---

#### `ut:ifteam()`

判断是否在队伍中。

**返回值:** `boolean`

---
#### `ut:ifpets(names)`

判断是否拥有某宠物（名称或副名模糊匹配，`|` 分隔多个）。

**返回值:** `boolean`

```lua
ut:ifpets("小黑|小白")
```

---
#### `ut:ifitems(names, mode)`

判断背包/身上是否有某道具（名称或说明模糊匹配，`|` 分隔多个）。

| 参数 | 类型 | 预设值 | 说明 |
|---|---|---|---|
| `names` | string | - | 名称/说明模糊字，`|` 分隔 |
| `mode` | number | 0 | 0=只查背包(9-23)，-1=只查装备(0-8)，1=两者都查 |

**返回值:** `boolean`

```lua
ut:ifitems("回复|龙骨")
ut:ifitems("棍棒", -1)  -- 只看身上装备
```

---

### 系统控制

#### `ut:delay(t)`

延迟指定毫秒数。

```lua
ut:delay(1000)  -- 延迟 1 秒
```

---

#### `ut:game()`

取得游戏状态值。

```lua
local state = ut:game()
```

---

#### `ut:world()`

取得世界状态值。

**状态对照表:**

| world | game | 说明 |
|---|---|---|
| 1 | 2 | 帐密介面 |
| 2 | 2 | 选主线路 |
| 2 | 3 | 选分线路 |
| 3 | 11 | 选择人物 |
| 4 | 3 | 建立人物 |
| 4 | 12 | 角色设置 |
| 4 | 21 | 选出生村 |
| 9 | 3 | 游戏中 |

---

#### `ut:logback(model)`

登出或回记录点。

| model | 行为 |
|---|---|
| 0 | 登出 |
| 1 | 回记录点 |

```lua
ut:logback(1)  -- 回记录点
```

---

#### `ut:task_log(name)`

查询任务日志进度（发包 121 后按任务名模糊匹配，打印并返回状态文字）。

| 参数 | 类型 | 说明 |
|---|---|---|
| `name` | string | 任务名称（模糊匹配） |

**返回值:** `string/nil` - 状态文字（无记录时返回「未开始」，找不到任务返回 `nil`）

```lua
local status = ut:task_log("成人仪式")
```

---

#### `ut:get_host()`

读取当前主机（服务器序号）。

**返回值:** `number` - 0,1,2,... 服务器序号（读内存 `0x455EF28`）

```lua
print('主机序号', ut:get_host())
```

---

#### `ut:get_sub()`

读取当前副机名（服务器名，自动截掉「服务器」及其后面的内容）。

**返回值:** `string`

```lua
print('服务器', ut:get_sub())
```

---

#### `ut:send_rep()`

清屏后发包查询人物声望（协议 94）。

```lua
ut:send_rep()
```

---

#### `chgid(account, password, host, sub, person)`

同步换号登录：退登 → 写账密 → 设主机/副机/人物 → 改主机后重写账密 → 勾自动登录 → 等进图。
加载 `mod.utils` 后既可用全局 `chgid(...)`，也可用 `ut.chgid(...)`。

| 参数 | 类型 | 说明 |
|---|---|---|
| `account` | string | 账号，非空，≤31 字节 |
| `password` | string | 密码，非空，≤31 字节 |
| `host` | number | 主机下拉索引，**0 基** |
| `sub` | number | 副机下拉索引，**0 基** |
| `person` | number | 人物下拉索引，**0 基** |

**返回值:** `ok:boolean, err:string` — 成功为 `true, 'ok'`，失败为 `false, 'err_*'`。

**行为与超时：**
- 起始状态只接受游戏内（`GAME=3, WORLD=9/10`）或账密页（`GAME=2, WORLD=1`），其他状态直接报错。
- 游戏内先关自动登录，再 `send(81,0)` + `send(87,'hoge')`，写 `WORLD=7`、`GAME=0`，等账密页（5 秒）。
- 设主机后等 500ms 再设副机（主机联动重填副机列表）；每个下拉最多重试 3 次。
- 总超时 60 秒；账密页 `2/1`、选线 `3/2`、选人 `11/3` 各阶段卡住 8 秒分别报错。

**失败码：**

| err | 含义 |
|---|---|
| `err_bad_account` / `err_bad_password` | 账号/密码不是非空字符串 |
| `err_account_too_long` / `err_password_too_long` | 超过 31 字节 |
| `err_bad_host` / `err_bad_sub` / `err_bad_person` | 不是非负整数 |
| `err_bad_start_<g>_<w>` | 起始状态不对（附 GAME_WORLD） |
| `err_set_auto_off` | 关自动登录失败（重试 3 次） |
| `err_logout_write` | 写退登状态失败 |
| `err_logout_timeout_<g>_<w>` | 5 秒内没回到账密页 |
| `err_account_write` / `err_password_write` | 首次写账密失败 |
| `err_account_verify` / `err_password_verify` | 首次回读不一致 |
| `err_set_host` / `err_set_sub` / `err_set_person` | 下拉设置失败（各重试 3 次） |
| `err_account_rewrite` / `err_password_rewrite` | 改主机后重写账密失败 |
| `err_set_auto_on` | 勾自动登录失败（重试 3 次） |
| `err_stuck_2_1` | 停在账密页 8 秒，没自动起号 |
| `err_stuck_3_2` | 停在选主线路 8 秒 |
| `err_stuck_11_3` | 停在选人物 8 秒 |
| `err_timeout_<g>_<w>` | 60 秒总超时（附最后状态） |

```lua
local ut = require('mod.utils')

-- 换到 账号 acct01 / 密码 pass01 / 主机2 / 副机1 / 人物0
local ok, err = chgid('acct01', 'pass01', 2, 1, 0)
if ok then
    cout('换号完成')
else
    cout('换号失败:', err)
end
```

---

### 交易相关

两个号之间自动交易：一个负责发起，一个负责接受。交易开关会自动补齐，
物品和宠物按槽位指定，一次可以放多个。

#### `ut:trade(name, items, pets, gold, time)`

发起交易：按名字模糊找到对方、走到他旁边并面向他，然后把自己指定的
物品 / 宠物 / 石币放上去并确认，等对方确认后完成交换。

| 参数 | 类型 | 预设值 | 说明 |
|---|---|---|---|
| `name` | string | - | 对方名字，模糊匹配（显示名或自由名包含即可） |
| `items` | number / string / table | 无 | 物品槽位 **9-23**；可写 `9`、`'9,10'`、`'9\|10'`、`{9,10}`、物品名或 `'all'` |
| `pets` | number / string / table | 无 | 宠物槽位 **0-4**；可写 `0`、`'0,2'`、`{0,2}`、宠物名或 `'all'` |
| `gold` | number / string | 0 | 石币数量；`'all'` 表示身上全部；0 或 nil 表示不放 |
| `time` | number | 15000 | 等待对方响应的超时（毫秒） |

**返回值:** `boolean` — 流程是否走完；实际是否成交以游戏里的系统提示为准。

#### `ut:accept(name, items, pets, gold, time)`

接受交易：**先启动这个，进入待命循环**等对方发起，再把自己指定的东西
放上去并确认。参数含义与 `ut:trade` 完全相同，只是角色相反。

| 参数 | 类型 | 预设值 | 说明 |
|---|---|---|---|
| `name` | string | - | 对方名字，模糊匹配；用来确认来交易的确实是这个人 |
| `items` | number / string / table | 无 | 自己要放的物品槽位 **9-23**，写法同 `ut:trade` |
| `pets` | number / string / table | 无 | 自己要放的宠物槽位 **0-4**，写法同 `ut:trade` |
| `gold` | number / string | 0 | 自己要放的石币；`'all'` 表示身上全部 |
| `time` | number | 300000 | 等待对方发起交易的时长（毫秒）；`0` 表示一直等 |

**返回值:** `boolean`

**使用前提**

- 双方在同一张图、相隔一格，且都不在战斗 / 组队 / 摆摊状态。
- 接受方预先站到发起方面前；发起方会自己走过去并转向。
- 交易开关会自动补齐，已开时不改动，也不影响其它开关。
- **双开顺序：先跑接受方脚本，再跑发起方脚本。**

```lua
-- A 号（发起）：给 9、10 格物品 + 0 号宠 + 1000 石币
ut:trade('B号', '9,10', '0', 1000)

-- B 号（接受）：先启动待命，给 500 石币
ut:accept('A号', nil, nil, 500)

-- 一直待命，直到有人来交易（time = 0）
ut:accept('A号', 'all', nil, 0, 0)
```

---

### 宠物邮件

给名片（`addr` 表）里的人寄道具。一次宠邮 = 一只宠带一个道具；指定多个道具就寄多封，
收件人、宠物、道具三个列表**各自轮换**，每封之间隔 7 秒（服务端限制 2 秒，宠物还要跑一趟）。

#### `ut:pmail(name_idx, item, pet)`

| 参数 | 类型 | 预设值 | 说明 |
|---|---|---|---|
| `name_idx` | number / string / table | 无 | 收件人：数字先按 `addr` 索引（1 基）取且该槽须在线，不是则退回名字模糊片段，再找不到就跳过；支持多个（`1\|2`、`{'小明','小红'}`），挨个轮换 |
| `item` | number / string / table | 无 | 要寄的道具：槽位 **9-23**（兼容旧写法 1-8 自动 +8）或名字/说明模糊片段；支持多个，**寄几封由道具数决定** |
| `pet` | number / string / table | 无 | 跑腿的宠物：槽位 **0-4** 或名字/称号模糊片段；支持多个，挨个轮换 |

**返回值:** `number` — 实际发出的封数；解析不到收件人 / 道具 / 宠物时返回 `0`。

> **重要：三个参数的索引基准不一样，别混用**
>
> | 参数 | 基准 | 有效范围 | 要点 |
> |---|---|---|---|
> | `name_idx` | **1 基** | 1–80 | `addr` 表下标；数字先按索引取且该槽须在线（`online>0`），否则退回名字模糊找；内部自动 `slot-1` 转成发包用的 0 基格号 |
> | `item` | **0 基** | 0–23 | item 表下标（0–8 装备、9–23 背包）；**传 1–8 会被自动 +8 变成 9–16**（兼容旧写法），不是纯 0 基语义 |
> | `pet` | **0 基** | 0–4 | pet 表下标；`2` 是第 3 只宠 |
>
> - **收件人解析顺序**：先判断每段是不是数字 → 是数字就先试 `addr[该数字]`，且该槽必须在线（`online>0`）才采纳 → 否则退回按名字模糊找 → 再找不到就跳过。所以 `'3'` 现在优先指第 3 张名片；只有第 3 张离线时才会去找名字含 "3" 的人。
> - 超出范围的数字会被**静默跳过**（例如 `1011`），既不报错也不发信；写多个时务必检查逗号是否漏写。
> - 推荐写法：`ut:pmail({2,3}, '10,11,12,13,18', {2,3,4})` → 第 2、3 张名片，背包 10–13/18 格，第 3/4/5 只宠。

**说明**

- 收件人取自 `addr` 表（登录后自动下发的名片匣）。数字按 1 基索引优先、且只发给在线的人；不在线或不是数字就按名字片段模糊找，都找不到就跳过。内部自动转成发包用的 0 基格号。
- 道具 0-8 是装备位，不能寄；请填背包 9-23。
- 三个参数都支持「单个数字 / 名字片段 / `|`、`,` 或 `;` 分隔 / 数组」混写；重复的目标会自动去重。
- 寄件需要对方在线、且不在战斗 / 交易 / 骑宠等状态；失败提示以游戏内文字为准。

```lua
-- 给名片第 1 个人寄 16 格道具，用 0 号宠跑
ut:pmail(1, 16, 0)

-- 给「小明」寄红药水和弓，小宠大宠轮流跑（共 2 封）
ut:pmail('小明', '红药水|弓', '小宠|大宠')

-- 给名片第 1、2 个人各寄 3 样道具，收件人/宠物/道具一起轮换（共 3 封）
ut:pmail({1, 2}, '9|16|20', {0, 2})

-- 字符串数字也按索引走（这些人都在线时）：第 3、1、2 张名片轮换
ut:pmail('3,1,2', '13,11,15,12,18', '3,2,1,4')
```

---

## 资料结构

### ut.team（队伍资讯）

```lua
ut.team.size      -- 队伍人数
ut.team[1].valid  -- 第 1 位是否有效
ut.team[1].name   -- 第 1 位名称（队长）
```

### ut.chat（聊天记录）

```lua
ut.chat[1]  -- 第 1 条聊天内容
ut.chat[20] -- 第 20 条聊天内容（最多 20 条）
```

### ut.dialog（对话框资讯）

```lua
ut.dialog.valid  -- 是否有对话框
ut.dialog.id     -- 对话框 ID
ut.dialog.npc    -- NPC ID
ut.dialog.btn    -- 按钮类型
ut.dialog[1]     -- 第 1 行内容（有效范围 1..ut.dialog.max_index，当前 50 行）
ut.dialog.data   -- 全部行用 \n 拼接后的完整文本
ut.dialog:close() -- 关闭当前对话框(直接清内存标志, 不依赖 luna)
```

**按钮类型值:**

| 值 | 按钮 |
|---|---|
| 1 | OK |
| 2 | CANCEL |
| 4 | 确定 |
| 8 | 取消 |
| 16 | 上一页 |
| 32 | 下一页 |
| 64 | 输入框 |

### ut.magic（精灵资讯）

```lua
ut.magic[1].flag  -- 标志位
ut.magic[1].name  -- 名称
ut.magic[1].mp    -- MP 消耗
ut.magic[1].memo  -- 说明
```

### ut.petskill（宠物技能）

```lua
ut.petskill[1][1].name  -- 第 1 只宠物第 1 个技能名称
ut.petskill[3][5].name  -- 第 3 只宠物第 5 个技能名称
```

### ut.equip（宠物装备）

```lua
ut.equip[601].flag  -- 头套标志
ut.equip[601].name  -- 头套名称
ut.equip[601].memo  -- 头套说明
```

| ID | 部位 |
|---|---|
| 601 | 头套 |
| 602 | 翅膀 |
| 603 | 牙套 |
| 604 | 胸甲 |
| 605 | 背甲 |
| 606 | 爪套 |
| 607 | 脚防 |

---

## 使用范例

### 基础脚本框架

```lua

-- 等待进入游戏
repeat
    sleep(100)
until ut:world() == 9

-- 先切到目标地图, 再走到座标
ut:chmap(1400, 15000)
ut:move(100, 200, 8000)
ut:btn(1)
```

### 自动补给脚本

```lua

local function resupply()
    -- 回村
    ut:logback(1)
    ut:waitmap(1400, 10000)
    
    -- 找商人购买(先走到商人旁再对话)
    ut:move(100, 100, 5000)
    ut:say('老板', 0)
    ut:waitdlg('购买', 5000)
    ut:buy("回复药", 10)
    ut:btn('')  -- 取消关闭
    
    -- 补血
    ut:add_hp()
end
```

### 自动组队脚本

```lua

-- 队长脚本: 等队员进队(先 switch 刷新 ut.team)
ut:switch("队伍")
ut:waitteam("队员A", 30000)

-- 队员脚本: 等自己被拉进队伍
repeat
    sleep(1000)
until ut:ifteam()
```

---

#### `ut:ver()`

> 67 号 API：取模块版本号。返回字符串，如 `2026-12-07d`。
> 版本号写在函数体内，ASC 混编模式下字段（`ut.UNIT_VER`）会被投影丢弃，用函数取值最可靠。

```lua
cout('VER=', ut:ver())  -- VER= 2026-12-07d
```

#### `ut:ifc(cond, ...)` / `ut:wtc(cond, time, ...)`

> 68/69 号 API：**通用条件原语**（Condition Primitives）。`ifc` 是谓词求值器（Predicate Evaluator，判一次），`wtc` 是轮询等待器（Polling Waiter，等到真）。
>
> 它们与 `if*` / `wait*` 家族的区别：家族函数把条件写死在函数里（`ifitems` 只查物品、`waitpos` 只等坐标），原语把条件本身变成可传入的参数，因此能组合、存表、传参。原语不绑定任何业务，可调用已有的 `if*` / `wait*` 同类函数。

**cond 三种写法：**

- `function`：普通闭包如 `function() return ch.hp < 100 end`，最灵活；也可以是 **ut 的方法引用**如 `ut.ifitems`（自动识别并补 `self`，后续参数透传）
- `string`：已有 `if*` 函数名，如 `'ifitems'`，后续参数为该函数的参数
- `boolean`：直接 `true` / `false`

**返回值（真值透传）：**

- `ifc`：把 cond 的真值**原样返回**（数字、字符串、表都可以），不再压成纯 boolean。假值返回 `false`/`nil`
- `wtc`：条件成立时返回该真值；超时返回 `false`。可同时知道"等到没"和"等到什么"
- 注意：Lua 里 `0` 是真值，cond 要用 `nil`/`false` 表示失败，不要返回 `0`
- **需要返回多个值时，请打包成表返回**：`ifc`/`wtc` 内部用 `local r = ...` 只接 cond 的**第一个**返回值，直接写 `return a, b` 的话 `b` 会丢失。要带出多个信息（如索引+坐标），写成 `return {i = i, x = p[1], y = p[2]}`

**参数：**

- `wtc` 的 `time`：超时毫秒，默认 10000；`0` 表示无限等待。内部固定 `sleep(10)`

**cond 编写注意事项（重要）：**

cond 的职责是"**马上给出真假（或真值）**"，只做读状态、算数值、调判断函数。以下几条务必遵守：

1. **cond 里只放"立即返回真假"的东西**：可以是 if 家族函数、自定义求值闭包、布尔值；**不要放任何延迟 / 等待 / 移动类 API**（`sleep`、`wait*`、`delay`、`move` 等）。凡是"要花时间等"的都不属于 cond。
2. **不要混用 wait 家族**：wait 家族内部自带 `sleep` 阻塞循环（如 `waitpos`），和 `wtc` 每 10ms 的轮询叠加会造成嵌套等待——超时失控、响应迟钝、错过时机。wait 家族和 `wtc` 是同一层（写死条件的等待器）和通用等待器，直接用 wait 家族即可，不要塞进 cond。
3. **多个 if 家族可以用 `and`/`or` 自由组合**：如 `return ut:ifitems('药') or ch.hp < 30`。字符串写法一次只能调一个函数，要混多个必须用 function 闭包。
4. **支持自定义动态求值函数**：cond 不限于 if 家族，任意闭包都行——读内存、算数值、累加计数都可以：`function() return peek(addr) == 7 end`。自定义闭包走 `cond(...)` 不补 `self`，参数原样展开。
5. **cond 里不产生副作用**：`wtc` 每 10ms 调一次 cond，里面只做读取和判断，不要发包 / 用物品 / 移动 / 改状态；这些动作放到等待成功之后执行。
6. **状态变量用全局**：ASC 混编下跨行的 `local` 会失效，闭包里要跨次累加的计数 / 标志用全局变量。
7. **失败用 `nil`/`false` 表示**：Lua 里 `0` 是真值，cond 想表达"不成立"要返回 `nil` 或 `false`，不要返回 `0`。

分工一句话：**等待交给 `wtc`，判断交给 cond（if 家族 + 自定义求值函数），动作放到等待之后**；三者不互相嵌套。

**示例：**

```lua
if ut:ifc('ifitems', '血瓶', 1) then cout('有血瓶') end
if ut:ifc(ut.ifitems, '血瓶', 1) then cout('有血瓶') end  -- 方法引用,等价上一行
ut:wtc(function() return ch.hp < 100 end, 5000)

-- 真值透传:一次等待同时拿到槽位号
local slot = ut:wtc(function() return ut:get_idx('回血药') end, 8000)
if slot then cout('回血药在槽位', slot) else cout('没找到') end

-- 多个值打包成表返回(直接 return i, p 只会被接住第一个 i)
pts = {{12,13},{16,15},{14,15},{16,18},{16,34},{20,32}}
cond = function()
    for i, p in ipairs(pts) do
        if ut:ifpos(p[1], p[2]) then return {i = i, x = p[1], y = p[2]} end
    end
    return false
end
hit = ut:wtc(cond, 8000)   -- ASC 混编下用全局,不要写 local(跨行会失效)
if hit then cout('到达第', hit.i, '个点:', hit.x, hit.y) else cout('超时未到达') end

-- 自定义动态求值(不调 if 家族,直接读状态计算)
cout(ut:ifc(function() return ch.hp < 30 and ch.mp > 50 end))

-- 闭包状态:连续 3 次低血才算数(防抖),状态变量用全局
hit = 0
cnt_cond = function()
    if ch.hp < 30 then hit = hit + 1 else hit = 0 end
    return hit >= 3
end
ut:wtc(cnt_cond, 3000)

-- 竞速:有药 或 低血,任一成立即返回
ut:wtc(function() return ut:ifitems('药') or ch.hp < 30 end, 8000)
```

## 注意事项

1. **移动超时**: 网络延迟较高时适当增加 `ut:move` 的 `time`
2. **超时设置**: 网路延迟较高时，适当增加超时时间
3. **对话框操作**: 确保对话框已开启再进行按钮操作
4. **记忆体位址**: 游戏更新可能导致位址变更，需对应调整常量
5. **物品索引**: 统一用内存原生槽位 **0-8 装备 / 9-23 背包**；数字入参兼容旧写法：背包 `1-8` 自动 +8、装备 `101-109` 自动映射为 `0-8`
6. **自给自足**: 本模块只用 luna 的原语（`peek/poke/readint/readbyte/readstr/writeint/writestr/send/sleep/timer/print/con/gbk2utf8/utf82gbk`），高层表只读核心 `char` 的少量字段（`x/y/map/dlgid/npcid`，`ut:unit` 另用 `unit` 表）与 mod item 的常量/方法（`it.SLOT_START/it.EQUIP_START/it:idx/it:count/it:empty`）；对话框、骑宠/战宠全部直接读内存，不依赖核心 `dialog/char.ride` 等封装
7. **交易槽位**: `ut:trade` / `ut:accept` 的物品只能用 **9-23**（0-8 是装备位，不能交易），宠物用 **0-4**；一次可指定多个槽位
8. **双开交易**: 先启动接受方 `ut:accept`（会进入待命循环），再启动发起方 `ut:trade`；双方需同图相邻一格，且都不在战斗 / 组队 / 摆摊状态
9. **宠邮索引基准**: `ut:pmail` 三个参数基准不同 —— `name_idx` 是 **1 基**（addr 下标，数字优先且该槽须在线，否则退回名字模糊找）、`item` 是 **0 基**（0-23，传 1-8 会自动 +8）、`pet` 是 **0 基**（0-4）；超范围数字会被静默跳过。三个参数都支持多个并各自轮换，每封间隔 7 秒
