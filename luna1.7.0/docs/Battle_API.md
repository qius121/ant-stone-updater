# 战斗托管（战托）说明文档

## 功能简介

**战斗托管**（下称「战托」）是 Luna 引擎提供的一套「替 assa 决定每回合出什么招」的机制：

> 每个回合服务器把战斗数据发下来（`BC` 包），引擎**自动执行**两个写死位置的 Lua 文件，
> 把文件的**返回值**当成本回合的协议 14 战斗指令发出去，顶掉 assa 原本要发的那一包。

人物的动作由 `script\battle\battle_char.lua` 决定，宠物的动作由 `script\battle\battle_pet.lua` 决定，
两个文件**每回合各执行一次**、**改完保存下一回合立即生效**（每次都重新读盘，不缓存）。

核心设计目标是**只换内容、不影响前后时间**：

- 全程**不吞包、不重发、不重排**，发包路径上**没有任何 `Sleep`**；
- 指令替换发生在 `sendmesg` 的原地，整条包用**游戏自己的** `mkstring`/`mkint` 重建，
  校验和、包长、发送时机全部与原包一致；
- 一切异常（文件缺失、语法错误、运行报错、超 200ms）**一律退回「放行 assa 原包」**，
  这是安全默认值，绝不会因为战托挂了就卡住战斗；
- 只接管 `luna.ini` 白名单 `[battle] take`（默认 `H,J,W`）内的指令，
  逃跑 `E`、防御 `G`、技能 `P`、物品 `I`、捕捉 `T` 等 assa 的状态机原样放行。

一句话：**战托是「换内容」，不是「接管发包」。**

---

## 目录简介

| 章节 | 内容一句话 |
|---|---|
| [功能简介](#功能简介) | 战托是什么、解决什么问题、设计红线 |
| [目录简介](#目录简介) | 本文档结构与各章用途 |
| [战托专用 API 速查](#战托专用-api-速查) | 战托里**只此一份**的函数/变量，一表看完 |
| [battle 表键速查](#battle-表键速查) | 战场数据表 `battle` 的全部键，按来源包分组 |
| [API 详细说明](#api-详细说明) | 交接时序、返回值语义、每个 API 的行为与示例 |
| [battle 表详细说明](#battle-表详细说明) | `BP`/`BC`/`BA` 三个包各写了哪些字段、单位字段逐个解释 |
| [注意事项](#注意事项) | **必读**：所有踩过的坑、红线、易错点 |

配套文档（只读参考，本文不重复展开）：

- `docs\Luna_API.md` —— Luna 通用 API（内存、封包、unit/item/map/char/pet/magic/skill 各表）
- `docs\stoneage_protocol.md` —— 协议字段级说明（协议 14 战斗指令、各数据表）
- `docs\战场位置表.md` —— 协议 14 目标索引 `0..19` + `14/15/16` 的完整含义
- `docs\战斗B封包说明文档.md` —— 收到的 `B` 系列包（`BP`/`BC`/`BA`）字段拆解

---

## 战托专用 API 速查

| 函数 / 变量 | 说明 | 示例 |
|---|---|---|
| `battle_char.lua` | **人物槽**固定文件，返回值 = 本回合人物指令 | `return 'H|13'` |
| `battle_pet.lua` | **宠物槽**固定文件，返回值 = 本回合宠物指令 | `return 'W|3|5'` |
| `redirect(cmd [, pet])` | 手动设人物槽（可第 2 参数同设宠物槽） | `redirect('H|12')` |
| `redirect_pet(cmd)` | 手动设宠物槽，**不影响**人物槽 | `redirect_pet('W|0|12')` |
| `redirected()` | 已实际发出的人物指令数（= 打过的回合数） | `if redirected() > 0 then` |
| `con(...)` | 打到 **Luna 控制台**（不进游戏屏） | `con('turn=', turn)` |
| `print(...)` | 打到**游戏屏幕**（单色） | `print('hp=', hp)` |
| `cout(...)` | 打到**游戏屏幕**（随机色，支持表） | `cout(unit)` |
| `sleep(ms)` | 战托文件内**是空操作**，只打一次提示 | `sleep(1000)` |
| `isbattle()` / `isnormal()` | 是否战斗中，**互为取反** | `if isbattle() then` |
| `WORLD()` / `GAME()` | 两个状态地址的原始值（备用） | `cout(WORLD(), GAME())` |
| `battle` | **战场数据表**（本文档主角），见下 | `battle.enemies` |
| `char.battle` | 战斗宠槽 `0..4`，无战斗宠 `-1` | `pet[char.battle]` |
| `pet[n].skill` | 宠物技能子表，键 `0..n-1`（**0 基**） | `skill[1].name` |
| `magic` / `skill` / `team` | 精灵表 / 人物技能表 / 队伍表 | `magic.n` |
| `cls()` / `clear()` | 清屏 | `cls()` |
| `timer()` | 毫秒计时（普通脚本用；战托内不需要） | `t = timer()` |
| `send(id, ...)` | 发原始封包（**战托里不建议用**） | `send(48, 33)` |
| `recv_packet` | 最新解码的收包字符串 | `cout(recv_packet)` |

> `WORLD()` / `GAME()` 由 Lua 自己判断取值，战托不强制使用；
> 判断「是否在战斗」**永远用 `isbattle()`**，不要读 `battle.inbattle`（见注意事项）。

### 指令格式速查（协议 14）

| 指令 | 含义 | 备注 |
|---|---|---|
| `H|目标` | 普通攻击 | 目标 = 十六进制字面值 |
| `J|装备位|目标` | 放精灵 | 装备位 `0..7` = `magic` 表的 `index` |
| `G` | 防御 | 无参数 |
| `N` | 待机 | 无参数 |
| `W|索引|目标` | 宠物动作 | **索引 = 技能在 `pet[n].skill` 表中的键（0 基）**，不是 `skillid` |
| `P|技能|目标` | 人物技能 | assa 原包，通常不接管 |
| `I|物品|目标` | 用物品 | assa 原包 |
| `T` | 捕捉 | assa 原包 |
| `E` | 逃跑 | assa 原包，**永不接管** |
| `S|n` / `U` / `@` | 换宠 / 退出 / 自动 | assa 原包 |

**目标索引**（详见 `docs\战场位置表.md`）：

| 值 | 含义 |
|---|---|
| `0`-`4` | 我方人物后排（中/左1/右1/左2/右2） |
| `5`-`9` | 我方宠物前排 |
| `A`-`E` | 敌方人物后排 |
| `F`-`13` | 敌方宠物前排 |
| `14` | 我方全体（十进制 20） |
| `15` | 敌方全体（十进制 21） |
| `16` | 全场（十进制 22） |

> **陷阱**：这里的 `14`/`15`/`16` 是**十六进制字面值**，写成 `'14'` 就是「我方全体」；
> 十进制 14 = `E` = 敌方后排右2，完全不是一回事。单位位置同理：`A`=10=敌方后排中。

---

## battle 表键速查

> 表名是 **`battle`**。全局函数 `isbattle()` 是状态判定，**两者不能混**。

### 战场级键（跨包累积）

| 键 | 类型 | 来源 | 说明 |
|---|---|---|---|
| `battle.inbattle` | boolean | `BP`/`BC`/`BA` + `EO` | B 包置 `true`；收到 `EO`（协议8，退出战斗）后 ≤200ms 清回 `false`（20261008 起）。引擎预建为 `false`，战斗外不会是 `nil`。判离场仍推荐 `isbattle()`（内存真值零延迟） |
| `battle.allies` | table | `BC` | 我方单位数组（下标 `1..n`），与 `battle[pos]` **同一张表** |
| `battle.enemies` | table | `BC` | 敌方单位数组（下标 `1..n`），与 `battle[pos]` **同一张表** |
| `battle[0]`..`battle[19]` | table | `BC` | 按位置索引的全量单位表，**每个 BC 先清空再重建** |
| `battle.match` | number | 引擎 | 局数，**1 基**；进战斗第一个 B 包 `+1`、EO/退登清 `0`（服务器不给，引擎自己数） |
| `battle.round` | number | 引擎 | 回合数，**1 基**；`BC` 到就刷新、换局先归 `0` 再 `++` 成 `1`，**回调里读到的就是本回合** |

### `BP` 包（`BP|自己的pos|标志|气力`）

| 键 | 类型 | 说明 |
|---|---|---|
| `battle.me` | number | 自己的战场位置 `0..19`；**首个 `BP` 到达前这个键不存在（读到 `nil`）** |
| `battle.bpflag` | number | 标志字（原始值） |
| `battle.mp` | number | 气力。**实测不可信，不要拿它做判断** |
| `battle.alliemin` / `battle.alliemax` | number | 我方范围，自己 `pos<10` 时 `0/9`，否则 `10/19` |
| `battle.enemymin` / `battle.enemymax` | number | 敌方范围，与上一行互补 |
| `battle.roundtime` | number | 距上一个 `BP` 的毫秒差 ≈ 一回合耗时 |

### `BC` 包（`BC|战场属性|N 组 × 13 字段`）

| 键 | 类型 | 说明 |
|---|---|---|
| `battle.field` | number | 战场属性：`0` 无 `1` 地 `2` 水 `3` 火 `4` 风 |
| `battle.inbattle` | boolean | `true` |

### `BA` 包（`BA|完成位(%X)|回合数(%X)`）

| 键 | 类型 | 说明 |
|---|---|---|
| `battle.round` | number | 回合数，**1 基**（引擎真值，与日志 `#局-回合` 一致；`BA` 在此按服务器值校准） |
| `battle.animflag` | number | 完成位位图 |
| `battle.inbattle` | boolean | `true` |
| `battle[pos].ready` | boolean | 完成位 `bit_n` 为真且 `hp>0` → 该单位本回合**已出手** |

### 单位表字段（`battle[0..19]` / `allies[i]` / `enemies[i]`）

| 字段 | 类型 | 说明 |
|---|---|---|
| `pos` | number | 位置 `0..19`（十进制），**发指令时要转十六进制** |
| `name` / `freename` | string | 名字 / 称号（UTF-8） |
| `modelid` / `level` | number | 造型 / 等级 |
| `hp` / `maxhp` | number | 当前 / 上限血量；**死亡时 `hp` 强制为 `0`** |
| `hpp` | number | 血量百分比 `0..100`（引擎算好） |
| `status` | number | 原始状态字 |
| `valid` | boolean | 有效单位：`modelid>0 && maxhp>0 && level>0 && !hide && !dead` |
| `dead` | boolean | 死亡（`status` bit1） |
| `hide` | boolean | 隐身（bit9） |
| `player` | boolean | 是人物（bit2），`false` = 宠物 |
| `ready` | boolean | 本回合是否已出手（`BA` 到达时按完成位写） |
| `isnew` | boolean | bit0，新入场标志（**可用于判「新一局开始」**） |
| `poison` / `paralysis` / `sleep` / `stone` / `drunk` / `confuse` | boolean | 中毒 / 麻痹 / 睡眠 / 石化 / 酒醉 / 混乱（bit3~bit8） |
| `rideflag` | number | 骑乘标志（十进制原始值） |
| `ridename` | string | 骑宠名（UTF-8） |
| `ridelv` / `ridehp` / `ridemaxhp` | number | 骑宠等级 / 血量 |
| `ridehpp` | number | 骑宠血量百分比 |

---

## API 详细说明

### 1. 交接时序（一回合内发生了什么）

```
  服务器 ──BC包──▶ 收包钩子 b_handle_bc()
                      │  1. 清空 battle[0..19] / allies / enemies
                      │  2. 按 13 字段重建全量单位表
                      │  3. 写 battle.field / battle.inbattle
                      │  4. 置 g_need_bcmd_cb = 1
                      ▼
             回调线程 (lua_trylock 成功后)
                      │  5. 执行 script\battle\battle_char.lua  → 人物槽
                      │  6. 执行 script\battle\battle_pet.lua   → 宠物槽
                      ▼
  assa ──协议14──▶ sendmesg 钩子 detour_sendmesg()
                      │  7. 解出明文（如 "H|13" / "W|0|5"）
                      │  8. 查白名单 [battle] take=H,J,W
                      │  9. 槽有值 → mkstring 重建整条包并发出、清槽
                      │     槽为空 → assa 原包原样发出
                      ▼
                   游戏网络层
```

要点：

- **回调的触发源是 `BC`，不是 assa 的发包**。`BC` 到达时本回合血量刚刷新完，
  所以战托读到的一定是**本回合最新数据**；槽在 assa 发包之前就绪，**第一回合也能接管**。
- 人物、宠物是**先后两个包**，各消费各的槽，互不干扰。
- 每个 `BC` 都会重设两个槽 → 上一回合的旧值不会串到下一回合。
- 回调在 Lua 锁内跑；如果普通脚本正占着锁，回调会 **10ms 后重试**，
  既不阻塞收包、也不阻塞游戏。

### 2. 返回值语义（`bcmd_dofile`）

| 返回值 | 人物/宠物槽 | 控制台摘要 |
|---|---|---|
| **string** | 设成该串 | `'H|13'` |
| **nil** | 清空槽（= 放行 assa 原包） | `nil` |
| **其它类型**（table/number/boolean） | **不动**（保留上一回合的值） | `(..., not a string)` |
| **运行报错**（`lua_pcall` 失败） | **不动** | `(错误串前 100 字)` |
| **文件缺失 / 语法错误** | **不动** | `(错误串前 100 字)` |
| **超过 200ms** | **不动** | `(battle file exceeded 200ms)` |

**关键**：出错时**不会给槽赋值**，所以 assa 的原包照常发出 —— 表现为「lua 好像没生效」。
排查时先看控制台有没有括号包起来的错误串，再去改脚本，不要去怀疑时序。

### 3. `redirect(cmd [, pet])` / `redirect_pet(cmd)` / `redirected()`

| 函数 | 参数 | 说明 |
|---|---|---|
| `redirect(cmd)` | string / nil / `''` | 下一条**人物**指令换成 cmd；`nil` 或 `''` = 清槽放行 |
| `redirect(cmd, pet_cmd)` | 同上 | 一次同时设两个槽 |
| `redirect_pet(cmd)` | 同上 | 只设**宠物槽**，人物槽完全不受影响 |
| `redirected()` | 无 | 已实际发出的**人物**指令数 = 打过的回合数 |

- 槽**没有时间限制**（原来 15 秒过期已删除：60 秒思考期比它还长）。
  防旧值串场靠两条：**发出即清**（一次性消费）+ **每个 `BC` 回调都重设**。
- 与 `battle_char.lua`/`battle_pet.lua` 写**同一个槽**：后写者生效（回调每个回合覆盖一次）。
- `redirected()` 的用途是当**稳定回合计数器**：
  脚本里 `sleep` 轮询提交太频繁，用 `i % N` 做相位会锁死在同一个目标上，
  按「实际发出的回合数」推进才准。

```lua
-- script\battle\battle_char.lua：最简战托
local low
for _, u in ipairs(battle.enemies) do
    if u.valid and u.hp > 0 and (not low or u.hp < low) then low, best = u.hp, u end
end
return best and ('H|' .. string.format('%X', best.pos)) or nil   -- 没敌人就放行 assa
```

```lua
-- 普通脚本里手动改道（下一回合生效）
redirect('H|12')
redirect_pet('W|0|12')
print('打过 ', redirected(), ' 个回合')
```

### 4. `con(...)` / `print(...)` / `cout(...)`

| 函数 | 输出到 | 备注 |
|---|---|---|
| `con(...)` | **Luna 控制台窗口** + 调试输出（`OutputDebugString`） | 每个参数之间用两个空格，末尾换行；**不进游戏屏** |
| `print(...)` | **游戏屏幕** | 单色，逐个参数拼接 |
| `cout(...)` | **游戏屏幕** | 随机色，能漂亮地展开表 |

控制台的可见性由 `luna.ini` `[checkbox] console`（界面上的「控制台」复选框）决定；
`con` 的写入本身不做开关，窗口被隐藏就看不见。

战托调试的正确姿势：**`con` 打诊断数据（回合、阶段、查表结果），
返回值本身就是最终结论**；等调完把诊断开关（`local DBG = true`）改回 `false`。

### 5. `sleep(ms)` 在战托文件里

战托文件里 `sleep()` **是空操作，立刻返回**，并且只打印一次提示：

```
[B_CMD] sleep() ignored inside battle files (returns at once)
```

原因：战托的契约就是「立刻返回指令」。真睡下去要么撞 200ms 看门狗把这一回合睡丢，
要么一直握着 Lua 锁把收包堵死。**任何需要等待的逻辑都不能写在战托文件里。**

### 6. `isbattle()` / `isnormal()` / `WORLD()` / `GAME()`

| 函数 | 返回 | 说明 |
|---|---|---|
| `isbattle()` | boolean | `true` = 战斗中 |
| `isnormal()` | boolean | `= not isbattle()` |
| `WORLD()` | number | `0x4630DD8` 的原始值（本服实测镇内 `9`） |
| `GAME()` | number | `0x4630DF0` 的原始值（本服实测镇内 `3`） |

`isbattle()` 读的是两个战斗标志地址（AUTO `0x4582A30` / QUICK `0x45829AC`），任一非 0 即战斗中；
`WORLD()`/`GAME()` **不参与**判定，只是备用读数。

### 7. 查表 API：`find` / `has`（**战托最常踩的坑**）

`magic`、`skill`、`team`、`pet[n].skill` 四张表都带一对方法：

| 方法 | 参数 | 返回 |
|---|---|---|
| `t:has(id)` | `skillid` 或 `index` | boolean（比对子表里的对应字段） |
| `t:find(name)` | 名字（**子串匹配**，`strstr`） | **该子表的键（number）** 或 `nil` |

> **`find` 返回的是「键」，不是子表。** 四个 `find` 是同一个 C 函数实现的。

各表的键含义：

| 表 | 键 | 0 基？ | 子表里另有 |
|---|---|---|---|
| `magic` | 装备位 `0..8` | ✅ | `index`（与键同值）、`mp`、`field`、`target`、`deadtargetflag`、`name`、`memo` |
| `pet[n].skill` | 技能槽 `0..n-1` | ✅ | `skillid`、`field`、`target`、`name`、`memo` |
| `skill` | 压紧后的序号 `0..n-1` | ✅ | `skillid`、`target`、`kind`、`icon`、`costmp`、`level`、`name`、`memo` |
| `team` | 队伍位 `0..4` | ✅ | `index`（与键同值）、`id`、`level`、`maxhp`、`hp`、`mp`、`name` |

**这直接决定了两条指令的第一个字段**：

- `W|索引|目标` 的 **索引 = `pet[n].skill` 的键**（`find` 的返回值 / 你自己遍历到的 `k`）。
  **绝不能填 `skillid`。**
  例：某宠 `0=攻击(skillid 1)`、`1=防御(2)`、`2=破除防御(3)`、`3=背水之战2(51)`，
  发 `W|2|5` 意思是「**索引 2 = 破除防御** 打自己那格」→ 服务器放个 Guard Break 就卡死；
  发 `W|51|5` 则 51 超出 `MAX_PET_SKILL=7`，直接无效。
- `J|装备位|目标` 的 **装备位 = `magic` 的键 = `magic[i].index`**（登录期两者同值，
  但游戏内增量更新可能让键与 `index` 出现偏差，**取 `.index` 最保险**）。

遍历这几张表时必须**过滤掉方法键**，否则会把 `n`（数字）、`has`/`find`（函数）当成条目：

```lua
for k, v in pairs(skills) do
    if type(k) == 'number' and type(v) == 'table' and type(v.name) == 'string' then
        -- 真正的技能条目
    end
end
```

**按名字查技能/精灵的正确姿势（三层，前两字前缀优先）：**

```lua
local function pfind(t, key)                 -- 返回 数字键 或 nil
    if type(t) ~= 'table' or type(key) ~= 'string' then return nil end
    local sub
    for k, v in pairs(t) do
        if type(k) == 'number' and type(v) == 'table' and type(v.name) == 'string' then
            if v.name:sub(1, #key) == key then return k end   -- 1) 前缀优先
            if sub == nil and v.name:find(key, 1, true) then sub = k end -- 2) 子串兜底
        end
    end
    if sub then return sub end
    if type(t.find) == 'function' then       -- 3) 引擎 find（它返回的也是键）
        local ok, r = pcall(t.find, t, key)
        if ok and type(r) == 'number' then return r end
    end
    return nil
end
```

为什么坚持**前两字前缀**、**不写死索引**：

- 名字前缀能区分「防御」和「破除防御」，纯子串/`strstr` 会误中；
- 技能槽位因宠物、转生、学的顺序而异，**写死 `skill[2]` 换只宠就错**；
- 索引错一个就是上面那张卡战斗的账。

### 8. 相关配置（`lib\luna.ini`，GBK 编码）

| 段 / 键 | 作用 | 热生效 |
|---|---|---|
| `[checkbox] battle` | **总开关**（界面上的「战斗托管」复选框）。`=0` 时完全放行，连 `redirect()` 也不生效 | ✅ 手改半秒内生效 |
| `[checkbox] alt` | **战斗调试日志**（界面上的「战斗调试」）。`=0` 时 `[B_CMD]`/`[battle]` 全部静默 | ✅ |
| `[checkbox] console` | 控制台窗口是否显示 | ✅ |
| `[checkbox] recv` / `send` | 收 / 发解码日志 | ✅ |
| `[battle] take` | 白名单，默认 `H,J,W` | ✅ |
| `[battle] cmd` | 人物槽的 **ini 兜底指令**（lua 槽为空时用它） | ✅ |
| `[battle] cmd2` | 宠物槽的 ini 兜底指令 | ✅ |

优先级：**lua 槽 > ini 兜底 > assa 原包**。
即：`battle_char.lua` 返回 `nil`（清槽）时，若 ini 里配了 `cmd`，会**退到 ini 指令**而不是 assa 原包；
两者都空才轮到 assa。项目默认 ini 没配 `cmd`/`cmd2`，所以 lua 的 `nil` 就是「放行 assa」。

### 9. 日志验收（`[checkbox] alt=1`）

```
[battle] BC units: 6 field: 3 pos: 0, 5
[B_CMD] auto battle ON: battle_char.lua + battle_pet.lua take over
[B_CMD] debug ON: B_CMD logs shown
[B_CMD] #103-4 Char: 'H|F' -> 'H|13'
[B_CMD] #103-4  Pet: 'W|0|F' -> 'W|3|5'
[B_CMD] #103-4 Char: 'H|13' -> 'H|13'  (lua = assa)
[B_CMD] pass 'E' (take=H,J,W)
[B_CMD] pass 'H|F' (human, none, no cmd)
[B_CMD] build FAIL '...' pass '...'
```

- `#局-回合`：`局` = 打过的局数（进战斗的第一个 B 包 +1，`EO` 复位），`回合` = 当前回合。
- `(lua = assa)` 表示 lua 算出的指令与 assa 原包一致，没做改写，**这是正常现象**。
- `pass ... (take=...)` = assa 原包不在白名单 → 放行且**不消费槽**。
- `pass ... (human, none, no cmd)` = 走到发包那一刻槽是空的 → 放行。
  括号里第二项是指令来源：`none` = 从没填过 / 已被清空，`ini` = 走了 ini 兜底，
  `lua` = 来自 lua 槽（那就不会走到 `no cmd` 这一支）。过期语义已删除，所以只可能是 `none`。

### 10. 战斗状态页行尾显示（精灵 / 护盾 / 状态）

战斗状态页**上下两栏全部 20 个队员格（0~19）**的行尾，紧贴名字追加**唯一一段**半角方括号，
括号内各项用半角点 `.` 分隔，括号内外不加空格。它是显示层，不改变 `battle` 表字段。

**护盾 / 精灵（排最前）**

| 标记 | 含义 |
|---|---|
| `[精]` | 有精灵（守望护 / 镜 / 光等护盾系法术）挂在该单位身上 |
| `[守N]` | 被打触发守望护 / 守护，N 为累计次数 |
| `[镜N]` | 镜精灵 / 反射触发次数 |
| `[光N]` | 光的精灵 / 吸收触发次数 |
| `[代N]` | 守卫代伤，标在**承伤者**身上 |

- 同类型连续触发 1、2、3…一直累加；几种护盾同时挂着时，按**这一击实际播放的动画**显示对应类型，
  各类型次数各自累计、互不相干，换类型不重置。
- 再被放一次精灵 → 四类次数全清零，回到 `[精]`。
- 该单位**实际被打中（含必杀）且这一击没有任何护盾效果** → 护盾用光，标记与次数一起清除；
  打空、闪避不清；没人打它（回合刷新、站着不动）不清。
- 单位死亡 / 离场只清该格标记；战斗结束（EO / 退登）全部清除。
- 既没有护盾也没有状态 → 不追加任何内容；方括号一律保留，名字太长时宁可顶到框边也不去掉括号。

**状态字**：护盾之后按游戏状态位顺序追加，统一两个字（长的经授权简写）——
死亡、中毒、麻痹、昏睡、石化、酒醉、混乱、隐藏、反转、虚弱、剧毒、魔障、沉默、毒煞、
晕眩、缠绕、罗网、冰爆、遗忘、冰箭、嗜血、见血、挑拨、火附、冰附、雷附、水附、恐惧、变身。

名字对不上或没有状态时不显示，不会瞎猜；「新」「玩家」这类结构标记不显示。

示例：`[镜1.混乱.罗网]`、`[中毒.石化]`。

**其他约定**

- 单位名字符串按 UTF-8 解析；多只同名单位（如五只同名宠物）按**格位**显示：
  行 `[n]` 直接对应战场格位 n，重名也各显示各的。
- 战场属性（无 / 地 / 水 / 火 / 风）显示在「上方队员」标题行右侧，取自 `BC` 包首字段
  （`battle.field`）；每次只保留最新一串，未收到战场数据时不显示。
- 下方队员栏与顶部资料栏的其它内容不变。

---

## battle 表详细说明

### 1. 表的生命周期

- `battle` 是**全局复用的同一张表**，可以长期持有引用：`local B = battle` 永远有效。
- 引擎在首次需要时创建它，并补上 `allies` / `enemies` 两个子表。
- **每个 `BC` 包都会把 `battle[0]..battle[19]` 和 `allies`/`enemies` 先清空再重建**，
  所以死掉、离场的单位会从表里**直接消失**，不会留尸体。
- 战斗结束后表**不会被清空**，留着最后一帧的数据（`inbattle` 也不会回到 `false`）。

### 2. `BP`：`BP|自己的pos|标志|气力`

| 字段 | 写入 | 说明 |
|---|---|---|
| 1 | `battle.me` | 自己的位置，`0..19`；越界整包丢弃（此时 `battle.me` 不会被写） |
| 2 | `battle.bpflag` | 标志字，十六进制解析 |
| 3 | `battle.mp` | 气力，十六进制解析 |

随后按 `me` 分出敌我范围（与 SaSH `updateCurrentSideRange` 一致）：

```
me < 10  →  我方 alliemin/alliemax = 0/9    敌方 enemymin/enemymax = 10/19
me >= 10 →  我方 alliemin/alliemax = 10/19  敌方 enemymin/enemymax = 0/9
```

同时用两个 `BP` 的到达间隔算 `battle.roundtime`（一回合花了多少毫秒）。

> **`battle.mp` 不要用。** 气力字段实测不可信，战托的通用做法是**不做 MP 检查**，
> 条件不满足只按「技能/精灵是否学了、目标是否存在」来判断。

### 3. `BC`：`BC|战场属性|N 组 × 13 字段`

`battle.field` = 第 1 个字段（`0` 无 / `1` 地 / `2` 水 / `3` 火 / `4` 风，属性克制可参考）。

之后每 **13 个字段**一个单位：

```
pos | name | freeName | modelid | level | hp | maxHp | status |
rideFlag | rideName | rideLevel | rideHp | rideMaxHp
```

> 上面这段是 **SaSH 协议包的原始字段名**（照抄 `lssproto_B_recv`，改了会破坏协议解析，所以保留原样）。
> 解析进 Lua 表之后字段名**统一全小写**，对应关系：
> `freeName`→`freename` · `rideName`→`ridename` · `rideLevel`→`ridelv` · `rideHp`→`ridehp` · `rideMaxHp`→`ridemaxhp` · `maxHp`→`maxhp` · `rideFlag`→`rideflag`
> （本表其余章节一律用小写名，见「单位表字段」。）

解析规则：

- 数值字段（除 `rideflag`）按**十六进制**解析，`rideflag` 按十进制；
- 名字字段过 `makeStringFromEscaped` 还原；
- **13 个字段少一个就丢整组**，半截包不入表；
- `dead`（`status` bit1）为真时 **`hp` 强制 `0`**（同 SaSH）。

写入顺序：

1. 先把 `battle[0..19]`、`allies`、`enemies` 全部清空；
2. 逐组建表 → `battle[pos] = obj`；
3. 按 `battle.me` 分侧 → `allies[++n]` / `enemies[++n]`，与 `battle[pos]` 是**同一个 table 引用**，
   改 `enemies[i].hp` 就是改 `battle[10].hp`；
4. `battle.field` / `battle.inbattle`。

### 4. `BA`：`BA|完成位(%X)|回合数(%X)`

- `battle.animflag` = 完成位位图，`battle.round` = 回合数（**1 基**，在此按服务器值校准）。
- 逐 bit 检查：`bit_n` 为真**且**该单位 `hp > 0` → `battle[n].ready = true`。
  实测样例 `8000` = 敌方 `F`、`8001` = 加自己、`8021` = 加战宠 `5`。
- `ready` 在每个 `BC` 重建单位时会先复位为 `false`，所以它是**本回合**的已出手状态。

### 5. 单位的存活 / 可用判定

```lua
local function alive(u)
    return type(u) == 'table' and u.valid and not u.dead and (u.hp or 0) > 0
end
```

- `valid` 已经综合了 `modelid/maxhp/level/hide/dead`，是 SaSH 的判据；
- 但 `hide`（隐身）单位 `valid=false`，若你要找**能打的目标**，再叠一层 `hp>0`；
- 找**残血收割**目标用 `hp` 或 `hpp` 最小即可（`hpp` 引擎已算好）。

`allies` / `enemies` 是 **1 基连续数组**，`ipairs` 遍历安全；
`battle[0..19]` 是稀疏的（没人的位置是 `nil`），只能 `pairs` 或按下标判空。

### 6. 回合计数怎么拿

| 来源 | 特点 | 适用 |
|---|---|---|
| `battle.round` | 引擎 `g_b_round`，**1 基**，`BC` 到就刷新、换局归 `1` | **战托按回合控制动作** |
| `battle.match` | 局数，**1 基**，进战斗第一个 B 包 `+1`、EO/退登清 `0` | 判断「换了一局」最可靠 |
| `redirected()` | 已实际发出的人物指令数，单调递增 | 跨局的稳定计数器 |

> `BC` 到就先把 `battle.round` 刷成本回合（**在回调触发之前**），换局时先归 `0` 再 `++`
> 成 `1` —— 所以回调里读到的就是本回合，新局第一回合不会串到上一局的末回合号。
> **不用再自己维护计数**（原来那套「全员 `isnew` 归 1 + `round` 变小兜底 + `_G.__rot_st`」已删）。

按回合控制动作的参考实现（`battle_char.lua` 现用写法）：

```lua
local turn = (type(battle) == 'table' and tonumber(battle.round)) or 1
if turn < 1 then turn = 1 end                 -- 兜底: 真值拿不到当第 1 回合
local phase = ((turn - 1) % 5) + 1            -- 轮转格
-- 换局判据(需要跨局统计时才取):
-- local m = tonumber(battle.match)           -- 变了 = 新的一局
```

人物和宠物要**用同一个 `turn`**：`battle_char.lua` 先算好写进 `_G.__rot_pending`，
`battle_pet.lua` 读一次即弃（`rawget(_G, '__rot_pending')` 后置 `nil`），
这样两条轮转天然同相位，不会各转各的。

---

## 注意事项

### 红线（不可违反）

1. **两个文件路径写死**：`script\battle\battle_char.lua`、`script\battle\battle_pet.lua`。
   改名、挪位置、删文件 = 该槽不接管（assa 原样放行）。没有配置项可以改路径。
2. **只换内容，不影响前后时间**：不吞包、不重发、不重排、发包路径无 `Sleep`。
3. **必须立刻 `return`**：引擎有 **200ms 看门狗**，超时打
   `(battle file exceeded 200ms)` 并**放行 assa**。
   禁止 `sleep()`（在战托里是空操作）、禁止死循环、禁止 `while` 轮询。
4. **出错就是放行**：`lua_pcall` 失败只打错误串、**不赋值槽**，assa 原包照发。
   所以任何「lua 没生效」先看控制台的括号错误串。
5. **总开关是 `[checkbox] battle`**，不要去改 `[autorun]`、不要新增 ini 字段。

### 指令与索引

6. **`W` 的第一个字段是「技能在 `pet[n].skill` 表里的键（0 基）」，不是 `skillid`。**
   这是本项目历史上**卡战斗的根因**：`W|skillid|…` 发出去后，服务器按**索引**解读，
   对到别的技能上（比如「破除防御」打自己），服务器直接卡死。
7. **`J` 的第一个字段是装备位 `0..7`**，取 `magic[i].index` 最保险。
8. **目标是十六进制字面值**：`14` 我方全体 / `15` 敌方全体 / `16` 全场；
   单位位置 `A`=10、`F`=15、`10`=16。转十六进制用 `string.format('%X', pos)`。
9. **技能 / 精灵一律按名字前两字查找，禁止写死索引**（`skill[2]`、`magic[3]` 换只宠/换套精灵就错）。
   `find` 是 `strstr` 子串匹配，会把「防御」匹配到「破除防御」上，
    所以**必须前缀优先、子串兜底**。
10. **`find` 返回的是数字键，不是子表。** 三路查找（前缀 / 子串 / 引擎 `find`）
    必须**统一返回同一类型**，否则拼字符串时要么报错、要么得到 `nil`。
11. **所有条件达不成 → 退回普通攻击**（`H|目标` / `W|0|目标`），再不行 `nil` 放行 assa。
    不要因为「查不到技能」就返回 `nil` 之外的类型（table/number）—— 那会让槽保持不动。
12. **不做 MP 检查**：气力字段不可信，MP 一定够。
13. **复活是我方单体**：目标 = 尸体那格的十六进制位置，**不发 `14`**。
    能否对尸体施放看 `magic[i].deadtargetflag`（`=0` 就别对尸体放）。

### 数据与环境

14. **`battle` 是表，`isbattle()` 是函数**，别混。
15. **`battle.inbattle`：B 包置 `true`，收到 `EO` 后 ≤200ms 清回 `false`**（20261008 起）。
    判「是否还在战斗」仍优先用 `isbattle()`（内存真值零延迟；`inbattle` 要等包处理完，有延迟）。
16. **`battle.mp` 不可信**，别拿它做任何判断。
17. **遍历 `magic`/`skill`/`team`/`pet[].skill` 必须过滤键类型**：
    `n` 是 number、`has`/`find` 是 function，只有 `type(k)=='number' and type(v)=='table'` 才是条目。
18. **`allies`/`enemies` 与 `battle[pos]` 是同一张表**（引用），别重复建索引。
19. **`BC` 会全量重建单位表**，缓存的单位引用在下一个 `BC` 后可能已失效，
    每回合重新取一次。
20. **`battle.round` 是 1 基真值**，`BC` 到就刷新、换局归 `1`，回调里读到的就是本回合；
    跨局判据用 `battle.match`（见 API 详细 §6）。

### 与 assa 的边界

21. **白名单判的是 assa 的原包**（`[battle] take=H,J,W`），
    **不是 lua 的返回值**。lua 可以返回 `G`、`N` 等任意指令，只要 assa 那一包在白名单里就会被替换。
22. **不在白名单的 assa 原包（`E`/`G`/`P`/`I`/`T`/`N`…）直接放行，
    并且作废当轮的 lua 指令**（槽不消费，留到下一个 `BC` 重设）。
    也就是说：**assa 逃跑的那一回合，战托的指令发不出去**，这是设计如此。
23. **同值也要打配对行**：`'H|13' -> 'H|13'  (lua = assa)` 表示 lua 结果与 assa 一致，
    是正常输出，不是 bug。
24. **`redirect()` 与 `battle_char.lua` 写同一个槽**，回调每个 `BC` 覆盖一次，
    手动 `redirect` 很容易被下一回合冲掉 —— 战托逻辑请写在固定文件里。

### 编辑与调试习惯

25. **日志 / `.txt` / `.log` / `.ps1` 一律放 `log\`**，`log\` 下的 `.ps1` 要 UTF-8 BOM，
    **中文不进 shell 命令行**；`luna.ini` 是 GBK，源码是 UTF-8。
26. **诊断开关用 `local DBG = true`**，调完统一改 `false`；诊断用 `con` 打控制台，
    别用 `print` 污染游戏屏。
27. **日志要短**：battle dump 一人一行；同值只打配对行，不要刷屏。
28. 改的是**纯 Lua 文件，不用编译**；只有动了 `luna_c\` 才需要重新编译部署
    （部署前喊用户关游戏和 assa，md5 双向复验）。
29. `docs\` 下的既有文档是**只读参考**，本文档与它们冲突时以本文档的实现描述为准，
    并记下待同步的差异。
