# Luna v1.7.0 API 参考

## 简介

Luna 是一个基于 Lua 5.5 的 StoneAge 游戏内存脚本引擎。通过 DLL 注入技术将 Lua 解释器嵌入游戏进程，在游戏内直接执行 Lua 代码，实现内存读写、自动化脚本等功能。

脚本放在 `\script\`

---

## API 速查表

| 函数/变量 | 说明 | 示例 |
|---|---|---|
| `module_base([name])` | 获取模块基址 | `base = module_base()` |
| `peek(addr [, type])` | 读取内存 | `hp = peek(base + 0x1234, 'i32')` |
| `poke(addr, value [, type])` | 写入内存 | `poke(base + 0x6789, 9999, 'i32')` |
| `send(id, ...)` | 发送封包 | `send(48, 33)` |
| `redirect(cmd)` | 下一条人物战斗指令改用 cmd（一次性，15秒过期，`''`=清空） | `redirect('H\|12')` |
| `redirect_pet(cmd)` | 下一条宠物战斗指令改用 cmd（同上） | `redirect_pet('W\|0\|12')` |
| `redirected()` | 已实际改道发出的回合数（回合计数器） | `if redirected() > 0` |
| `sleep(ms)` | 延迟毫秒 | `sleep(1000)` |
| `exit()` | **无条件结束脚本线程**（含寻路），控制台提示 `[Luna] exit() 结束脚本` | `exit()` |
| `cls()` | 清除屏幕消息 | `cls()` |
| `print(...)` | 输出到游戏屏幕（单色） | `print('hp:', hp)` |
| `cout(...)` | 输出到游戏屏幕（随机色，支持表） | `cout('hp:', hp, unit)` |
| `unit` | 周围单位表（动态更新） | `unit[12045]` / `unit:find('医生')` |
| `unit:find(name_or_id [,mapid])` | 按名称模糊 / ID 精确查找单位；`mapid` 可选，只认该图的单位 | `local u = unit:find('卡卡西', 2011)` |
| `unit.n` / `#unit` | 获取 unit 表单位总数（统一约定见 §9.3） | `cout(unit.n)` / `cout(#unit)` |
| `npc` | 固定 NPC 表（只读，持久化） | `npc[16056]` |
| `item` | 物品表（装备+背包，24格） | `item:find('弓')` |
| `bag` | 随身仓表（`bag.item` 60 格 / `bag.pet` 50 格） | `bag.item:find('弓')` |
| `map` | 地图表（46C封包驱动） | `cout(map.id, map.width, map.x)` |
| `recv_packet` | 最新解码的收包数据字符串 | `cout(recv_packet)` |
| `rcvbag` / `sendbag` | 最近 50 条收/发解码明文历史（`[1]`=最新，可冻结） | `rcvbag[1]` / `sendbag:has('x')` |
| `readint(addr)` | 读内存4字节整数 | `val = readint(0x5676AC)` |
| `readbyte(addr)` | 读内存2字节有符号整数（同 SaSH `short`） | `v = readbyte(0x462E3D8)` |
| `readstr(addr, len)` | 读内存字符串，指定长度，GBK→UTF-8 | `s = readstr(0x5676FD, 50)` |
| `writeint(addr, val)` | 写内存4字节整数 | `writeint(0x1234, 999)` |
| `writestr(addr, str)` | 写内存字符串，UTF-8→GBK | `writestr(0x5676FD, '你好')` |
| `gbk2utf8(str)` | GBK 字符串转 UTF-8 | `u8 = gbk2utf8(gbk_str)` |
| `utf82gbk(str)` | UTF-8 字符串转 GBK | `gbk = utf82gbk(u8_str)` |
| `isdialog()` | 判断是否有对话框打开 | `if isdialog() then` |
| `hasdlg()` | 判断是否有对话框打开（同 isdialog） | `if hasdlg() then` |
| `isdlg()` | 判断是否有对话框打开（同 isdialog） | `if isdlg() then` |
| `dialog` | 对话框表（66包驱动） | `dialog.valid` / `dialog.id` |
| `dialog:contains(text)` | 对话框内容是否包含指定字符串（UTF-8） | `dialog:contains('确定')` |
| `dialog:close()` | 清空对话框表所有数据 | `dialog:close()` |
| `dialog[n]` | 访问对话框第 n 行文本（从1开始） | `print(dialog[1])` |
| `move(x, y)` | 游戏内走路（写内存） | `move(100, 200)` |
| `say(text, color)` | 游戏内说话（发包35） | `say('你好', 5)` |
| `timer()` | 计时器，`.hour/.min/.sec/.ms/.str` | `local t = timer(); print(t.str)` |
| `clear()` | 清空 Luna 控制台窗口屏幕 | `clear()` |
| `log.info(...)` / `log.warn(...)` / `log.error(...)` / `log.debug(...)` | **彩色日志**: 写 Luna 控制台, 每级一种颜色(错误=亮红, 警告=亮黄, 普通=亮青, 调试=亮白)。**另转档到 editer 日志面板**。见 §25 | `log.error('找不到目标')` |
| `char` | 人物属性表（进图后建） | `cout(char.name, char.lv, char.x)` |
| `pet` | 宠物表（5 槽 `0..4`） | `cout(pet[0].name)` |
| `equip` | 宠物装备表（`equip[宠0-4][格0-6]`） | `cout(equip[0][2].name)` |
| `pequip(宠, 格9-23 \| 名[, memo])` | 给宠穿装备（按背包格或模糊名找物，发协议127） | `pequip(0, '不错的爪子')` |
| `puequip(宠, 格0-6 \| 名[, memo])` | 脱宠装（按格号或模糊名，回空背包格，返回落到的背包格号） | `puequip(0, 2)` |
| `getdaily([超时ms])` | 向服务器要任务日志（发 121 等 120），成功整表重建 `daily`；默认等 1500ms | `if getdaily() then` |
| `daily` | 任务日志表（数组 `1..n`，`.n` 同 `#daily`），条目 `id`/`name`/`state`/`stateText` | `cout(daily[1].name)` |
| `daily:find(名字)` | 按名字模糊找任务 → 条目或 `nil`；同名多条时任一已完成即按已完成 | `local d = daily:find('水田')` |
| `daily:state(名字)` | 按名字模糊查状态 → `'已完成'`/`'进行中'`/`'无'`，没有该名 `nil` | `cout(daily:state('托马任务'))` |
| `magic` | 已学会的魔法表 | `magic:find('治疗')` |
| `skill` | 人物技能表 | `skill:has(3)` |
| `team` | 队伍表（5 槽 `0..4`） | `cout(team[0].name)` |
| `chat` | 聊天记录表（最近 50 条） | `chat:contains('组队')` |
| `addr` | 名片匣表（最多 80 张，数组 `1..n`，`.n` 同 `#addr`），条目 `slot`/`name`/`level`/`dp`/`online`/`modelid`/`transmigration`/`valid` | `cout(addr[1].name)` |
| `addr:find(名字)` | 按名字模糊找名片 → 索引（1基）或 `nil` | `local i = addr:find('小明')` |
| `game` | 会话状态表 | `if game.state == 'play' then` |
| `WORLD()` / `GAME()` | 读状态地址原始值（备用） | `cout(WORLD(), GAME())` |
| `TIME()` | 在线时长字符串 `H:时_M:分_S:秒`（退登归0重计） | `print(TIME())` |
| `isbattle()` / `isnormal()` | 是否战斗中（互为取反） | `if isbattle() then` |
| `battle` | 战场数据表（20位+敌我+回合，每个 BC 刷新） | `battle.enemies[1].hpp` |
| `path.find(tx, ty)` | A* 寻路（当前坐标 -> 目标），返回路点表；失败 `nil, err` | `local p = path.find(80, 80)` |
| `path.info()` | 当前图寻路信息（尺寸/路格/连通/缓存来源） | `cout(path.info().road)` |
| `path.gen([floor])` | 强制重生成该图 `.luna` 缓存（改配置不重启用） | `path.gen()` |
| `path.walk(tx, ty [,steplen=5 [,step_delay=30 [,timeout=60000 [,cb]]]])` | 走路执行器：自动节奏/等战斗/过传点，跑完 `cb(ok, why)`，后三参可省；**跨多图的长途用 `path.map`** | `path.walk(80,80)` |
| `path.map(mapid [, x, y] [, steplen [, step_delay]] [, cb])` | **跨图长途**：最少过图规划，自动逐段过图；可用第4/5位数字临时指定步长/步延迟，末位函数为回调；详见 §40.4b | `path.map(1013,14,18,3,60)` |
| `path.opt([step [, delay]])` | 设**全局默认**步长/步延迟（`path.map` / `path.walk` 省略对应参数时使用）；详见 §40.4c | `path.opt(8, 50)` |


| `path.team(name, dist)` | 自动组队：按名字模糊找到对方，寻路站到紧贴对方 | `path.team('老四', 8)` |

| `path.npc(name)` | 在当前图按名字模糊查找 NPC，走到它面前并触发对话 | `path.npc('询问')` |
| `path.npc(x, y, name [,mapid])` | 寻路去 (x,y)，途中遍历 unit 只查 name+mapid，见到就停下并走到它面前触发对话；`path.stop()` 可中止 | `path.npc(90, 90, '询问', 2011)` |
| `goto_npc(name [,mapid] [,time])` | **全局函数（不在path下）**：查 unit 表找到目标就走到它面前并转向+查看(触发对话)；不受 path.stop 影响 | `goto_npc('猛犸快递', 2011)` |

| `path.say(tx, ty [,dir] [,text])` | 寻路到 (x,y)，可选转向 dir(0-7) 并发 35 号包说话 | `path.say(15, 13, 4, '你好!')` |
| `path.state()` | 走路状态：`'idle'`/`'walk'`/`'route'`（跨图推进中）/`'paused'` | `cout(path.state())` |
| `path.down(mapid [, cb])` | 预生成寻路缓存：**无条件重算**并覆盖 `.luna`；单图同步；`-1` 全量异步 `cb(ok, msg)` | `path.down(-1, cb)` |
| `path.stop()` | 手动停止当前寻路：立即终态，cb 收 `false,'手动停止'` | `path.stop()` |
| `path.ispass(x, y)` | 当前图某格是否可通行：返回 `'pass'/'fail'` + 地表号 sG + 物件号 sO（排障用，§40.8） | `path.ispass(80, 80)` |
| `set(关键字, 值...)` | 直写 assa 战斗设置控件（全程不开窗），返回回读校验结果。详见 `Set_API.html` | `set('战斗物品补气', 30)` |
| `saveset(路径)` | 保存 assa 全部设置为 .SET 文件（默认 `set\` 目录）。详见 `Set_API.html` | `saveset('我的配置.SET')` |
| `loadset(路径)` | 从 .SET 文件读回 assa 设置（整体覆盖）。详见 `Set_API.html` | `loadset('我的配置.SET')` |
| `print /lua:文件名` | **asc 端触发**：启动 `<工具根>\script\文件名.lua`（同款管道语义，忙则提示，详见 §42） | `print /lua:go_out` |
| `doasc(代码串)` | 让 assa 执行一段 asc 代码（多行，UTF-8 自动转 GBK），返回 `true` 或 `false,原因`（详见 §43） | `doasc('print 你好')` |
| `runasc(脚本名)` | 让 assa 执行 `<assa根>\脚本\名.asc`（名字可带/不带 `.asc`），返回 `true` 或 `false,原因`（详见 §43） | `runasc('run_lua')` |
| `dlg(文本 [,按钮 [,类型 [,超时ms]]])` | 游戏内造对话框（数据自动进 `@[对话.N]`）；带第4参=阻塞等点击：点到返回表，超时 `nil`（详见 §44） | `dlg('第一行', 'OK\|CANCEL', 0)` |
| `close()` | 销毁当前对话框，返回 `true[,路径]` 或 `false,原因`（详见 §44） | `close()` |
| `btn(按钮或行号 [,dialogid [,unitid]])` | 点击对话框按钮并自动关窗（自定义窗只关不发包），返回 `true[,路径]` 或 `false,原因`（详见 §44） | `btn('确定')` / `btn('#输入内容')` |


### 数据类型速查

| 类型 | 字节 | 说明 |
|---|---|---|
| `i32` | 4 | 有符号32位整数（默认） |
| `u32` | 4 | 无符号32位整数 |
| `i16` | 2 | 有符号16位整数 |
| `u16` | 2 | 无符号16位整数 |
| `i8` | 1 | 有符号8位整数 |
| `u8` | 1 | 无符号8位整数 |
| `f32` / `float` | 4 | 32位浮点数 |
| `str` / `string` | * | 以 `\0` 结尾的字符串 |

---

## API 详细说明

### 1. `module_base([name])`

获取指定模块的基地址。32 位游戏中基址是 4 字节整数。

**参数：**

| 参数 | 类型 | 必填 | 说明 |
|---|---|---|---|
| name | string | 否 | 模块名，如 `'kernel32.dll'`。省略则返回游戏主程序基址 |

**返回值：** `number` — 模块基地址

**示例：**

```lua
-- 获取游戏主模块基址
local base = module_base()
print('基址: ' .. string.format('0x%X', base))

-- 获取指定 DLL 基址
local kernel = module_base('kernel32.dll')
```

---

### 2. `peek(addr [, type])`

从指定内存地址读取数据。

**参数：**

| 参数 | 类型 | 必填 | 说明 |
|---|---|---|---|
| addr | number | 是 | 内存地址，十六进制需加 `0x` 前缀 |
| type | string | 否 | 数据类型，默认 `'i32'` |

**返回值：** `number` 或 `string` — 读取到的值

**示例：**

```lua
local base = module_base()

-- 读整数（默认 i32）
local hp = peek(base + 0x62BE98)

-- 读其他类型
local x  = peek(base + 0x2000, 'f32')       -- 浮点坐标
local id = peek(base + 0x3000, 'u16')       -- 无符号短整
local flag = peek(base + 0x4000, 'u8')      -- 字节标志

-- 读字符串（遇到 \0 结束）
local name = peek(base + 0x62BEF8, 'str')
```

---

### 3. `poke(addr, value [, type])`

向指定内存地址写入数据。

**参数：**

| 参数 | 类型 | 必填 | 说明 |
|---|---|---|---|
| addr | number | 是 | 内存地址 |
| value | number/string | 是 | 要写入的值 |
| type | string | 否 | 数据类型，默认 `'i32'` |

**返回值：** `boolean` — 成功返回 `true`

**示例：**

```lua
local base = module_base()

-- 写整数
poke(base + 0x62BE98, 9999, 'i32')

-- 写浮点
poke(base + 0x2000, 123.5, 'f32')

-- 写字符串
poke(base + 0x62BEF8, '新名字', 'str')
```

---

### 4. `send(id, ...)`

向游戏服务器发送封包。签名与 SaSH 的 `CLuaSystem::send(funId, variadic_args)` 一致 —— **没有类型串**，每个参数按自己的 Lua 类型现场判定（SaSH `autil.h:119 util_SendArgs` 同款逻辑）。

**参数：**

| 参数 | 类型 | 必填 | 说明 |
|---|---|---|---|
| id | number | 是 | 封包编号 |
| ... | * | 是 | 字段值，按出现顺序依次编码，个数不限 |

**返回值：** `boolean` — 成功返回 `true`

**编码规则（C 侧 `l_send`，逐个参数判定）：**

| 参数 Lua 类型 | 编码成 |
|---|---|
| integer | 整数字段（游戏 `mkint` @ `0x0048D1F0`） |
| string | 字符串字段（游戏 `mkstring` @ `0x0048D2F0`），**整串是合法 UTF-8 时先自动 UTF-8 → GBK**（见下） |
| boolean | 整数 `1` / `0` |
| 其它（nil / table / function） | **直接跳过，不占字段位** |

所有字段编完之后，末尾再追加一个整数校验和，一起交给 `sendmesg(0, id, buf)` 发出。

**字符串自动转码（UTF-8 → GBK）：**

游戏线上封包是 GBK，而脚本侧统一是 UTF-8（`readstr`、`poke(..., 'str')`、收包解码给 Lua 的字段全是这套约定），所以 `send` 对每个字符串字段先判一遍再决定转不转：

| 传进来的串 | 处理 |
|---|---|
| 纯 ASCII（`'C'`、`'gcgc'`、`'S|P'`） | 原样发，字节不变（GBK 兼容 ASCII） |
| 合法 UTF-8（含中文） | **自动 UTF-8 → GBK** 后再编进包 |
| 不是合法 UTF-8（已经 `utf82gbk()` 过的 GBK 串、从内存 `peek` 出来的原始 GBK 字节） | 原样发，**不会二次转码** |

> 以前必须手写 `send(35, map.x, map.y, utf82gbk('P|你好!'), rnd, 3)`，现在直接 `send(35, map.x, map.y, 'P|你好!', rnd, 3)` 即可；老的 `utf82gbk(...)` 写法照样兼容，不用改。

**示例：**

```lua
-- 关闭窗口(48): 单个 int
send(48, 33)

-- 银行操作(94): 单个字符串
send(94, 'S|P')

-- 对话封包(67): x, y, 对话框id, npc id, 0, 字符串
send(67, char.x, char.y, char.dlgid, char.npcid, 0, 'C')

-- 改名(62): 中文直接传，send 里自动转 GBK
send(62, '小火龙')
```

> **注意：**
> 1. **不要传类型串。** `send(65, 'ic', 1, 'hi')` 里的 `'ic'` 不是类型串，它会被当成一个普通字符串字段编进包里，包格式直接就错了。
> 2. **数值必须是整数。** Lua 里 `1.5` 不是 integer，`lua_isinteger` 不认，会掉进字符串分支被编成 `"1.5"`。
> 3. 发送前请确认封包 ID 和字段格式正确，错误的封包可能导致掉线或封号。
> 4. **只在 `send` 里转码。** `say` / `path.say` / `dlg` / `btn` 走的是另一条发包路径，它们内部已经各自转过码，互不影响。

---

### 4.1. `redirect(cmd)` / `redirect_pet(cmd)` / `redirected()`

把 assa 每回合自动发出的协议 14 战斗指令（人物 `H|`/`J|`、宠物 `W|`）换成自己的再放行；
也可以完全交给引擎，自动执行 `script\battle\battle_char.lua` + `script\battle\battle_pet.lua` 决定出招。

| 函数 | 参数 | 说明 |
|---|---|---|
| `redirect(cmd)` | string / nil / `''` | 下一条**人物**指令换成 cmd；`nil` 或 `''` = 清槽放行 |
| `redirect_pet(cmd)` | 同上 | 下一条**宠物**指令换成 cmd |
| `redirected()` | 无 | 已实际改道发出的回合数（人物包每打出一次 +1，可当回合计数器） |

**行为：**

- **两个独立槽**（人物/宠物），各自一次性消费，互不干扰；没给指令的回合原样放行 assa 的包。
- **15 秒过期**：设了但 15 秒内没等到战斗包就作废，防止跨场/卡住时用旧指令打已死目标。
- **只接管白名单内的指令**：`luna.ini` `[battle] take=H,J,W`（默认）。逃跑 `E|`、技能 `P|`、
  物品 `I|`、捕捉 `T|` 等**永不接管**，assa 的状态机不被打断。
- **总开关**：`[checkbox] battle`（UI「战斗托管」）=0 时完全放行（`redirect()` 也不生效），
  手改 ini 半秒内热生效。
- 重建整条包用**游戏自己的** `mkstring`(`0x0048D2F0`) / `mkint`(`0x0048D1F0`)，长度不限；
  `[send_dec]` 里应看到 `'你的指令';N`，`N` = 指令字符数（校验和 = 指令长度）。

#### 引擎自动回调（推荐）

引擎在**每个回合开始**（收到服务器 `BC` 包 = 本回合战斗数据刚刷新完）自动执行一次：

    script\battle\battle_char.lua   → 人物槽
    script\battle\battle_pet.lua    → 宠物槽

- 路径**写死不可配置**；文件不存在 = 不接管（放行 assa，安全默认）。
- **返回值决定这一回合发什么**：`string` = 发它 · `nil` = 清槽放行 assa 原包 · 其它类型 = 槽保持不动。
- **每回合重读文件** → 改完保存下一回合生效；**第一回合就能接管**（回调在 assa 发包前就绪），
  每回合正好执行一次。
- 执行时全局 `battle` 表**已是本回合最新数据**（BC 解析完才触发），直接读它选目标。
- 文件里 **`sleep()` 无效**（立即返回，控制台打一次提示）；死循环由 200ms 看门狗掐断。
- 与 `redirect()` 写**同一个槽**：后写者生效（回调每个 BC 覆盖一次）。

**目标索引**（十六进制字面值，详见 `docs\战场位置表.md`）：
`0-4` 我方人物后排 · `5-9` 我方宠物前排 · `A-E` 敌方人物后排 · `F-13` 敌方宠物前排
· `14` 我方全体 · `15` 敌方全体 · `16` 全场。
列序为 **中 → 左1 → 右1 → 左2 → 右2**（`F`=`10`=`11`=`12`=`13` 即敌方前排 中/左1/右1/左2/右2）。

**示例：**

```lua
-- script\battle\battle_char.lua: 挑敌方血量百分比最低的打(残血收割), 没敌人就放行
local low, pos
for _, u in ipairs(battle.enemies) do
    if u.valid and u.hpp < (low or 100) then
        low, pos = u.hpp, u.pos
    end
end
return pos and ('H|' .. pos) or nil
```

```lua
-- 任意脚本里手动改道(下一回合生效)
redirect('H|12')
redirect_pet('W|0|12')
print('打过 ', redirected(), ' 个回合')
```

> 日志验收（需开 UI「战斗调试」）：
> `[battle] BC units: 6 field: 0 pos: 0, 5`
> `[B_CMD] #1-2 Char: 'H|11' -> 'H|10'  Pet: 'W|0|11' -> 'W|0|10'`（`#局-回合`）
> `[B_CMD] pass 'E' (take=H,J,W)`（不在白名单 → 放行）

---

### 5. `sleep(ms)`

暂停脚本执行指定毫秒数。

**参数：**

| 参数 | 类型 | 必填 | 说明 |
|---|---|---|---|
| ms | number | 是 | 暂停时长，单位毫秒 |

**示例：**

```lua
print('开始')
sleep(1000)  -- 等1秒
print('1秒后')
sleep(500)   -- 再等0.5秒
print('完毕')
```

---

### 6. `cls()`

清除游戏屏幕上的所有消息。实际效果为打印 20 行空行将旧内容顶出可视区域。

**参数：** 无

**示例：**

```lua
print('旧消息')
sleep(1000)
cls()
print('旧消息已被清除')
```

---

### 7. `print(...)`

向游戏屏幕输出文本，支持多个参数（string/number/boolean/nil 等全类型），自动用制表符分隔。

**示例：**

```lua
print('角色:', name, '血量:', hp)
print(100 + 200)
```

> **编码说明：** `luna_cmd.txt` 需保存为 UTF-8 编码。引擎内部自动将 UTF-8 转为游戏所需的 GBK 编码再输出。

---

### 8. `cout(...)`

向游戏屏幕输出文本，每次调用使用随机颜色，便于区分不同次输出。支持多参数，表类型自动展开打印。

**参数：** 任意数量、任意类型的值

**示例：**

```lua
cout('血量:', hp)
cout(unit)           -- 展开打印整个 unit 表
cout('name:', name, 'lv:', lv)
```

**与 `print` 的区别：**
- `print` 固定使用同一颜色（白色），输出简洁。
- `cout` 每次调用随机颜色，适合在调试时快速区分不同输出；支持表展开打印。

---

### 8.1 `dbg` 表 — 脚本里动态调整 DbgView 过滤

`luna.ini` 的 `[dbg]` 段是"文件配置"，改成脚本里的即时配置用这个表。规则只在本次进程有效，重启游戏回到 ini 的设置。

只影响 **DbgView 那一份**，控制台和日志文件照旧。

| 调用 | 作用 |
|---|---|
| `dbg.inc(41, 43)` | 追加收发包白名单：只有这些协议号进 DbgView |
| `dbg.exc(43)` | 追加收发包黑名单：这些协议号不进 DbgView（优先级高于白名单） |
| `dbg.mute('vp-shim')` | 追加关键词静音：含该关键词的行不进 DbgView（不分大小写） |
| `dbg.list()` | 返回当前生效的 `{only={...}, skip={...}, include={...}, exclude={...}, mute={...}}` |
| `dbg.reset()` | 清掉脚本加的规则，重新按 `luna.ini` 加载 |

平铺写法 `dbginc(41)` / `dbgexc(43)` 与 `dbg.inc` / `dbg.exc` 等价。

**示例：**

```lua
dbg.inc(41, 43)          -- 之后只把 41/43 的收发包发到 DbgView
dbg.exc(43)              -- 43 以后也不发了（黑名单优先）
dbg.mute('vp-shim', '[dump]')   -- DbgView 里不再出现这两类行
local r = dbg.list()
cout('only:', r.only)    -- 打印当前白名单
dbg.reset()              -- 回到 ini 配置
```

> 白名单语义：只要 `only` 非空（ini 或脚本任一份），就只放行列出的协议号；`dbg.reset()` 后恢复 ini 的 `only`。
>
> `[dbg] include=` 是行文本白名单（包含法）：luna 的全部输出都统一带 `[Luna]` 前缀（如 `[Luna][con]`、`[Luna][cout]`），所以 `include=[Luna]` 就是"只看我们自己的"，别的进程的噪音一条都进不来；脚本的 `print`/`cout`/`con`/`log` 都会自动抄一份到 DbgView（前缀分别为 `[print]`/`[cout]` 等），只想看脚本输出就写 `include=[print]`。留空 = 全部显示。
>
> `[dbg] exclude=` 是行文本黑名单，优先级高于 include：白名单里已经包含的行，再命中 exclude 关键词也会被丢掉。用于压掉周期性刷屏（默认 `exclude=vp-shim` 关掉 veh 的计数行）。
>
> 关键词上限：ini 的 `[dbg] include=` 与脚本 `dbg.mute()` 各 16 个（互不占用），每个关键词最长 95 字节；子串匹配、不分大小写，不支持 `*` 通配符。

---

### 9. `unit` 表

`unit` 是一个全局 Lua 表，实时记录玩家周围所有可见单位（玩家、NPC、宠物等）。由引擎根据收包自动维护，无需手动操作。

#### 9.1 按 ID 访问

```lua
local u = unit[12045]
if u then
    cout(u.name, u.x, u.y, u.lv)
end
```

> **自己那条是实时的**：`unit[char.id]` 的 `x/y/mapid/dir` 每次读取都取自人物内存（与 `char.x/y/map` 恒等），走动后立刻更新。其余单位由收包驱动（服务端只广播别人的移动），读到的坐标有半步级延迟属正常。

#### 9.2 `unit:find(name_or_id [,mapid])` — 查找单位

按名称模糊匹配或按 ID 精确匹配查找单位。找到返回子表，未找到返回 `nil`。

| 参数 | 类型 | 必填 | 说明 |
|---|---|---|---|
| name_or_id | string/number | 是 | 单位名称（模糊匹配）或单位 ID（精确匹配） |
| mapid | number | 否 | 只认盖章图号等于该值的单位（同名多实例跨图区分，如各村的"猛犸快递"） |

**匹配字段**：字符串匹配时 **`name`（显示名）和 `fname`（自由名/副名）两个字段都查**，任一模糊命中即返回该单位。`fname` 可用于区分**同主名不同副名**的单位。

> 2026-10-25 前只查 `name`，与 `path.npc` 内部查找（本来就是两个字段都查）判据不一致，已对齐。
> 2026-10-31 加可选 `mapid` 过滤参（`unit.mapid` 为 46C 换图盖章）。

**返回值：** `table` 或 `nil` — 找到的单位子表，未找到返回 `nil`

**示例：**

```lua
-- 按名称模糊查找
local npc = unit:find('医生')
if npc then
    cout('找到:', npc.name, '坐标:', npc.x, npc.y)
end

-- 按名称模糊查找，安全访问字段
local u = unit:find('邪修')
if u then
    cout(u.name)       -- 打印名称
end

-- 按 ID 精确查找
local u2 = unit:find(12045)
```

#### 9.3 `unit.n` / `#unit` — 获取单位总数

> **统一约定（所有列表型表通用）**：`unit` `item` `bag.item` `bag.pet` `pet` `team` `skill`
> `magic` `chat` `pet[n].skill` `dialog` —— **`表.n` 与 `#表` 都返回数字，且两者恒等**。
> **不存在 `表:n()` 的写法**：`n` 是字段不是函数，写成 `unit:n()` 会报
> `attempt to call a number value (field 'n')`。
>
> 实现上：`n` 本来就是数字字段的表挂 `__len = len_from_n`（直接读 `t.n`）；
> `n` 要靠计数函数算的表（`unit` / `item` / `bag.*` / `pet`）挂
> `__index` 分支命中 `"n"`，调的正是 `__len` 用的那个计数函数 —— 同源，不可能不同步。

返回当前 `unit` 表中单位的总数量，可用 `for` / `pairs` 遍历。

```lua
cout('周围单位数量:', unit.n)
cout('#unit =', #unit)       -- 等价写法

-- 遍历所有单位
for id, u in pairs(unit) do
    cout(u.name, u.x, u.y)
end
```

#### 9.4 单位子表字段

每个单位子表包含以下字段：

| 字段 | 类型 | 说明 |
|---|---|---|
| `type` | number | 单位类型（1=NPC, 2=物品 等） |
| `subtype` | number | 子类型（NPC 内部细分） |
| `id` | number | 单位唯一 ID（十进制） |
| `x` | number | X 坐标 |
| `y` | number | Y 坐标 |
| `dir` | number | 朝向 `0..7`（41/42 号包给） |
| `act` | number | 动作（0=站 1=走 2=攻击 … 20=战斗 31=传送，42 号包给） |
| `model` | number | 模型编号 |
| `lv` | number | 等级 |
| `namecolor` | number | 名字颜色 |
| `name` | string | 单位名称（UTF-8 编码） |
| `fname` | string | 自由名称/称号 |
| `walkable` | boolean | 是否可穿越（true=可穿过） |
| `height` | number | 高度 |
| `charnamecolor` | number | 角色名字颜色 |
| `fmname` | string | 家族名称 |
| `petname` | string | 宠物名称 |
| `petlevel` | number | 宠物等级 |
| `mapid` | number | 该单位所属**图号**（进图/换图时由 46C 号包定；见下） |
| `isplayer` | boolean | 是否玩家（`type==1 and subtype==1`，派生字段） |
| `opt1` `opt2` `opt3` | number | **最近一条 42 号包**的后三段参数；该包没带就是 `-1` |
| `fc` | number | **该单位 41 号包实际字段数**（当前游戏 = `21`） |
| `profclass` `proflv` `profexp` `herofloor` | number | 41 号包第 17~20 段（职业/职业等级/职业经验/英雄层）**原样留档** |

> **`opt1..3` 是什么**：42 号包（CA）每段是 `id|x|y|act|dir|opt1|opt2|opt3`，后三段可选。
> 动作的目标/参数就在这三段里（比如打谁）。旧版只取到 `dir`，三段全丢。现在原样留着，
> 含义按动作而定，同一单位的 `opt1` 每次收到新的 42 包就更新。
>
> **`fc` 与 `profclass..herofloor` 为什么恒为 0**：实测（2026-10-31，4 个样本）他人的 41 号包
> 第 17~20 段全部是 `0`，只有**自己**那条带真值——而自己那条的真值早已写进 `char.skillclass`
> / `char.skilllv` / `char.skillexp` / `char.herofloor`。这里保留是因为它几乎零成本，且
> `fc` 是**协议变更哨兵**：哪天游戏给 41 号包加段，`fc` 会先变成 22 以上，脚本和日志立刻能看到。

#### 9.5 数据来源

- **41 号包**：填充/更新单位信息（进入视野时触发）。每个单位带 `mapid` = 收到该包时的当前图号。
- **42 号包**：刷新单位 `x`/`y`/`dir`/`act` + `opt1`/`opt2`/`opt3`（视野内移动/动作时触发，多条逗号分隔，逐条处理）。
- **43 号包**：删除单位（离开视野时触发）。
- **46 号包（`C` 前缀，人物转移/换图）**：更新当前图号 `mapid`。之后到达的 41 号包，其单位就打上这个新图号。
- **81 号包（退登）**：清空整个 `unit` 表。

> **`mapid` 怎么用**：`unit` 表**换图不清空**（只有退登才清），所以旧图的单位会一直留在表里，靠 `mapid` 区分。`unit.mapid` 与 `map.id` 同源于 46C 的 `g_map_id`；`char.map` 是人物内存图号，两者可能不同源，**不要用 `char.map` 过滤**。要"当前图的单位"就过滤 `u.mapid == map.id`（`map.id` 为 0 时不过滤）；也能跨图查任意图的单位（`u.mapid == 2011`）。单位 id 全局唯一，键不变。
>
> 示例——只遍历当前图的单位：
> ```lua
> local cur = (map and map.id) or 0
> for id, u in pairs(unit) do
>     if type(u) == 'table' and (cur == 0 or u.mapid == cur or u.id == char.id) then
>         -- 当前图的单位（自己那条即使 mapid 来自人物内存也保留）
>     end
> end
> ```

所有操作由引擎自动完成，Lua 脚本只需读取即可。

---

### 10. `npc` 表

`npc` 是一个全局 Lua 表，记录游戏中遇到的所有固定 NPC 信息（商店 NPC、任务 NPC 等，不包括玩家角色）。数据持久化到 `lib\npc.json` 文件，下次启动自动加载。

> **注意：** `npc` 表仅由引擎自动维护，不暴露修改方法给 Lua 脚本。Lua 端只能读取。

#### 10.1 按 ID 访问

```lua
local n = npc[16056]
if n then
    cout('NPC:', n.name, '模型:', n.model)
end
```

#### 10.2 NPC 子表字段

| 字段 | 类型 | 说明 |
|---|---|---|
| `id` | number | NPC 唯一 ID |
| `name` | string | NPC 名称（UTF-8 编码） |
| `model` | number | 模型编号 |
| `subtype` | number | 子类型 |

#### 10.3 数据持久化

- NPC 数据保存在 `lib\npc.json`，JSONL 格式每行一条记录。
- 遇到新 NPC 时自动追加记录，下次启动自动加载。

---

### 11. `item` 表

`item` 是一个全局 Lua 表，实时记录角色身上的装备（0-8 格）和背包物品（9-23 格）共 24 个槽位。由引擎在登录后从游戏内存读取并自动维护。

#### 11.1 按索引访问

```lua
-- 查看第0格装备
local eq = item[0]
if eq and eq.valid then
    cout('装备:', eq.name, '损伤:', eq.damage)
end

-- 查看第9格背包物品
local bag = item[9]
if bag and bag.valid then
    cout('背包:', bag.name, '堆叠:', bag.stack)
end
```

#### 11.2 `item:find(name [, memo])` — 查找物品

按名称和/或说明模糊匹配查找物品。找到返回子表，未找到返回 `nil`。

| 参数 | 类型 | 必填 | 说明 |
|---|---|---|---|
| name | string/nil | 否 | 物品名称（模糊匹配），nil 表示不按名称过滤 |
| memo | string/nil | 否 | 物品说明（模糊匹配），nil 表示不按说明过滤 |

**返回值：** `table` 或 `nil` — 找到的物品子表

**示例：**

```lua
-- 只按名称查找
local t = item:find('弓')
if t then cout('找到:', t.name) end

-- 按名称 + 说明查找
local t2 = item:find('石', '合成')
if t2 then cout('找到:', t2.name, t2.memo) end

-- 只按说明查找（name 传 nil）
local t3 = item:find(nil, '滋润')
if t3 then cout('找到:', t3.name) end
```

#### 11.3 `item.n` / `#item` — 获取有效物品数

返回当前有效物品的数量。

```lua
cout('物品数量:', item.n)
cout('#item =', #item)       -- 等价写法

-- 遍历所有物品(传统写法: 空格可能是 nil 或 valid=false 的空表, 逐格判)
for i = 0, 23 do
    local t = item[i]
    if t and t.valid then
        cout(i, t.name, t.stack)
    end
end

-- 推荐写法: pairs(item) 只吐有效格, 空格自动跳过
for i, t in pairs(item) do
    cout(i, t.name, t.stack)
end
```

> **`pairs` 契约**（`item` / `pet` / `bag.item` / `bag.pet` 四张列表表统一）：
> `pairs(t)` 只产出 `valid=true` 的格子，key = 槽位号，value = 格子表；
> 口径与 `#t` / `t.n`（只计有效格）一致，遍历次数 = `#t`。

#### 11.4 物品子表字段

| 字段 | 类型 | 说明 |
|---|---|---|
| `valid` | number | 是否有效（1=有物品，无则 nil） |
| `name` | string | 道具名称 |
| `memo` | string | 物品说明 |
| `damage` | number | 损伤百分比数值（如 80 表示 80%） |
| `stack` | number | 堆叠数量 |
| `where` | number | 1=装备栏，0=背包 |
| `index` | number | 所在槽位索引（0-23） |

#### 11.5 数据来源

`item` 表在登录后纯内存读取，引擎在收到登录成功包后初始化读取，后续随收包自动刷新。

---

### 12. `recv_packet` 全局变量

`recv_packet` 是一个全局字符串变量，存储最新一条已解码的收包数据。

**数据格式：** `funcid;field1;field2;...;checksum`

```lua
cout(recv_packet)
-- 输出示例: "41;1;13;22l;66;92;6;16984;1;0;皮肤注入系统;;1;1;0;;;0;0;0;0;0;58"
```

每次收到新包时自动更新，可用于脚本中判断当前收到的包内容。

### 12.1 收/发历史表 `rcvbag` / `sendbag`

`rcvbag` 保存**本次抓取窗口**内的收包解码明文（最多 **50 条**），`sendbag` 保存发包方向（两个表用法完全一致，互相独立）。

- **默认不记录**（不写环、不拷贝，`#rcvbag` 为 0）；要用时 `resume()` 开窗口，到点/满条自动停。
- 下标：`[1]` = 本次窗口最新一条，往后越旧；`resume` 会先清空，`count()` 只算本次窗口。
- 单条最长 **4095 字节**，超出截断，`at(n).truncated` 为 `true`。
- `recv_packet` 行为不变，仍是最新一条收包明文。
- 只读（`[n]` 返回明文字符串）；开/停窗口用下面的方法。

| 写法 | 含义 | 示例 |
|---|---|---|
| `#rcvbag` / `rcvbag.n` | 当前条数（≤50），两者恒等 | `cout(#rcvbag, rcvbag.n)` |
| `rcvbag[n]` | 第 n 条明文（UTF-8），越界 `nil` | `cout(rcvbag[1])` |
| `rcvbag:has(x)` | 是否有任一条包含 x（子串） | `if rcvbag:has('皮肤') then` |
| `rcvbag:find(x)` | 最新一条包含 x 的下标（1=最近），无则 `nil` | `local i = rcvbag:find('皮肤')` |
| `rcvbag:at(n)` | 第 n 条的元信息 `{seq,op,text,truncated,tick}` | `cout(rcvbag:at(1).op)` |
| `rcvbag:get(seq)` | 按本次窗口序号取元信息（被淘汰后 `nil`） | `cout(rcvbag:get(20).text)` |
| `rcvbag:opcode(op [,n])` | 按协议号筛出的条目表 | `for i,v in ipairs(rcvbag:opcode(41)) do` |
| `rcvbag:count()` | 本次窗口已记录条数（含已被挤出的） | `cout(rcvbag:count())` |
| `rcvbag:clear()` | 清空（`recv_packet` 不受影响） | `rcvbag:clear()` |
| `pairs(rcvbag)` | 按下标遍历，值同样是明文 | `for i, s in pairs(rcvbag) do` |
| `rcvbag:resume()` / `resume(0)` | 一直录，直到 `pause()`；先清空环 | `rcvbag:resume()` |
| `rcvbag:resume(n)` | n=1~50：录满 n 条自动停 | `rcvbag:resume(20)` |
| `rcvbag:resume(ms)` | ms>50：录 ms 毫秒自动停（环最多 50 条） | `rcvbag:resume(5000)` |
| `rcvbag:pause()` | 手动停止记录（已抓到的内容保留可读） | `rcvbag:pause()` |
| `rcvbag:paused()` | 当前是否不记录（默认/自动停/手动停都返回 true） | `if rcvbag:paused() then` |

**抓取窗口语义**：`resume` 返回 true 后开始记录，先清空、`[1]` 是本次最新；参数非法（负数/非数字）返回 `false`。录满 n 条或时间到自动停，`paused()` 变 true，内容保持不变可继续读；`recv_packet` 全程照常更新。`sendbag` 与 `rcvbag` 各自独立。

```lua
-- 抓 5 秒的包再慢慢看
rcvbag:resume(5000)
delay(5500)
for i = 1, rcvbag.n do cout(i, rcvbag[i]) end
```

---

### 13. `readint(addr)`

读取内存地址的 4 字节有符号整数。

**参数：**

| 参数 | 类型 | 必填 | 说明 |
|---|---|---|---|
| addr | number | 是 | 内存地址 |

**返回值：** `number` — 读取到的整数值

**示例：**

```lua
local base = module_base()
local val = readint(base + 0x5676AC)
print('值:', val)

-- 也可以直接读游戏绝对地址（配合 utils 地址）
local has_dialog = readint(0x5676AC)
print('有对话框:', has_dialog)
```

**`readbyte(addr)`** — 读 2 字节有符号整数（-32768 ~ 32767）。

取值宽度对齐 SaSH 的 `mem::read<short>`（`ride`/`battle` 这类字段就是这么读的）。
读到 `0xFFFF` 返回 **-1**，读到 `0x0000` 返回 **0**。地址为 0 或 nil 时返回 `nil`。

```lua
local ride = readbyte(0x462E3D8)   -- -1 = 没骑, 0 = 骑宠槽1
print('骑乘:', ride)
```

> 只要 1 个字节用 `peek(addr, 'b')`；要 4 个字节用 `readint(addr)`。

---

### 14. `readstr(addr, len)`

从内存读取指定长度的字符串，自动将游戏 GBK 编码转为 Lua 使用的 UTF-8。

**参数：**

| 参数 | 类型 | 必填 | 说明 |
|---|---|---|---|
| addr | number | 是 | 内存地址 |
| len | number | 是 | 最大读取字节数 |

**返回值：** `string` — UTF-8 编码的字符串

**示例：**

```lua
-- 读取固定50字节的对话框文本
local line = readstr(0x5676FD, 50)
print(line)
```

---

### 15. `writeint(addr, val)`

向内存地址写入 4 字节整数。

**参数：**

| 参数 | 类型 | 必填 | 说明 |
|---|---|---|---|
| addr | number | 是 | 内存地址 |
| val | number | 是 | 要写入的整数值 |

**返回值：** `boolean` — 成功返回 `true`

**示例：**

```lua
local base = module_base()
writeint(base + 0x1234, 9999)
```

---

### 16. `writestr(addr, str)`

向内存写入字符串，自动将 UTF-8 转为游戏使用的 GBK 编码。

**参数：**

| 参数 | 类型 | 必填 | 说明 |
|---|---|---|---|
| addr | number | 是 | 内存地址 |
| str | string | 是 | 要写入的 UTF-8 字符串 |

**返回值：** `boolean` — 成功返回 `true`

**示例：**

```lua
-- 写入 GBK 字符串到内存
writestr(0x5676FD, '你好世界')
```

---

### 17. `gbk2utf8(str)`

将 GBK 编码字符串转换为 UTF-8。

**参数：**

| 参数 | 类型 | 必填 | 说明 |
|---|---|---|---|
| str | string | 是 | GBK 编码的字符串 |

**返回值：** `string` — UTF-8 编码字符串

**示例：**

```lua
-- 把从内存读取的原始 GBK 数据手动转码
local raw = peek(0x5676FD, 'str')
local u8 = gbk2utf8(raw)
print(u8)
```

---

### 18. `utf82gbk(str)`

将 UTF-8 编码字符串转换为 GBK。

**参数：**

| 参数 | 类型 | 必填 | 说明 |
|---|---|---|---|
| str | string | 是 | UTF-8 编码的字符串 |

**返回值：** `string` — GBK 编码字符串

**示例：**

```lua
-- 把 Lua 字符串转成 GBK 后再写入内存
local gbk = utf82gbk('你好')
writestr(0x5676FD, gbk)
```

---

### 19. `isdialog()` / `hasdlg()` / `isdlg()`

判断游戏当前是否有对话框打开。三个函数功能完全相同，都是读取内存地址判断对话框状态。

**返回值：** `boolean` — 有对话框返回 `true`，无对话框返回 `false`

**示例：**

```lua
if isdialog() then
    print('对话框已打开 - 使用 isdialog')
end

if hasdlg() then
    print('对话框已打开 - 使用 hasdlg')
end

if isdlg() then
    print('对话框已打开 - 使用 isdlg')
end

-- dialog.valid 的值与这些函数一致
if dialog.valid then
    print('对话框已打开 - 使用 dialog.valid')
end
```

---

### 20. `dialog` 表

对话框表，由 66 号协议包驱动更新。当服务器发送 66 包（对话框数据）时，引擎自动解析并填充此表；无 66 包时表项为空且 `valid=false`。

#### 20.1 字段和方法列表

| 字段/方法 | 说明 | 类型 |
|---|---|---|
| `dialog.valid` | 是否有对话框（等同 `isdialog()`） | boolean |
| `dialog.type` | 窗口类型（来自 66 包 windowtype 字段） | number |
| `dialog.id` | 对话框 ID（来自 66 包 seqno 字段） | number |
| `dialog.npc` | 对话框所属 NPC 的 ID（来自 66 包 objindex 字段） | number |
| `dialog.btn` | 按钮类型（来自 66 包 buttontype 字段） | number |
| `dialog.n` | 对话框文本行数（最大 50 行） | number |
| `dialog.data` | 对话框所有文本拼接为一个字符串（UTF-8 编码） | string |
| `dialog[n]` | 第 n 行文本（从 1 开始，超出范围返回空字符串） | string |
| `dialog:contains(text)` | 判断对话框内容是否包含指定字符串（UTF-8 编码匹配） | boolean |
| `dialog:close()` | 清空对话框表所有数据和状态 | void |
| `dialog:isdlg()` | 判断是否有对话框（等同于 `dialog.valid`） | boolean |
| `dialog:isdialog()` | 判断是否有对话框（等同于 `dialog.valid`） | boolean |

#### 20.2 数据来源

- **66 号包（LSSPROTO_WN_RECV）**：服务器发送对话框数据时触发，引擎自动：
  1. 清空旧的 `dialog` 表数据
  2. 解析 66 包字段（分号分隔）：`windowtype;buttontype;seqno;objindex;data...`
  3. 提取 `type`（windowtype）、`btn`（buttontype）、`id`（seqno）、`npc`（objindex）
  4. 按换行符分割文本数据填充 `dialog[1]` ~ `dialog[n]`
  5. 拼接所有行为 `dialog.data`
  6. 设置 `valid=true`

> **进图建表不再清空 dialog（2026-10-31 修）**
>
> 登录公告（"上一次离线时间 / 服务器公告"）就是一条 66 号包，它比进图建表**早约 0.6 秒**到。
> 旧行为是进图时 `l_dialog_init()` 把 dialog 无差别清空，于是屏幕上那个公告框还画着、
> `dialog.data` 却已经是空串（实测 `log\dlg_trace.txt`：`[ok] lines=6` 之后 593ms 紧跟一条
> `init-CLEARED`）。
>
> 现在只有**退登（81 号包）**才清空；进图建表发现 dialog 表已存在就原样保留。
> 建表只发生在登录后第一次收到 37 号包时，换图不会触发，所以不存在"旧图对话框残留"的问题。

#### 20.3 使用示例

**基本用法：**

```lua
if dialog.valid then
    cout('对话框ID:', dialog.id, 'NPC:', dialog.npc)
    cout('按钮类型:', dialog.btn, '行数:', dialog.n)

    -- 遍历每一行（从 1 开始）
    for i = 1, dialog.n do
        cout('第' .. i .. '行:', dialog[i])
    end

    -- 检查内容是否包含指定字符串（UTF-8 编码匹配）
    if dialog:contains('确定') then
        cout('找到"确定"文本')
    end

    -- 判断对话框状态的多种方式（结果相同）
    if dialog:isdlg() then
        cout('对话框仍打开（通过 dialog:isdlg）')
    end
    if dialog:isdialog() then
        cout('对话框仍打开（通过 dialog:isdialog）')
    end
    if isdlg() then
        cout('对话框仍打开（通过全局函数 isdlg）')
    end
    if hasdlg() then
        cout('对话框仍打开（通过全局函数 hasdlg）')
    end

    -- 关闭/清空对话框数据
    dialog:close()
    cout('对话框数据已清空, valid=', dialog.valid)  -- 输出 false
else
    print('当前没有对话框')
end
```

**实际应用场景：**

```lua
-- 等待对话框出现并处理
function wait_dialog(timeout)
    local start = os.time()
    while os.time() - start < timeout do
        if dialog.valid then
            return true
        end
        sleep(100)
    end
    return false
end

-- 使用示例
if wait_dialog(5) then
    cout('对话框出现!')
    cout('NPC ID:', dialog.npc)
    cout('内容:', dialog.data)

    -- 根据内容做不同处理
    if dialog:contains('商店') then
        cout('这是商店对话框')
    elseif dialog:contains('任务') then
        cout('这是任务对话框')
    end

    -- 处理完毕后清空
    dialog:close()
else
    print('等待超时，未出现对话框')
end
```

#### 20.4 注意事项

1. **索引从 1 开始**：`dialog[1]` 是第一行，`dialog[2]` 是第二行，以此类推。
2. **最大行数限制**：表项最多存储 50 行（`DIALOG_MAXLINE`），超出部分被截断。
3. **66 包驱动**：只有收到 66 号协议包时才会更新表数据，不是内存实时读取。表内容会一直保留，直到下一条 66 包覆盖或退登清空（**进图不清**，见 §20.2 的说明）。
   `dialog.valid` 是例外——它直接读游戏内存的"当前有无对话框"，所以可能出现 `valid=false` 但 `data` 里还留着上一个框内容的时刻（框已关、表未刷新）。判断"现在能不能点"用 `valid`，读文字用 `data`。
4. **编码统一**：`dialog.data` 和 `dialog[n]` 都是 UTF-8 编码，Lua 脚本可直接用中文字符串比较。
5. **线程安全**：表更新操作使用锁机制，多线程环境下数据一致性有保障。
6. **`contains()` 性能**：内部使用 `strstr` 在 `data` 字符串中查找，对于长文本效率较高。
7. **`close()` 仅清空表**：不会关闭游戏内的对话框，只是清空 Lua 端的数据缓存。

---

### 21. `move(x, y)`

游戏内走路，通过写内存实现。写入 3 个地址后人物立即向目标坐标移动。

**参数：**

| 参数 | 类型 | 必填 | 说明 |
|---|---|---|---|
| x | number | 是 | 目标 X 坐标 |
| y | number | 是 | 目标 Y 坐标 |

**返回值：** `boolean` — 成功返回 `true`

**示例：**

```lua
-- 走到坐标 (100, 200)
move(100, 200)

-- 配合当前坐标使用
local t = timer()
move(char.x + 10, char.y)
print('移动耗时:', t.str)
```

> **注意：** 地址硬编码在 `luna_api.h` 顶部（`LUNA_ADDR_MOVE_X` / `LUNA_ADDR_MOVE_Y` / `LUNA_ADDR_MOVE_GO`），换版本 exe 只改那一处。

---

### 22. `say(text, color)`

游戏内说话，直接发送 35 号封包。人物坐标自动从全局 `char` 表读取。

> **字符串处理：** 发送前自动做 **UTF-8 → GBK 转码**（中文必须转，否则游戏内乱码），并加上前缀 **`P|`**。例如 `say('你好')` 实际发送的是 `P|你好`（GBK 字节）。

**参数：**

| 参数 | 类型 | 必填 | 说明 |
|---|---|---|---|
| text | string | 否 | 要说的话，默认 `'say'` |
| color | number | 否 | 文字颜色，**不传则随机 0-9**；传了就用传入值 |

**返回值：** `boolean` — 成功返回 `true`

**示例：**

```lua
say('你好世界')          -- 颜色随机 0-9
say('有人吗', 1)         -- 指定颜色 1
say()                    -- 不传则发 'say', 颜色随机
```

> **注意：** 需要先进图（`char` 表建好）才能取到人物坐标，否则报错。

---

### 23. `timer()`

计时器，返回一个带字段的表。时间源为 `GetTickCount64()`（毫秒级）。

**返回值：** `table` — 计时器对象

**字段：**

| 字段 | 类型 | 说明 |
|---|---|---|
| `hour` | number | 用过的小时数（累计） |
| `min` | number | 用过的分钟数（累计） |
| `sec` | number | 用过的秒数（累计） |
| `ms` | number | 用过的总毫秒数（累计，整数） |
| `str` | string | 格式化字符串，如 `3小时5分钟7秒钟` |

**示例：**

```lua
local t = timer()
sleep(1000)
print(t.hour, t.min, t.sec, t.ms)   -- 0  0  1  1000
print(t.str)                         -- 0小时0分钟1秒钟
```

---

### 24. `map` 表

全局地图表，由 **46C 收包**（`C<地图编号>|<宽>|<高>|<X>|<Y>`）与登录包图名驱动，引擎自动维护，脚本只读。挂载即预建，任何时候字段都不会是 `nil`；退登自动归零。

**字段：**

| 字段 | 类型 | 说明 |
|---|---|---|
| `id` | number | 地图编号 |
| `width` | number | 地图宽度 |
| `height` | number | 地图高度 |
| `x` | number | 角色 X 坐标 |
| `y` | number | 角色 Y 坐标 |
| `name` | string | 地图名（登录包解析，未到则为 `""`） |

**示例：**

```lua
-- 打印当前地图信息
cout('地图:', map.id, map.name, '尺寸:', map.width .. 'x' .. map.height)
cout('坐标:', map.x, map.y)

-- 判断是否换了图
local last = nil
while true do
    if map.id ~= last then
        last = map.id
        cout('进入地图', map.id, map.name)
    end
    sleep(500)
end
```

**注意：** `char.map` / `char.x` / `char.y` / `char.mapname` 仍与 `map` 表同步维护，两者数据同源（同一处代码写入），脚本用哪个都行。

---

### 25. `clear()`

清空 **Luna 控制台窗口**（`cout()` 的输出目标）的屏幕内容，光标归位。无参数、无返回值。

与 `cls()` 的区别：

| 函数 | 清的是哪里 |
|---|---|
| `cls()` | 游戏内聊天/显示区（写游戏自身缓冲，并顺带清空 `chat` 表） |
| `clear()` | Luna 控制台窗口本身（`FillConsoleOutputCharacter`） |

```lua
clear()
cout('=== 新一轮 ===')
```

---

### 26. `char` 表

人物属性表。**登录缓冲里一有包就建表，不再等 37 号进图包**（有的服不发 37 或 37 晚于首个包）；46 号 `P` 段收到即写状态字段，不再压在缓存里等 37。字段分三类：**实时字段**（`__index` 现读内存，表里根本不存）、**状态字段**（登录期 `P` 包写入，游戏内增量也靠它更新）、**派生字段**（由状态字段算）。脚本只读。

`P` 包有两种形式，引擎都按 SaSH 的原始顺序解析：**全量** `P1|…`（登录 / 大幅刷新）与**增量掩码包**（按位只带变化的字段）。

**实时字段** —— 走 `__index`，每次访问现读内存，不看表里存的值：

| 字段 | 类型 | 说明 |
|---|---|---|
| `char.x` / `char.y` | number | 角色 X / Y 坐标 |
| `char.dir` | number | 朝向 `0..7`（内部原始值按 `(raw + 5) % 8` 折算） |
| `char.map` | number | 当前地图编号 |
| `char.mapname` | string | 当前地图名（GBK → UTF-8） |
| `char.ride` | number | 骑宠槽，**原样 `0..4`，没骑是 `-1`**（不 +1）。原名 `ridepetno` 已改名 |
| `char.battle` | number | 战斗宠槽 `0..4`，无战斗宠为 `-1`（越界自动归 `-1`，同 SaSH） |
| `char.id` | number | 人物ID。**在线期间不变，重新上线会变**（与 SaSH 的 `D` 包 id 同语义） |
| `char.fame` | number | 声望 |
| `char.skup` | number | 剩余升级点 |
| `char.dlgid` | number | 当前对话框 id，无对话框为 `-1` |
| `char.npcid` | number | 对话框关联的 NPC id，无为 `-1` |
| `char.status` | number | 角色状态字（`kOffsetCharStatus`，原样返回） |
| `char.mailpet` | number | 邮寄宠槽 `0..4`，无为 `-1`（越界自动归 `-1`，同 SaSH） |

这些键**不作为实键存进表**，退登时也会被删掉，所以读到的一定是当前内存值。

**状态字段** —— 建表时从状态包填入：

| 字段 | 说明 | 字段 | 说明 |
|---|---|---|---|
| `hp` / `maxhp` | 当前 / 上限生命 | `mp` / `maxmp` | 当前 / 上限法力 |
| `vit` / `str` / `tgh` / `dex` | 体力 / 力量 / 坚韧 / 敏捷 | `exp` / `maxexp` | 当前经验 / 升级所需 |
| `lv` | 等级 | `atk` / `def` / `agi` | 攻 / 防 / 敏 |
| `chasma` | 魅力 | `luck` | 幸运 |
| `earth` / `water` / `fire` / `wind` | 四属性 | `gold` | 金钱 |
| `titleno` | 称号 | `dp` | DP |
| `reborn` | 转生数 | `learnride` | 骑乘习得 |
| `basegrano` | 基础图号 | `skywalker` | 天使志 |
| `name` | 角色名（UTF-8） | `fname` | 全名（UTF-8） |
| `lowsride` | 骑宠等级（S 包 `X` 前缀，与 P 包 t29 同值） | `birth` | 出生地村名（P 包 t33 序号 → 名字，UTF-8；**实测恒空，见下**） |
| `family` | 家族名（S 包 `F` 前缀） | `fmleader` | 是否家族长 |
| `channel` | 当前频道 | `quickchannel` | 快捷频道（加频道成功时同步） |
| `fmsprite` | 家族精灵 | `big4fm` | 四大首领 |
| `modelid` | 造型 id（C 包） | `namecolor` | 名字颜色（C 包，取 `charnamecolor`） |
| `skillclass` | 职业类别（C 包） | `skilllv` | 职业等级 |
| `skillexp` | 职业经验（C 包） | `herofloor` | 英雄楼层（C 包） |
| `ridename` | 骑宠名（C 包，UTF-8） | `ridelv` | 骑宠等级（C 包） |
| `point` | 剩余加点（SKUP 包） | `etc` | 开关标志位（FS 包） |
| `ftype` | 新名声类别（S2 包） | `newfame` | 新名声值（S2 包） |
| `tradestate` | 交易状态 `0/1/2`（TD 包，无交易为 `0`） | `maxload` | 背包容量上限（按转生算，单调不减） |

> **`birth`（出生地）恒为 `""`**：字段保留（对应 SaSH `pc.chusheng`），但实测本服务器的全量 P 包只发到 token32（`pfc=32`），t33 根本不存在 —— SaSH 自己读出来也是空串。地址与索引都按 SaSH 搬的，包里没这个字段，只能空着。
>
> **C 包那 8 个字段的时序**（`modelid` / `namecolor` / `skillclass` / `skilllv` / `skillexp` / `herofloor` / `ridename` / `ridelv`）：只在「自己那一格」的 41 号包到达时写。登录瞬间 `OFF_CHAR_ID` 还是 0（探针实测 `self_id=0`），那几包会被跳过，**所以刚登录读到的是 0，换一次图才刷新成真值**。

```lua
cout(char.name, 'LV' .. char.lv, char.mapname, char.x .. ',' .. char.y)

-- 换图检测
if char.map ~= last_map then
    last_map = char.map
    cout('进入地图', char.map, char.mapname)
end
```

**注意：** `char.x` / `char.y` 由 `__index` 每次现读内存，永远是当前坐标；封包也往表里写过 `x` / `y`，但实时字段优先级更高，读到的一定是内存值。

**本轮没搬的字段（对齐 SaSH 时发现的，记一下免得以后重复查）：**

| 字段 | 原因 |
|---|---|
| `skillpoint` | SaSH `tcpserver.cpp:13798/13800` 把 `profession_skill_point` 读成了 token20，和 `profession_exp` 撞号（18..23 只有 6 个槽，压根没给它留位）。搬过来只会得到一个恒等于 `skillexp` 的假值，**待抓包确认真实字段序再补**。 |
| `charnamecolor` | SaSH 的 `pcNameColor` 全项目只有声明和绑定，**从未被赋值**（`tcpserver.cpp:13858` 是覆盖写 `namecolor`，不是 `pcNameColor`）。SaSH 读出来恒为 0。 |
| `proname` | `profession_class_name` 同样**只有声明 + 两个 getter，零赋值**，SaSH 读出来恒为空串。 |
| `bankgold` / `faceid` / `gmname` / `chatroomnum` / `hash` / `streetvendor` / `theatermode` / `scenertno` / `dancestate` | 同上，SaSH 只有字段声明或 `clua.cpp` 绑定，全项目零赋值。 |
| `standbypet` | SaSH 从内存 `0x4E1074` 直读，我方地址未验证过，**先跳过**。 |
| `battleid` / `side` / `ishelp` | 战斗包（B 包）实现，**以后补**。 |
| `maxload` 的腰带加成 | 要读装备 `memo` 再跑正则（`tcpserver.cpp:1929-1939`），本项目没这条链路；**当前只算转生基数，装了腰带会比游戏里的真实值小**。 |

---

### 27. `pet` 表

宠物表，固定 **5 槽**，下标 `0..4`。登录期由 `K<n>|` 段建表，游戏内 `K<n>` 段实时更新。空槽**就地重置、不换表对象**，所以脚本缓存的 `local p0 = pet[0]` 始终有效。

**槽字段：**

| 字段 | 类型 | 说明 |
|---|---|---|
| `index` | number | 槽号 `0..4` |
| `valid` | boolean | 该槽是否有宠物 |
| `name` / `fname` | string | 宠物名（UTF-8） |
| `hp` / `maxhp` / `mp` / `maxmp` | number | 当前 / 上限生命、法力 |
| `level` / `exp` / `maxexp` | number | 等级 / 经验 / 升级所需 |
| `atk` / `def` / `agi` / `ai` | number | 攻 / 防 / 敏 / AI |
| `earth` / `water` / `fire` / `wind` | number | 四属性，**四项之和恒为 100** |
| `grano` | number | 形象号 |
| `maxskill` / `chnameflag` / `trn` | number | 技能上限 / 改名标志 / 转生 |
| `fusion` | number | 合体等级（可选字段，非纯数字不写） |
| `rideflg` | number | 是否可骑 |
| `pet.n` / `#pet` | 有效宠物数（`valid` 为真的槽），两者恒等 | `cout(pet.n)` / `cout(#pet)` |
| `pairs(pet)` | 只遍历有效宠物槽（`__pairs`） | `for i, p in pairs(pet) do ... end` |
| `skill` | table | 该宠技能子表，见下 |

**`pet[n].skill` 子表：**

| 成员 | 说明 |
|---|---|
| `skill.n` / `#skill` | 技能数（两者恒等） |
| `skill:has(skillid)` | 是否有该 ID 的技能 → boolean |
| `skill:find(name)` | 按名字模糊找 → 子表或 `nil` |
| `skill[1..n]` | 子表：`skillid`、`field`、`target`、`name`、`memo` |

```lua
if pet[0].valid then
    cout(pet[0].name, 'LV' .. pet[0].level, pet[0].hp .. '/' .. pet[0].maxhp)
    if pet[0].skill and pet[0].skill:has(17) then
        cout('  有技能 17')
    end
end
```

---

### 27.1 `equip` 表 / `pequip()` / `puequip()`

宠物装备表，双层结构 **`equip[宠 0..4][格 0..6]`**。数据源是 46 号 S 包的 `B<n>` 段
（段名是 `B` + 宠物序号，**后面直接就是第一个字段，没有 `|` 分隔符**）：
登录时随全量包建表，游戏里给宠穿/脱装备时随增量包实时更新。格序固定：
**0 头 / 1 牙 / 2 爪 / 3 胸 / 4 背 / 5 翅 / 6 脚**（7 格）。没有宠物的槽其装备子表为空
（`#equip[宠]` 为 0）。退登后表被重置为空，进图重新建表。

**访问方式：**

| 成员 | 说明 |
|---|---|
| `equip[p]` | 第 p 只宠的装备子表（p = 0..4） |
| `equip[p][s]` | 第 s 格装备子表（s = 0..6），空格 `valid=false` |
| `equip[p].n` / `#equip[p]` | 该宠有效装备数（两者恒等） |
| `equip[p]:find(name [, memo])` | 按名字模糊找装备 → 子表或 `nil`；`?` 前缀精确匹配（同 item 表约定） |
| `pairs(equip[p])` | 只遍历有效装备格（`__pairs`） |

**装备子表字段：**

| 字段 | 说明 |
|---|---|
| `valid` | 该格是否有装备 |
| `index` | 装备格号 0..6 |
| `name` / `memo` | 名称 / 说明（UTF-8） |
| `damage` | 耐久百分比（已剥 `%`，数字） |
| `stack` | 叠放数（装备恒为 1） |
| `color` / `modelid` / `level` / `type` | 颜色 / 模型号 / 等级 / 物品类型 |

**穿装 / 脱装：**

| 函数 | 说明 |
|---|---|
| `pequip(宠, 格9-23)` | 按背包格号直接穿（该格必须有效，否则返回 `false`）。装备格由服务端按物品类型决定（`to=-1`）。成功返回 `true` |
| `pequip(宠, 名字 [, memo])` | 从背包（`item` 表 9..23 格）按名字**模糊**找装备（给了 `memo` 就再按效果串匹配），给该宠穿上。成功返回 `true`，找不到返回 `false` |
| `puequip(宠, 格0-6)` | 脱该宠指定格的装备，自动放回空背包格。**成功返回装备落到的背包格号（9..23）**，背包满/发包失败返回 `false` |
| `puequip(宠, 名字 [, memo])` | 按名字**模糊**找该宠身上的装备（给了 `memo` 就再按效果串匹配），找到就脱。返回值同上 |

模糊匹配规则：先按原字节 `strstr` 子串匹配，不命中再按 GBK 版本匹配（兼容脚本 UTF-8、表内 GBK 两种情况）。

```lua
-- 打印宠 0 全部装备
for s, e in pairs(equip[0]) do
    cout(s, e.name, '耐久' .. e.damage .. '%')
end
-- 宠 2 有没有爪类装备
local claw = equip[2]:find('爪')
if claw then cout('找到了:', claw.name) end
-- 穿装 / 脱装（格号或模糊名都行）
if pequip(0, '不错的爪子') then cout('穿好了') end
cout(pequip(0, 13))                -- 按背包格 13 穿
local b = puequip(0, 2)            -- 按格号脱 -> 返回落到的背包格号
cout('脱到背包格', b, item[b] and item[b].name)
cout(puequip(0, '爪子'))            -- 按名字脱
```

---

### 28. `magic` 表

已学会的魔法表，登录期由 `J<n>|` 段建表，最多 **9 条**，按 `magic[0]` 起的数字下标访问。

| 成员 | 说明 |
|---|---|
| `magic.n` / `#magic` | 魔法条数（两者恒等） |
| `magic:has(index)` | 是否有该槽魔法 → boolean（比对子表 `index`） |
| `magic:find(name)` | 按名字模糊找 → 子表或 `nil` |
| `magic[i]` | 子表，见下 |

**子表字段：**

| 字段 | 说明 |
|---|---|
| `index` | 槽号 |
| `mp` | 消耗法力 |
| `field` | 施法字段 |
| `target` | 目标类型（原值对 100 取模） |
| `deadtargetflag` | 能否对尸体施放（原值 ≥100 时为 1） |
| `name` / `memo` | 名称 / 说明（UTF-8） |

---

### 29. `skill` 表

人物技能表（登录期 `S` 段），每 9 个字段一条。

| 成员 | 说明 |
|---|---|
| `skill.n` / `#skill` | 技能条数（两者恒等） |
| `skill:has(skillid)` | 是否有该技能 → boolean（比对子表 `skillid`） |
| `skill:find(name)` | 按名字模糊找 → 子表或 `nil` |
| `skill[i]` | 子表，见下 |

**子表字段：** `skillid`、`target`、`kind`、`icon`、`costmp`、`level`、`name`、`memo`

```lua
if skill:has(3) then cout('会技能 3') end

local s = skill:find('连击')
if s then cout(s.name, 'LV' .. s.level, '耗魔' .. s.costmp) end
```

---

### 30. `team` 表

队伍表（登录期 `N<n>|` 段），**5 槽** 下标 `0..4`，没组队时 `team.n == 0`。

| 成员 | 说明 |
|---|---|
| `team.n` / `#team` | 队伍人数（两者恒等） |
| `team:has(id)` | 是否有该角色 → boolean（比对子表 `id`） |
| `team:find(name)` | 按名字模糊找 → 子表或 `nil` |
| `team[i]` | 子表，见下 |

**子表字段：** `index`（槽号）、`id`、`level`、`maxhp`、`hp`、`mp`、`name`

```lua
for i = 0, team.n - 1 do
    local m = team[i]
    if m then cout(m.name, m.level, m.hp .. '/' .. m.maxhp) end
end
```

---

### 31. `chat` 表

聊天记录表，**36 号包**驱动的环形缓冲，最多 **50 条**；`chat[1]` 永远是最新一条。`cls()` 会连带清空。

| 成员 | 说明 |
|---|---|
| `chat.n` / `#chat` | 当前条数（≤50），两者恒等 |
| `chat[i]` | 第 i 条文本（UTF-8），越界返回 `nil` |
| `chat:contains(text)` | 是否有任一条包含该串 → boolean |

```lua
while true do
    if chat:contains('邀请你加入队伍') then
        say('好的')
    end
    sleep(300)
end
```

---

### 32. `game` 表

会话状态表，让脚本知道现在停在哪一步。

| 字段 | 类型 | 说明 |
|---|---|---|
| `game.state` | string | `"login"` = 账密界面；`"svr"` = 选线路界面；`"char"` = 选人物界面；`"play"` = 已进图（含战斗） |

状态以游戏内存（GAME/WORLD）为准，约 1 秒防抖后自动对齐，退登/换号即使收不到 37 号包也会自己恢复：

| `game.state` | 界面 | GAME,WORLD |
|---|---|---|
| `"login"` | 账密登录界面 | 2,1 |
| `"svr"` | 选线路界面 | 3,2 |
| `"char"` | 选人物界面 | 11,3 |
| `"play"` | 游戏内（地图 / 战斗） | 3,9 / 3,10 |

```lua
if game.state == 'play' then
    -- 进图了才动手
end
```

> 画面 / 战斗状态**不在 `game` 表里**，走 §34 的 `isbattle()` / `isnormal()`。
> `game` 表挂过 `status` 实时字段，已按要求撤掉。

---

### 33. `WORLD()` / `GAME()`

读两个状态地址的**原始值，不做任何状态解释**（备用，`isbattle()` 不依赖它们）。

| 函数 | 地址 | 来源 | 返回 |
|---|---|---|---|
| `WORLD()` | `0x4630DD8` | SaSH `kOffsetWorldStatus 0x4230DD8` +0x400000 | number |
| `GAME()` | `0x4630DF0` | SaSH `kOffsetGameStatus 0x4230DF0` +0x400000 | number |

每次调用现读内存 4 字节，无参数。

SaSH 侧注释（仅供参考，实测本服对不上战斗，故 `isbattle()` 不用这两个）：

- `WORLD`：`9 平時 10 戰鬥 <8 非登入`
- `GAME`：`平時一般是 3 戰鬥中選擇面板 4 戰鬥動作 5 或 6`

本服实测取值（探针 + 跨进程复核）：镇内 `WORLD()=9`、`GAME()=3`。

```lua
cout('world=', WORLD(), ' game=', GAME())
```

> 和 SaSH 自己的 Lua 同名（`clua.cpp` 的全局 `WORLD()` / `GAME()`）。

---

### 34. `isbattle()` / `isnormal()`

判断现在是不是战斗中。**两个互为取反**，恒满足 `isbattle() == not isnormal()`。

> **改名说明**：本节旧名 `battle()` 已改为 **`isbattle()`**。
> `battle` 这个名字让给了**战场数据表**（`battle.me` / `battle.enemies` /
> `battle.round` / `battle[0..19]` …，见 `docs\Battle_API.md`）。
> 约定：**状态判断用 `isbattle()`，数据表用 `battle`**。
> 旧名 `normal()` 已改为 **`isnormal()`**（统一 `is*` 判定命名，**不留别名**，
> 模块/旧脚本里的 `normal()` 由使用者自行改）。

| 函数 | 返回 | 含义 |
|---|---|---|
| `isbattle()` | boolean | `true` = 战斗中，`false` = 平时 |
| `isnormal()` | boolean | `true` = 平时，`false` = 战斗中 |

底层读两个战斗标志地址（`int`）：

| 标志 | 地址 | 值 |
|---|---|---|
| AUTO 自动战斗 | `0x4582A30` | `1` = 自动战斗，`0` = 平时 |
| QUICK 快速战斗 | `0x45829AC` | `1` = 快速战斗，`0` = 平时（SaSH `kOffsetBattleStatus 0x41829AC`） |

```
isbattle() = AUTO ~= 0  or   QUICK ~= 0    -- 任一非 0 即战斗中
isnormal() = AUTO == 0  and  QUICK == 0     -- 同为 0 即平时
```

两个地址都不落在返回值里，只用来算上面这个布尔值；`WORLD()` / `GAME()` 不参与判定。

**实测通过**：镇内 `AUTO=0 QUICK=0` → `isbattle()=false`、`isnormal()=true`；战斗中翻转正确。

```lua
if isbattle() then
    -- 战斗中
end

ut:wait(function() return isnormal() end)
```

> 与 `script\mod\utils.lua` 里已有的 `iffight()` / `ifnormal()` 判定一致
> （那边读 `0x45829AC` + `0x4560258`，本 API 统一用 `0x4582A30` + `0x45829AC`）。

---

### 35. `TIME()`

在线完整时长：进图上线那一刻起算，退登清 0（下线期间恒 0，再次进图重新起算）。

**返回**（string）：`H:时_M:分_S:秒`，如在线 1 小时 23 分 45 秒 → `H:1_M:23_S:45`。

```lua
cout('在线 ', TIME())    -- 在线  H:0_M:12_S:34
```

---

### 36. `battle` 全局表（战场数据）

服务器每个回合下发 `BC` 包 → 引擎**全量重建**这张表：20 个位置先清空再填，死掉/离场的
单位自动从 `allies`/`enemies` 消失。触发引擎回调（4.1）时表已是**本回合最新**。

**表在 VM 启动即预建**（同 `map` 表先例）—— 战斗外也随时可读顶层字段（`battle.round`/`battle.match` 正常返回，单位数组此时为 `nil`），不会 `attempt to index a nil value`。

**顶层字段：**

| 字段 | 类型 | 来源 | 含义 |
|---|---|---|---|
| `battle[0..19]` | table/nil | BC | 按位置直取单位，空位 = `nil`（`battle[10]` = 10 号位那家伙） |
| `battle.round` | int | 引擎 | 回合数，**1 基**，与日志 `#局-回合` 第二个数字完全一致；**BC 到就刷新** → 回调（4.1）里读到的就是**本回合**，换局自动归 1 |
| `battle.match` | int | 引擎 | 局数，**1 基**；进战斗第一个 B 包 `+1`、EO 复位、退登清 0（服务器不给，引擎自己数） |
| `battle.field` | int | BC | 战场属性：0无 1地 2水 3火 4风（属性克制用） |
| `battle.me` | int | BP | 自己的位置号 0-19（组队时 = 1 那种） |
| `battle.mp` | int | BP | 气力 |
| `battle.bpflag` | int | BP | 偷袭标志 |
| `battle.animflag` | int | BA | 完成位 bitmap：bit_n = pos n 本回合已出手（raw 值，一般看 `ready`） |
| `battle.roundtime` | int | BP | 上回合 BP 到本回合 BP 的间隔毫秒（首个回合没有） |
| `battle.inbattle` | bool | 任一 B 包 | 在战斗中，B 包置 1；**收到 `EO`（协议8，退出战斗）后 ≤200ms 清 0**（20261008 起）。引擎预建为 `false`，战斗外读到的是 `false` 不是 `nil`。判离场仍更推荐 `isbattle()`（内存真值零延迟） |
| `battle.alliemin/max` `enemymin/max` | int | BP | 敌我位置范围：`me<10` → 我 0-9 / 敌 10-19，否则互换 |
| `battle.allies` | array(1基) | BC | 我方在场单位列表 |
| `battle.enemies` | array(1基) | BC | 敌方在场单位列表（成员与 `battle[pos]` 是**同一张表**） |

**单位字段 `battle[pos]`：**

- **身份**：`pos`位置号 · `name`名字（转义已还原） · `freename`称号 · `modelid`模型(=0 空位)
  · `level`等级 · `player`是否玩家角色
- **血量**：`hp` / `maxhp`（死亡强制 `hp=0`） · `hpp` = `hp*100/maxhp`（排序收割用）
  · `valid` = `modelid>0 && maxhp>0 && level>0 && !hide && !dead`（**能选为目标的判据**）
- **状态**（`status` 位图拆出）：`dead`(bit1) · `hide`(bit9) · `isnew`(bit0) · `player`(bit2)
  · `poison`(bit3) · `paralysis`(bit4) · `sleep`(bit5) · `stone`(bit6) · `drunk`(bit7) · `confuse`(bit8)
  · `status` 本身保留原始位图
- **骑宠**（骑宠**不占位置**）：`rideflag` · `ridename` · `ridelv` ·
  `ridehp` / `ridemaxhp` / `ridehpp`
- **回合**：`ready` = 本回合已出手（BC 全清 0，BA 按完成位置且 hp>0 置 1）

```lua
-- 残血收割(battle_char.lua 标准写法)
local low
for _, u in ipairs(battle.enemies) do
    if u.valid and (not low or u.hpp < low.hpp) then low = u end
end
if low then return 'H|' .. low.pos end
return nil
```

---

### 37. 控制台日志与开关

七个界面开关各管一摊，想看哪摊开哪个。**界面勾选只在本次运行有效，不再回写 `luna.ini`**；
想让下次启动保持某个状态，请在 luna 退出后手工改 `lib\luna.ini`（只认 `0` / `1`）：

| ini 键 | UI 名 | 管什么 | 按账号 |
|---|---|---|---|
| `[checkbox] recv` | 显示收包（assa 原框 ID47） | `[recv_dec ...]` 收包解码行 | 是 |
| `[checkbox] send` | 显示发包（assa 原框 ID48） | `[send_dec ...]` 发包解码行 | 是 |
| `[checkbox] console` | 调试输出 | 控制台窗口（总闸，关了什么都不显示） | 是 |
| `[checkbox] battle` | 战斗托管 | 战斗指令接管总闸（4.1 的引擎回调/redirect） | 是 |
| `[checkbox] alt` | 战斗调试 | `[B_CMD]` / `[battle]` 调试行 | 是 |
| `[autorun] enabled` / `script` | 自动脚本 | 是否自动运行 `script=` 指定的脚本（路径也按账号保存） | 是 |
| `[dbg] script_ods` | **DBG调试** | 脚本 `cout` / `con` / `print` / `log` 是否再抄一份到 DbgView | 否（公共开关） |

- 多开时每个实例按游戏进程号各用一份共享内存传开关状态，**互不影响**。
- `[dbg] script_ods` 勾上会自动打开 DbgView，去勾自动关掉；重启 luna 时复选框按它恢复。
- `[checkbox] time=` 仍是「启动后延迟几秒按 ini 置勾」（缺省 5，范围 0-300）。
- 本文件必须保存为 **ANSI/GBK**，不要存成 UTF-8，否则中文注释与自动脚本路径会乱码。

**提示规则（统一）**：启动时 ini 已勾 → 跟启动批次打一次 `ON`；运行中勾/去勾 → **即时**
打一次（点击事件路径）；状态没变不打。启动就没勾的不打 `OFF`。

    [Luna] recv ON: receive decode logs shown
    [B_CMD] switch ON: char.lua + pet.lua take over
    [B_CMD] debug ON: B_CMD logs shown

**`[B_CMD]` / `[battle]` 行（受「战斗调试」控制）：**

| 行 | 含义 |
|---|---|
| `[battle] BC units: 6 field: 0 pos: 0, 5` | 每个 BC 一行：全场单位数 · 战场属性 · **自己+自己宠的位置** |
| `[B_CMD] #1-2 Char: 'H\|11' -> 'H\|10'  Pet: 'W\|0\|11' -> 'W\|0\|10'` | 改道配对行，`#局-回合`，原指令 -> 新指令 |
| `[B_CMD] pass '<指令>' (<原因>)` | 放行原因：`switch off` 未勾托管 · `take=..` 不在白名单 · `human, none, no cmd` 槽空（`expired`=过期） · `same, lua` 槽与原包相同 |
| `[B_CMD] build FAIL '<新>' pass '<原>'` | 改道编码失败 → 退回原指令放行（不发错包） |
| `[B_CMD] sleep() ignored inside battle files` | 战斗文件里调了 sleep（一次性提示） |

**局数/回合**：局数进图起计、每开打一局 +1、EO/退登清 0；回合每局从 1 起（换局归 0、
BC 到 +1，再用 `BA` 带来的服务器 0 基值校准），日志里拼成 `#局-回合`，
Lua 侧即 `battle.match` / `battle.round`。

### 38. `bag` 表（随身仓）

`bag` 是随身仓的全局表，根表下只有两个子表，**格数不同**：

| 子表 | 格数 | 数据源 | 说明 |
|---|---|---|---|
| `bag.item` | 60（`0..59`） | `46;V` 整包同步 + `301` 单格 | 仓内物品 |
| `bag.pet` | 50（`0..49`） | `46;H` / `46;L` 登录同步 + `307` 单格 | 仓内宠物 |

构造方式与 `item` 表**完全一致**：数组 + metatable（`find` / `n` / `__len` / `__pairs`）、
每格一个子表、**空格子就地重置而不是删键**（脚本缓存的 `local b8 = bag.item[8]`
不会变成空壳）。格子按需创建，空仓时 `bag.item[k]` 是 `nil`，照 `item` 的写法判空即可；
遍历直接 `for i, b in pairs(bag.item) do ... end`，只出有效格。

#### 38.1 字段（`bag.item` = V 记录的 9 格）

| 字段 | 类型 | 说明 |
|---|---|---|
| `name` | string | 物品名，空 = 空格 |
| `name2` | string | 副名称（实测恒空） |
| `color` | number | 颜色（实测恒 `0`） |
| `memo` | string | 属性说明，如 `防+44? 敏-11?` |
| `modelid` | number | 图形 ID（如 `22550`、`60574`） |
| `field` | number | `0` / `2` |
| `target` | number | `0` / `8` / `1` |
| `level` | number | `0`、`65`、`80`、`100`、`120` |
| `sendflag` | number | `1` / `3` / `5` / `7` |
| `index` | number | 格子号 `0..59`（结构字段，跟格子走） |
| `valid` | boolean | 该格是否有东西 |

字段命名沿用 WGCODE `netproc.cpp case 'I'` 的前 9 格，依据 `log\parse_46VHL.md`
+ 本服实包。

#### 38.2 字段（`bag.pet` = `H` 记录的 23 格）

`H<idx>` 的 `idx` **紧贴 `H`**（实包 `#46: H0|1|100296|43|...`），`pkt_handle_status`
剥掉 `H` 和 `idx` 之后再 `split_item_fields`，所以 `pf[0]` 就是 `kubun`。

| 格 | 字段 | 格 | 字段 |
|---|---|---|---|
| 0 | `kubun`（`1` 全量 / `0` 空位） | 12 | `ai` |
| 1 | `grano` | 13..16 | `earth` `water` `fire` `wind` |
| 2 / 3 | `hp` / `maxhp` | 17 | `maxskill` |
| 4 / 5 | `mp` / `maxmp` | 18 | `changenameflag` |
| 6 / 7 | `exp` / `maxexp` | 19 | `trn` |
| 8 | `level` | 20 | `name` |
| 9 / 10 / 11 | `atk` / `def` / `quick` | 21 | `freename` |

> **比 `K`（宠物实时状态）少一格 `fusion`**：`K` 的 `name` 在第 21 格，`H` 在第 20 格。
> 本服实包逐格核过 —— `H0` 的 `豆银银` 落在 20，`H4` 的 `玛蕾菲雅` 落在 20、
> `1397/248/249/197` 落在 21。

各字段的类型与说明（**协议格号见上表**，下表是脚本侧看到的样子）：

| 字段 | 类型 | 说明 |
|---|---|---|
| `name` | string | 宠物名，如 `豆银银`、`玛蕾菲雅`；空 = 空位 |
| `freename` | string | 自定义昵称（多为空；实测 `玛蕾菲雅` 是 `1397/248/249/197`） |
| `grano` | number | 图形 ID（如 `100296`、`100454`） |
| `kubun` | number | 协议 kubun：`1` = 有宠，`0` = 空位 |
| `hp` / `maxhp` | number | 当前 / 上限 HP |
| `mp` / `maxmp` | number | 当前 / 上限 MP |
| `exp` / `maxexp` | number | 经验 / 升级所需 |
| `level` | number | 等级 |
| `atk` / `def` / `quick` | number | 攻击 / 防御 / 敏捷 |
| `ai` | number | AI 值 |
| `earth` / `water` / `fire` / `wind` | number | 地 / 水 / 火 / 风四属性 |
| `maxskill` | number | 技能格数 |
| `changenameflag` | number | 是否可改名（`0` / `1`） |
| `trn` | number | 转生次数 |
| `skills` | table | 技能组 `0..6`，见下表 |
| `index` | number | 格子号 `0..49`（结构字段，跟格子走） |
| `valid` | boolean | 该位是否真有宠物 |

`skills[k]`（`k = 0..6`，7 组，每组 5 格，`L<idx>` 的 `idx` 同样紧贴 `L`）：

| 格 | 字段 |
|---|---|
| `g*5 + 0` | `skillid`（`1` 攻击 / `2` 防御 / `200` 加工 / `201` 料理） |
| `g*5 + 1` | `field` |
| `g*5 + 2` | `target` |
| `g*5 + 3` | `name`（空 = 这一组无效） |
| `g*5 + 4` | `memo` |

实包：`L0|1|1|6|攻击|通常攻击|2|1|5|防御|通常防御|200|2|0|加工|合成素材制作道具|…`
（服务端同样截尾，所以要右补空）。

#### 38.3 协议

- **`46;V`**：整包同步，只在登录 / 换图下发一次，`60 x 9 = 540` 段。
  **`V` 紧贴首字段、中间没有分隔符**（实包是 `#46: V合成背甲 1||0|...`），
  解析必须先砍掉首字符再按 `|` 切，字段 0 才是 name；记录对齐 = `9*r`。
  服务端截掉的尾部空段按空槽清掉（整包本来就是全量）。
- **`301`**：单格增量，`<槽位号>|` + 9 格，与 V 记录逐格同构。
  `存入` 填、`取出` 字段全空即清空。本服已实证：
  `301;8|天空的叁连贝||0|贝壳的成分 10|24181|0|0|0|3` / `301;11|||||||||`。
  （`log\parse_46VHL.md` 里"301 = V 的单格增量，**推断，未证实**"这条现在有实锤了。）
- **`46;H<idx>`**：`idx 0..49`。登录时逐只全量下发；**存入宠物时只重发被改的那一格**
  （本服实包：存入棕雷龙 → `#117 H2|1|100351|1380|1380|0|0|412115|1442322|101|286|305|89|`
  `100|90|10|0|0|4|1|0|棕雷龙||`，紧挨着 `#118` 的 `L2|…`）。
  `kubun=0`（实包 `H3|0|` 只有 2 段）→ 该位没宠，就地清空（含 `skills`）。
  观察到的 kubun 只有 `0` / `1`，按 `!= 1` 就清空处理（`log\parse_46VHL.md` 标注 H 仅全量同步）。
- **`46;L<idx>`**：紧跟对应 `H`，**只在该位有宠时才发**（空位没有 `L3`），存入时一起重发。
  实包 `#118 L2|1|1|6|攻击|通常攻击|2|1|5|防御|通常防御|3|1|6|破除防御|对采取防敌人攻击可能|`
  `51|1|6|背水之战2|防御力-15%　　攻击力+70%|…` = 4 组有效 + 3 组空。
  该位的 `bag.pet[idx]` 可能还没建（L 先于 H 的情况），所以 `L` 走
  `bagpet_ensure()` get-or-create。
- **`307`**：宠物**取出**单格。实包
  `[recv_dec funcID #117] #307: 2;||||||||;10`
  —— `decoded = "307;2;||||||||;10"`，**payload 自带 `;`**，
  `pkt_payload()` 会腰斩成 `"2"`，所以按 `item_update_from_22` 的做法取
  **首尾 `;` 之间的整段**（`strchr` + `strrchr`），再拆 `<idx>;<字段串>`。
  `||||||||` = 8 根竖线 = 9 个空字段，全空 → 清空该位。
  **存入不走 `307`**（存入的权威数据就是上面那对 `46;H` / `46;L`），
  非空的 `307` 属于没预料到的形态，只打
  `[bag] 307 non-empty slot=N nf=M` 哨兵日志、**不写表**。
- **`300` 不进 bag**：那是背包的 U 视图（`name | name2 | 16 个 0`），与 `22` 同 idx
  成对下发（实测 654/654），背包侧由 `item` 负责（`22` / `24`）。
  实包：`22;15|合成背甲 1|...;72` 紧跟 `300;15|合成背甲 1|DEF+2 QUICK+1 HP+1|0|...;64`
  —— 同 idx 同物，写进 bag 会把背包物品复制进 0..23 格。
- **退登**：`luna_tables_reset()` 把 `item` 60 格 / `pet` 50 格就地清成默认值，不删键。

#### 38.4 示例

```lua
cout('仓内物品:', bag.item.n, ' / ', #bag.item)
cout('仓内宠物:', bag.pet.n, ' / ', #bag.pet)

local it = bag.item:find('合成铠')
if it then cout(it.index, it.name, it.memo, it.modelid) end

for k = 0, 59 do
    local b = bag.item[k]
    if b and b.valid then cout(k, b.name, b.memo) end
end

local p = bag.pet[0]
if p and p.valid then
    cout(p.name, 'Lv', p.level, 'HP', p.hp .. '/' .. p.maxhp)
    for s = 0, 6 do
        local sk = p.skills and p.skills[s]
        if sk and sk.valid then cout('  ', s, sk.name, sk.memo) end
    end
end

local pet = bag.pet:find('玛蕾菲雅')
if pet then cout(pet.index, pet.name, pet.freename) end
```

> `bag` 与 `item` 是**两个互不重叠的容器**：`item[0..23]` = 装备（0-8）+ 背包（9-23），
> `bag.item[0..59]` = 随身仓物品、`bag.pet[0..49]` = 随身仓宠物。
> 实现：`packet_hook.c` `MAX_BAG` = 60 / `MAX_BAGPET` = 50；
> item 侧 `bag_slot_defaults` / `bag_fill_from_rec` / `bag_set_slot` /
> `bag_update_from_vseg` / `bag_update_from_301`；
> pet 侧 `bagpet_slot_defaults` / `bagpet_skill_fill` / `bagpet_fill_from_h` /
> `bagpet_ensure` / `bagpet_update_from_hseg` / `bagpet_update_from_lseg` /
> `bagpet_update_from_307`；
> `find`/`n` 各挂一套（`l_bag_find`/`l_bag_count`、`l_bagpet_find`/`l_bagpet_count`，
> 底层共用 `tbl_find_impl` / `tbl_count_impl`），注册于 `npc_unit_init()`。

### 39. 收包协议速查（`recv_dec` 包对照）

控制台 `recv` 框里 `[recv_dec 协议名 #序号] #协议号: 内容`，是服务端发来、引擎解码后的封包原文。
本节只列**对我们有用**的收包。协议名对照表 `packet_hook.c` `proto_name_lookup()`；
分发入口 `dispatch_recv()`（按协议号走 case），另有 `scan_tables_from_packet()` 对**每一条**收包的
payload 扫段（`K0..K4`/`W0..W4`/`N0..N4`/`J<n>`/`S|`/`I`），命中即更新 `pet`/`team`/`magic`/`skill`/`item` 表。

#### 39.1 协议总表

| 协议号 | 名字 | 含义 | 引擎处理 |
|---|---|---|---|
| 2 | XYD | 自己的落位/朝向校正 | 仅打日志（39.2） |
| 15 | B | 战斗 BP/BC/BA | `battle` 表（§36） |
| 22 | I | 道具栏变化（拾取/丢弃/买卖/装备） | `item` 表 |
| 24 | SI | 背包内交换/移动两格 | `item` 表 |
| 36 | TK | 聊天/台词 | `chat` 表（§31） |
| 37 | MC | 地图数据/换图 | `map` 表 + 上线判定（39.5） |
| 41 | C | 视野内角色介绍（名片） | `unit`/`npc` 表 + 回写 `char`（39.3） |
| 42 | CA | 视野内角色动作/移动增量 | 刷新 `unit` 的 x/y/dir/act（39.4） |
| 43 | CD | 角色离开视野 | 从 `unit` 删除（39.4） |
| 46 | S | 状态总包（P/C/X/F/V/H/L 段） | `char`/`map`/`bag` 等（§38.3、39.6） |
| 49 | FS | 开关标志 | `char.etc` |
| 63 | SKUP | 加技能点 | `char.point` |
| 66 | WN | 对话框 | `dialog` 表（§20） |
| 88 | ECHO | 心跳回显 | 仅打日志（39.7） |
| 92 | TD | 交易状态 | `char.tradestate` |
| 93 | FM | 加入频道 | `char.channel` / `quickchannel` |
| 125 | S2 | 新名声 | `char.ftype` / `newfame` |
| 301 | — | 随身仓单格物品增量 | `bag.item`（§38.3） |
| 307 | — | 随身仓宠物取出 | `bag.pet`（§38.3） |

> 分隔与校验规则：字段用 `;` 分隔，**末段是校验和**（各整数字段之和 + 末尾字符串的字节长度，
> 字符串按 GBK 字节算）。例 `XYD #2: 12;6;0;18` 里 `18 = 12+6+0`；
> `MC #37` 里 `73149 = 30301+0+18+24+19+10440+32337+0 + strlen("地下1楼\z0" 的 GBK 10 字节)`。

#### 39.2 XYD #2：落位校正

```
XYD #2: 12;6;0;18
        x  y  dir 校验
```

`lssproto_XYD_send(fd,x,y,dir)`（服务端 `lssproto_serv.c:2398`）。什么时候来：战斗结束
（`battle.c:1492`）、走路坐标被服务器纠正时（`char_walk.c:588/1923`），内容就是"你实际站到 (x,y)、
朝向 dir"。引擎目前**只打日志不落表**——需要战后落点时直接读这条即可。

#### 39.3 C #41：视野内角色介绍

视野里出现一个角色就发一条（服务端 `char_walk.c:1161` `lssproto_C_send`，内容由
`CHAR_makeObjectCStringNew` 拼出，`char.c:4778`，`|` 分隔 21 段）：

```
C #41: 1|1|54x|12|6|0|101021|160|8|zxc05|队长|1|1|0|族名|宠名|宠级|...
```

| 段 | 字段 | 段 | 字段 |
|---|---|---|---|
| 0 | type（1=角色） | 10 | 称号 fname |
| 1 | subtype（1=玩家，其它=NPC） | 11 | walkable |
| 2 | id（62 进制 objindex） | 12 | height |
| 3 | x | 13 | charnamecolor |
| 4 | y | 14 | 族名 fmname |
| 5 | dir | 15 | 骑宠名 petname |
| 6 | modelid | 16 | 骑宠等级 petlevel |
| 7 | lv | 17-20 | 职业 class/level/exp、herofloor |
| 8 | namecolor | | |
| 9 | 名字 name | | |

引擎动作：

- 新建/刷新 `unit[id]`（§9 的字段就是从这条来的）；
- `id == 自己` 时回写 `char`：`modelid`/`namecolor`/`ridename`/`ridelv`/`skillclass`/`skilllv`/`skillexp`/`herofloor`；
- `type=1 且 subtype≠1`（NPC）记入 `npc` 表并持久化（§10）。

#### 39.4 CA #42 / CD #43：视野内动作与离开

**CA** = 角色动作/移动增量，多条**逗号分隔**，每条：

```
CA #42: 54x|12|6|20|0|-1|-1|0
        id  x  y act dir opt1 opt2 opt3
```

前 5 段固定（服务端 `CHAR_makeCADefaultString`，`char_event.c:60`），后 1~3 段 opt 可选
（`CAOPT1`/`CAOPT3` 变体）。`act` 是动作枚举（服务端 `char_base.h` `CHAR_ACTION`：
0=站 1=走 2=攻击 … 20=战斗 31=传送），`dir` 才是朝向 0..7。

**CD** = 离开视野的角色 id 列表（62 进制、逗号分隔），引擎逐个 `unit[id] = nil` 删除。

引擎（CA 分支 `npc_unit_process` funcid==42，`packet_hook.c`）**逐条**处理逗号分隔的记录，
写 `unit` 的 `x`/`y`/`dir`/`act`：`dir` 取第 5 段（0..7），`act` 取第 4 段（动作枚举）。
后 3 段 opt 也一并存进 `unit[id].opt1/opt2/opt3`（缺段记 `-1`），语义随 `act` 而变。

> 20261008 修过两处旧毛病：① 把第 4 段 `act` 当成了 `dir`（实测写进去 20）；
> ② 多条逗号分隔只解析首条（C/CD 都是循环，只有 CA 不是）。回滚件 `backup\20261008_082935_ca_pre\`。

#### 39.5 MC #37：地图数据

```
MC #37: 30301;0;18;24;19;10440;32337;0;地下1楼\z0;73149
        fl  x1 y1 x2 y2 tile objsum eventsum 地图名 校验
```

`lssproto_MC_send`（`lssproto_serv.c:2671`）。`fl` = 地图编号（→ `map.id`），中间几段是坐标范围与
三组校验和，最后的字符串是地图名（带 `\z0` 转义尾巴，→ `map.name`，§24）。引擎 `pkt_handle_login()`
用它解析 `g_map_id`/`g_map_name`；登录时收到 37 还会置上线标志并触发 `char`/`pet` 初始化。
46 的 `C` 段同样更新 `map`（`map_id|宽|高|x|y`）。

#### 39.6 46 状态包与 62 进制位图（P/K 段）

46 是状态总包，payload 由「段字母 + 段体」拼成，引擎按首字母分流（§38.3 讲了 V/H/L + 301/307）：

- `P` = 自己的状态整包 → `char` 表；`C` = 地图；`X` = 骑乘（lowsride）；`F` = 家族；
- 另一批段不是由 46 case 处理，而是 `scan_tables_from_packet()` 在**任意包**里扫：
  `K0..K4` 宠物、`W0..W4` 宠物技能、`N0..N4` 队伍、`J<n>` 装备位精灵、`S|` 技能、`I` 道具。

**位图**：登录时 P/K 段发全量（首段 = 1 / kubun），战斗后只发**变化字段**，首段换成
"本包带了哪些字段"的位图，按 **62 进制**编码（服务端 `cnv10to62`，字符集 `0-9a-zA-Z`，`util.c:1514`）：

- **P 段**：位定义 `char_base.h:1703`（bit1=HP、bit3=MP、bit9=EXP、bit15=魅力、bit23=决斗点、bit27=骑宠…）；
  解码 `char_write_pfields()`：首段=1 → 33 段全量，否则按 `g_pf_pmask[bit]` 的字段序挨个取值。
- **K 段**：位定义 `char_base.h:1749`，解码 `pet_k_bitmap()` / `pet_k_field()`（`packet_hook.c:2761/2778`）：
  bit1=grano(图形) 2=hp 3=maxhp 4=mp 5=maxmp 6=exp 7=maxexp 8=level 9=atk 10=def 11=agi 12=ai
  13..16=地水火风 18=chnameflag；bit17/19/20（slot/name/userpetname）不在数值表里，跳过但**占位保对齐**。
- **空槽只认明文 `0`**（服务端 `K%d|0|`，`char.c:7779`）。`atoi()` 会把 `xZa` 这类位图算成 0，
  曾被当成空槽、战后把宠物数据整段清掉 —— 已修（20261008，`pet_update_from_kseg`，回滚件 `backup\20261008_065942\`）。

实测两例（62 进制 → 位 → 字段）：`xZa` → HP/MP/EXP/ATK/DEF/速度/AI/地水火风；
`P9MKy6` → HP/MP/EXP/魅力/地水火风/决斗点/骑宠。

#### 39.7 ECHO #88：心跳回显

客户端空闲 30 秒发 `"hoge"`（`netmain.cpp:367`），服务端原样回显（`callfromcli.c:613`）：

```
ECHO #88: hoge;4      -- 正常
ECHO #88: ????;4      -- 只是显示问题
```

`;4` 是校验和 = `strlen("hoge")` = 4，说明包本身没坏。`????` 是 `decode_field_best()`
对这条 4 字节短字段偶发选错 swap 规则、解出非 GBK 字节，控制台 GBK→UTF-8 转码时把无效字节替成 `?`。
**纯显示问题，不影响任何功能**；要坐实可以开 recv 原始 hex 抓一条 `????` 对照。

---

### 40. `path` 表（寻路）

> **详细版**（每个 API 的参数/返回值/示例/报错全展开）：`docs\Path_API.md`。
> 本节是速查版。

A* 寻路（`luna_path.c`）。地图源 = 游戏目录 `map\<图id>.dat`（只读），按 SaSH
分类规则转成可走网格，缓存为 `<工具根>\map\<服名>\<图id>.luna`。**服名 =
客户端目录名**（saso / sagy…，不同服自动隔离互不覆盖）。分类规则配置在
`lib\mapdata.lua`（手工维护，含地形 ID 表 + ROCKEX 大障碍组 + **BRIDGE
桥表**：水地表上只有桥物件可走，草/音乐等其余水上物件一律判障碍——平地
物件行为不变）。改 `mapdata.lua` 后配置 crc 变化，所有 `.luna` 自动失效
重新生成，无需手动清缓存。挡路 NPC 另记 `lib\npc_block.txt`（每行
`图号,x,y,model`，游戏里用 unit 表查 `u.x/u.y/u.model` 照填；寻路当
障碍绕开、ispass 同步判 fail，保存后下次寻路自动生效，NPC 走了删行即可）。

#### 40.1 `path.find(tx, ty)`

从**当前角色坐标**寻路到 `(tx, ty)`，同步返回路点表（首点 = 当前位置，
逐点相邻、斜走不切角、纯道路通行）。单次耗时通常 <1ms，上限 200ms。

- **目标是传点/楼梯格**：以该格为终点（不会中途踩传点换图；换图是第二期
  `path.walk` 的事，客户端走 EV 流程全自动，脚本只等 `floor` 变化）
- **目标是障碍**：自动就近落点（半径 ≤10 格，返回的末点即实际落点）
- **目标在异岛 / 传点进不去**：连通分量预检，秒回失败不空转

```lua
local p, err = path.find(80, 80)
if p then
    cout('点数:', #p, '终点:', p[#p].x, p[#p].y)
else
    cout('寻路失败:', err)
end
```

失败返回 `nil, err`（err 为中文说明）：

| err | 含义 |
|---|---|
| `坐标不在地图范围内` | tx/ty 超出图边界 |
| `角色坐标不在地图范围内(还没进图?)` | 没进图 / 坐标异常 |
| `当前位置与目标不连通` | 异岛，或传点没有可达的道路邻格 |
| `目标附近没有可达落点` | 障碍目标 10 格内没有任何路 |
| `地图数据源缺失: ...` | 该图 .dat 和 .luna 缓存都没有 |
| `地图配置加载失败: ...` | mapdata.lua 语法错 / 缺 ROAD 表 |
| `寻路超时(200ms上限)` | 极端大图，正常遇不到 |

#### 40.2 `path.info()`

当前图的寻路缓存信息（未加载则现算），失败 `nil, err`。

```lua
local i = path.info()
cout(i.floor, i.w .. 'x' .. i.h, 'road=' .. i.road, 'from=' .. i.from)
```

| 字段 | 含义 |
|---|---|
| `floor` | 图 id |
| `w` / `h` | 图宽高 |
| `road` | 可走格数 |
| `warp` | 传点/楼梯格数（只作终点） |
| `comps` | 连通分量是否有效（false = 图过大降级，异岛预检失效但寻路照常） |
| `from` | `'luna'` = 读缓存 / `'dat'` = 刚现算 |
| `cfgcrc` | mapdata.lua 内容 crc32（与缓存头一致 = 配置没变） |
| `rockex` | ROCKEX 大障碍组数（当前 79） |

#### 40.3 `path.gen([floor])`

强制从 `.dat` 重新分类并重写 `.luna`（缺省当前图），成功 `true`，失败
`nil, err`。改完 `mapdata.lua` 想**不重启**对当前图生效就调它；其余图
不用管 —— 缓存头带配置 crc 和源 `.dat` 的大小/时间戳，任一变化进图时
自动重算（源或配置坏了会兜底用旧缓存，不致断路）。

```lua
if path.gen() then cout('已重生成') end
```

#### 40.4 `path.walk(tx, ty [, steplen [, step_delay [, timeout [, cb]]]])`

事件驱动的走路执行器：自动控制节奏、自动等战斗结束、自动过传点跨图，
跑完走 `cb`。返回 `true` 立即返回（走路在后台推进）；参数/起点问题同步
返回 `nil, err`（**不会触发 cb**）。**后三参无参就用默认、有参就按传入**；
跳过中间某个参数传 `nil` 即可。`cb` 放末位——**第 5 位直接传函数也认**
（此时 timeout 取默认）。

| 参数 | 说明 |
|---|---|
| `tx, ty` | 终点坐标（跨图时 = 最终目标，过图后重新规划） |
| `steplen` | 步长 1-16，**默认 5**：单次 move 沿直线段最多走几格（撞障自动缩小重规划） |
| `step_delay` | 步延迟 0-60000 ms，**默认 30**：推进节奏（实际下限 10ms） |
| `timeout` | 总超时毫秒，**默认 60000**，0=不限。**战斗挂起时冻结计时**，换图等待计入 |
| `cb` | 完成回调 `cb(ok, why)`，可省略 |

```lua
path.walk(80, 80)                            -- 全默认: 步长5 / 步延30ms / 超时60s
path.walk(80, 80, 3, 60)                     -- 有参按传入, timeout 仍默认 60s
path.walk(80, 80, 3, 60, function(ok, why)   -- 末位函数=cb, timeout 默认
    cout('walk 结束:', ok, why)
end)
```

`cb` 的 `why`（`ok=true` 时到达 / `ok=false` 时失败）：

| why | 含义 |
|---|---|
| `到达` | 站上目标格 |
| `换图到达` | 终点是传点：走到后成功换图，**换图即完成** |
| `超时` | 活跃时间超过 timeout（战斗挂起期不计） |
| `卡住不动` | 1.5 秒不动连续 8 次（被永久挡住） |
| `当前位置与目标不连通` | 起点连通分量到不了目标，且无传点可中转（或已达 8 图换图上限） |
| `换图失败` | 踩上传点 5 秒内没传送成功（终点传点没传成 / 中转该换没换成，均失败） |
| `下线中断` | 走路中退登 / 回到登录界面 |
| `手动停止` | 调了 `path.stop()` 主动停止 |

同步失败 err：

| err | 含义 |
|---|---|
| `步长须1-16` | steplen 越界 |
| `步延迟须0-60000毫秒` | step_delay 越界 |
| `已有寻路在进行` | 上一次 walk 没结束（用 `path.state()` 查） |
| 其余 | 同 40.1 起点规划失败表 |

内部机制（全自动，脚本不用管）：

- **无轮询**：单拍定时器链推进，每拍持锁重读坐标、重新 A*、走一步；
  与脚本共用 Lua 锁，绝不和脚本互相卡
- **自动等战斗**：收到战斗包**当刻**挂起（`paused`），战斗期间不规划、不发步，卡死 / 超时计数冻结；
  恢复只认战斗真正结束（`EO` / 退登 / **20 秒无战斗包**兜底），按当时真实坐标重规划。
  旧的「静默 8 秒提前恢复」已删除。
- **自动避障**：每轮重规划，卡死 1.5s×8 次判定；步进沿路径直线段延伸
  拐弯即止，永不切角
- **自动过传点**：踩上传点等客户端换图，1s 没动静补发 EV 包（客户端没触发时兜底 event=3），最多 4 次；
  换图后同坐标续找目标，目标不通则 4 连通 BFS 找最近可达传点中转
  （最多 8 图，visited 防绕环；**横跨多图的长途跑图请用 `path.map`，全局规划不迷路**）。
  **终点本身是传点：换图成功即到达
  （`换图到达`），踩上 5 秒没传成 = `换图失败`**

#### 40.4b `path.map(mapid [, x, y] [, steplen [, step_delay]] [, cb])` —— 跨图长途

`walk` 的主职是同图寻路（跨图只是附带）；要**横跨多张图**跑去目标图，用 `path.map`。
按**传送边表**做**最少过图规划**（BFS，先走验证边；网络版优先服务器下发的内存边表，
兜底磁盘 `cross_warp.lua`，本机 `warp_learn.txt` 实测边覆盖，详见 §0 前置概念），
然后逐段自动执行：走到本图传点格 → 等换图 → 核对落图 → 下一段。战斗挂起、卡死重试、
EV 补发等 walk 的自动行为全部继承。详细版见 `Path_API.md` §2b。

```lua
path.map(1013,14,18,3)                 -- 步长 3，延迟取默认
path.map(1013,14,18,3,60)              -- 步长 3，延迟 60ms
path.map(1013,14,18,3,60,cb)           -- 同上，加回调
path.map(1013,14,18,cb)                -- 旧回调写法
path.map(1013,nil,nil,3,60,cb)         -- 只到图，也指定步长/步延迟
path.map(1013,nil,nil,nil,60,cb)       -- 只到图，步长取默认，指定步延迟和回调
path.map(1013,cb)                      -- 只到图，回调，步长/步延迟取默认
```

第 4 位数字 = 步长（1-16），第 5 位数字 = 步延迟（0-60000ms），函数 = 回调。
旧的 `path.map(mapid,cb)`、`path.map(mapid,x,y,cb)` 不变；新回调也可在第 5/6 位。
省略数字或传 `nil` / `0` 时取 `path.opt`，显式参数只影响本次。

**只有坐标 `(0,0)` 整体表示不指定坐标**；`(0,18)`、`(14,0)` 都是真实有效坐标。步长 `0`、步延迟 `0` 才表示该项取默认。

```lua
path.map(1013,0,0,3)           -- 只到图，步长 3
path.map(1013,0,0,0,60)        -- 只到图，步长取默认，延迟 60ms
path.map(1013,0,18,3)          -- 到真实坐标 (0,18)，步长 3
path.map(1013,14,0,3)          -- 到真实坐标 (14,0)，步长 3
path.map(1013,14,18,0,0)       -- 到 (14,18)，步长/延迟取默认
```

**坐标只给一个会报错**：`path.map(1013,14)` 返回 `nil,"x,y 要么都给要么都不给"`，不启动。

```lua
path.map(1013,nil,nil,3)         -- 只到图，步长 3
path.map(1013,nil,nil,nil,60)    -- 只到图，步长取默认，延迟 60ms
```

**屏上输出**（游戏画面 + 控制台日志双路，仅 path.map 有）：

- 规划成功：`跨图寻路,路线规划完成` + 图链，如 `2002 -> 2000 -> 100 -> 1000 -> 1013`
- 落到计划外的图就地重算：`跨图路线重算` + 新图链
- 失败：红色一行 `[path.map] 原因 | 提示: ...`（如 `跨图不通: 图A 无传送链路到 图B`
  → 提示"可能需过NPC/任务门, 或 cross_warp 缺边"）

| 返回 | 说明 |
|---|---|
| `true` | 已启动，后台推进（`path.state()` 期间返回 `'route'`） |
| `nil, err` | 同步失败：`图号非法` / `缺 x,y 或 y 非法` / `已有寻路在进行` / `跨图不通: 图A 无传送链路到 图B` / `跨图边表未加载` 等 |

运行期失败走 `cb(false, why)`，`why` = `跨图不通:...` / `跨图段不可达:...` /
`跨图路线超过 N 段` / `换图失败` / `超时`（默认 5 分钟）/ `卡住不动` / `下线中断`。

#### 40.4c `path.opt([step [, delay]])` —— 全局默认步长/步延迟

`path.map` 省略第 4/5 位数字、`path.walk` 省略第 3/4 位数字时，都取这里的**全局默认值**；
显式参数永远优先且只影响当次。`walkto` 发起的跨图寻路未逐项指定时也同样使用此默认值。

```lua
path.opt(8, 50)                 -- 步长8格 / 步延迟50ms
path.opt(8)                     -- 只改步长, 延迟保持原值
path.opt({step=8, delay=50})    -- 表形式, 等价
path.opt()                      -- 恢复内置默认 5 / 30
local ok, st, dl = path.opt(3, 60)   -- 成功返回 true, 当前步长, 当前延迟
```

| 返回 | 说明 |
|---|---|
| `true, step, delay` | 设置成功，回读当前值 |
| `nil, err` | `步长须1-16` / `步延迟须0-60000毫秒` |

不入 ini、不落盘，进程内有效；`luna.exe` 重启后回到默认。延迟实际下限由走路拍距 `LW_TICK_MIN`(10ms) 兜住。


#### 40.5 `path.state()`

走路状态查询：`'idle'`（空闲）/ `'walk'`（走着）/ `'route'`（`path.map` 跨图推进中）/
`'paused'`（战斗挂起）。与 `path.down` 的生成任务无关（生成任务进行中重复调 `path.down` 会报忙）。

```lua
cout(path.state())   -- 'walk'
```

#### 40.6 `path.down(mapid [, cb])`

预生成寻路缓存 `.luna`（保存到 `map\<服名>\`，进图免现算）。

```lua
path.down(1000)                          -- 单图: 同步 true / nil, err
path.down(-1, function(ok, msg)          -- 全量: 立即返回 true, 跑完回调
    cout('全量生成:', ok, msg)           -- msg = 'N 张生成, M 失败'
end)
```

- **单图**（`mapid > 0`）：**无条件重算**——丢弃内存缓存+按 `.dat` 现算+覆盖写
  `.luna`，同步完成（幂等），**不调 cb**；失败 `nil, err`。
  改过 `lib\mapdata.lua` 名单或 `MAPBLOCK` 段后，`path.down(图号)` 即生效
- **全量**（`-1`）：异步分片（每拍 1 张**无条件重算**，持锁亚毫秒不堵收包），1500 张
  几秒跑完；`cb(ok, msg)`，`ok = (失败数 == 0)`（**0 字节空占位图自动跳过**，
  不计失败）
- 忙时（全量进行中）：`nil, '已有生成任务在进行'`
- 图号非法：`nil, '图号须为正数, 或 -1 生成全部'`

测试脚本：`script\path_test.lua`（进图运行，覆盖 info/find 四种目标/gen，
末尾带 walk/state 实测段）。

#### 40.7 `path.stop()`

手动停止当前寻路：立即终态（`state` 变 `'idle'`），挂起的步进定时器回收，
`cb` 收到 `false, '手动停止'`。`walk` 进行中 / 战斗挂起（`paused`）中都能停。

```lua
path.walk(536, 614, nil, nil, function(ok, why)
    cout('结束:', ok, why)          -- 主动停时: false 手动停止
end)
-- 走一半改主意:
path.stop()                         -- true = 已停, cb 已触发
```

| 返回 | 含义 |
|---|---|
| `true` | 已停止（终态已达成，cb 已触发） |
| `nil, '没有寻路在进行'` | 空闲没得停（幂等保护，cb 里再 stop 也是这个） |

注意：stop 停的是**寻路执行器**——若踩点换图的包已发出，游戏角色仍会完成
这次传送，只是不再继续规划。

#### 40.8 `path.ispass(x, y)`

当前图某格**是否可通行**：读分类缓存 O(1)，不寻路、不改状态。返回
`'pass'` / `'fail'`（英文串）+ 两个编号：**地表号 sG**、**物件号 sO**
（该格的原始分类依据，排障就靠它们）。界外坐标、NPC 黑名单命中的格
一律 `'fail'`。

```lua
local r, sG, sO = path.ispass(80, 80)
if r == 'pass' then cout('这格能走')
else cout('不通 — 地表', sG, '物件', sO) end
```

| 返回 | 含义 |
|---|---|
| `'pass', sG, sO` | 可通行（路/传点，且不在 NPC 黑名单） |
| `'fail', sG, sO` | 不可通行（界外坐标也是 fail） |
| `nil, err` | 图加载失败（同 40.1 的数据源错误表） |

**排障闭环**（`fail` 但游戏里实际能走 = `mapdata.lua` 表错了）：

| 步 | 动作 |
|---|---|
| 1 | `path.ispass(x, y)` → `'fail', sG, sO` |
| 2 | 游戏里实测这格**到底**能不能走 |
| 3 | 能走 = 误判：**物件号 sO** 对照 `mapdata.lua` 物件表（WALL/ROCK 判障碍、ROAD 判路）、**地表号 sG** 对照地表表（WATER 判水、GROUND 判地），按注释改表——可走判成障碍就把编号从障碍表删/补进可走表 |
| 4 | `path.gen()` 当前图立即生效，重测 |

**NPC 例外**：NPC 不在 `.dat` 里，填表治不了——那是 `lib\npc_block.txt`
的活（见 §40 概述），加一行 `图号,x,y,model` 即绕行。

---

### 41. `set(关键字, 值...)` / `saveset(路径)` / `loadset(路径)`

> assa 设置直写与文件存取 API 已拆为独立文档：`docs\set_api.md`（浏览器版 **Set_API.html**）。
> 那边写得更细：58 行键全列、对象弹窗键位表、逐组复制即用示例、saveset/loadset 路径规则、
> false 原因对照与排障资料。

```lua
set('战斗物品补气', 30)         -- 直写战斗设置(全程不开设置窗)
saveset('我的配置.SET')         -- 存 assa 设置 -> set\我的配置.SET
loadset('我的配置.SET')         -- 读回(整体覆盖当前设置)
```

---

### 42. asc 端 `/lua:` 触发启动脚本

> assa 的 asc 脚本里 `print` 一句 `/lua:文件名`，luna 就把 `<工具根>\script\` 下
> 对应的 lua 脚本跑起来——**asc 指挥 lua、各干各的**。

```asc
' asc 脚本内(打到游戏屏即触发):
print /lua:go_out          ' 启动 script\go_out.lua(无后缀自动补 .lua)
print /lua:clear.lua       ' 带后缀原样
print /lua:mod\petfly      ' 可带子目录
print /lua:测试中文名       ' 中文名按 GBK 字节原样, 支持
```

**规则**：

| 项 | 说明 |
|---|---|
| 文件位置 | `<工具根>\script\<名字>.lua`（无 `.lua` 后缀自动补；可带子目录） |
| 名字消毒 | 拒绝 `..`、盘符 `:`、通配 `*?`、引号尖括号竖线；必须落在 `script\` 下 |
| 中文名 | 游戏屏按 GBK 原样取字节，磁盘名一致即可；控制台提示经 GBK→UTF-8 转码显示 |
| 启动语义 | 与管道完全同款：同一时刻只有一个 lua 脚本在跑 |
| 已有脚本在跑 | 不打断，提示 `[Luna] Lua线程忙..请求失败` |
| 重复触发 | 同名 2 秒内只入队一次（防同一行被反复看见） |
| 队列 | 8 槽环形队列，连打多条不丢，逐个消费 |

**检测机制**（内部实现，了解即可）：asc 的 `print` 是直写游戏聊天缓冲（实测
不经游戏上屏函数），所以 luna 在游戏进程内用 **200ms 轮询线程**盯 `count` 水位
（对齐 dword 原子读）：水位涨 → 等连续两次读相同（写已落定，避开串行窗口）→
读新增行 → 判 `/lua:` 前缀 → 入队 → 专职 worker 交给 `lua_start_by_name` 启动。
渲染重绘不会重复触发，CPU 占用可忽略。

**控制台提示**：

```
[Luna] asc请求启动: go_out.lua            -- 成功启动
[Luna] Lua线程忙..请求失败                 -- 已有脚本在跑
[Luna] asc请求运行 xxx 脚本失败: 文件不可读(err=2)   -- 文件不存在
[Luna] asc请求运行 xxx 脚本失败: 文件名非法          -- 含 .. / 盘符 / 通配
[Luna] asc请求运行 xxx 脚本失败: 文件为空或超过上限 256KB(实际 N 字节)   -- 空文件或 >256KB
```

文件不存在时（err=2）除控制台外，**游戏屏幕上也会打出一条**红色提示
`[Luna] lua文件不存在: xxx.lua`（控制台平时被隐藏，只看 log 不直观）。

脚本运行详情与 Lua 报错见 `log\luna_log.txt`。

---

### 43. `doasc(代码串)` / `runasc(脚本名)` —— lua 指挥 asc

> 方向与 §42 相反：这是 **lua 端启动/执行 asc 脚本**。luna 在游戏进程内跨进程
> 操控 assa 主窗（VB6）：把内容写进脚本内容框（id95），再对启动按钮（id92）发
> 鼠标消息——与手动"选中内容 → 点启动"完全同款，全程不开任何窗口。

```lua
-- 直接执行一段 asc 代码(自动按行拆分, UTF-8 自动转 GBK):
local ok, err = doasc('print 你好\nmove 10,10')
if not ok then print('doasc 失败:', err) end

-- 执行 脚本\ 下的 asc 文件(名字可带/不带 .asc 后缀):
local ok2, err2 = runasc('run_lua')
if not ok2 then print('runasc 失败:', err2) end
```

**规则**：

| 项 | 说明 |
|---|---|
| 文件位置 | `runasc` 读 `<assa根>\脚本\<名字>.asc`（无 `.asc`/`.txt` 后缀自动补 `.asc`） |
| 名字消毒 | 拒绝 `..`、盘符 `:`、通配 `*?`、引号尖括号竖线、路径分隔符（只能是文件名） |
| 编码 | lua 串是 UTF-8 → 自动转 GBK 写入；`runasc` 读的文件按磁盘原字节（GBK）直接用 |
| 行拆分 | 按 `\n`/`\r\n` 拆行逐条写入，行数回读校验（写入数 ≠ 实际数会报错） |
| 状态处理 | assa 在跑/在暂停（停止按钮可用）时先自动点停止，**轮询等引擎回到空闲**（启动按钮恢复可用，上限 3 秒）再写入；超时返回 `false,'assa 停止中(脚本收尾慢), 稍后再试'`，不写入 |
| 返回值 | 成功 `true`；失败 `false, 原因字符串`（如 `assa 窗口未找到`、`内容为空`、`启动按钮不可用(assa 忙?)`、`assa 停止中(脚本收尾慢), 稍后再试`、`置内容回读不符: 写N行 实际M行`、`脚本文件不存在或不可读(err=2)`、`脚本名非法`、`代码超64K`） |
| 双发防护 | 点启动后会等引擎接手（停止按钮变可用/启动按钮变灰，上限 500ms）才返回，收窄「连续两次调用撞进启动空窗期」的竞态窗口 |
| 大小上限 | `doasc` 代码串 ≤ 60000 字节；`runasc` 文件 < 64KB（65535 字节） |

**注意**：

- `doasc`/`runasc` **立即返回**（写完内容、点完启动就返回），asc 脚本在 assa 里
  异步跑；要等它跑完，asc 端自己 `print /lua:xxx` 回调 lua（§42）。
- 连续两次调用会互相覆盖内容框（内容框是全局唯一一份）：第二次调用会**自动停掉
  第一个脚本**再启动自己的（最新指令生效）。紧挨着连打也安全（内部已做等待防护），
  想让第一个跑完再发下一条就用 `sleep()` 隔开。
- 内容框（id95）就是执行体本身：启动按钮执行的就是内容框当前各行。

**排障**：`log\luna_log.txt` 里有 `[Luna][asc] doasc/runasc: 置N行, 已点启动`
或 `runasc 打开失败 路径=...`（失败时会打出实际拼出的路径）。

---

### 44. `dlg(文本 [,按钮 [,类型 [,超时ms]]])` / `close()` / `btn(按钮 [,dialogid [,unitid]])` —— 游戏内对话框

> 三件套直接调游戏本体的建窗/销毁函数（源：SaSH sadll `WM_CreateDialog`/`WM_DistoryDialog`
> 同款路径），全程走游戏主线程执行；点击拦截 hook `lssproto_WN_send`(0x48FDC0) 与 sash sadll 同点位。
> 典型用途：**lua 侧数据 → 游戏窗口可视化展示 → asc 通过系统变量 `@[对话.N]` 读取**（lua→asc 的传数通道）。

```lua
-- 造窗: 文本 '\n' 分行, UTF-8 自动转 GBK
local ok, err = dlg('第一行内容\n第二行内容', 'OK|CANCEL', 0)
if not ok then print('dlg 失败:', err) end

-- 造窗 + 阻塞等点击 (sash dlg 原生语义, 第4参超时ms; -1=一直等):
local r = dlg('要做什么?', '确定|取消', 0, 15000)
if r then print(r.button, r.data)      -- 点到: 立即返回表 {row,button,data,sel}
else   print('没人点(超时/窗被关)') end -- 超时: nil (窗留着, 可 close() 或再 dlg)

close()                -- 销毁当前窗
btn('确定')            -- 点击按钮(自定义窗: 只关窗不发包)
btn(3)                 -- 点第 3 行行号按钮
btn('#输入的文字')      -- 输入框置内容并按 OK 发出
```

#### 44.1 `dlg(文本 [, 按钮 [, 类型 [, 超时ms]]])`

| 参数 | 说明 |
|---|---|
| 文本 | UTF-8，`\n` 分行；游戏侧每行约 40 字节（20 汉字）自动折行 |
| 按钮 | `'\|'` 分隔的按钮名组合（默认 `'OK'`），见下表；也可直接给数字位掩码 |
| 类型 | 窗口类型编号，默认 `0`，见 44.3 类型表 |
| 超时ms | **选填**。给了就造窗后**阻塞等点击**（sash dlg 原生语义）：**点到立即返回表** `{row,button,data,sel}`；超时返回 `nil`（窗留着，可 `close()` 或再次 `dlg`）；`-1`=一直等。不给则立即返回 `true,路径`。等待只认**本窗创建之后**的点击（创建时自动清旧残留）；窗被关掉（ESC/走远自动关）会立即返回 `nil,'窗已关闭'` 不空等 |

按钮名（大小写不敏感，中文名可用）：

| 名称 | 位值 | 说明 |
|---|---|---|
| `OK` | 1 | 确定 |
| `CANCEL` | 2 | 取消 |
| `YES` / `确定` / `确认` | 4 | 是 |
| `NO` / `取消` | 8 | 否 |
| `PREV` / `PREVIOUS` / `上一页` / `上一步` | 16 | 上一页 |
| `NEXT` / `下一页` / `下一步` | 32 | 下一页 |

**返回**：成功 `true`；失败 `false, 原因`（`未知按钮名:xxx`、`已有对话框(type=N), 先 close() 或改用 type 0`、
`找不到游戏窗口`、`游戏主窗超时(3秒未响应)`、`游戏未受理(回读type=N)` 等）。

#### 44.2 `close()` 与 `btn(按钮 [, dialogid [, unitid]])`

- `close()`：销毁当前对话框（`windowTypeWN` 置 -1 + 销毁窗口对象）。成功 `true[, 路径]`，无窗 `false,'没有打开的对话框'`。
- `btn()`：**点击 + 自动关窗**（实测链：发包 → 内存销毁 → 服务器回新窗自动弹出）。
  - `btn('确定')` / `btn('OK|CANCEL')`：按钮名 → 位掩码
  - `btn(3)`：行号 1-8（`select=0, data=行号`）
  - `btn('#文字')`：输入框置内容并按 OK 发出（`select=1, data=文字`）
  - `btn('AUTO')`：按当前窗按钮位图优先级自动选（OK→确定→下一页→上一页→取消→CANCEL）
  - `btn('关闭')`：只关窗不发包
  - `btn('买'/'卖'/'出去')`：等同行号 1/2/3（sash 语义）
  - `dialogid`/`unitid` 缺省来源（2026-11-01 起）：优先取 66 包解析的 `dialog.id`/`dialog.npc`（永远跟当前真窗同步），取不到再退回内存 `char.dlgid`/`char.npcid`；坐标发包瞬间现读 `char.x`/`char.y`——通常一个参数就够
  - **自定义 dlg（假 ID 4321/1234）自动判定：只关窗不发包**（回执 `no-send`，纯可视化展示，不碰服务器数据流）。判定依据是**活动标志 + windowTypeWN 比对**，不再读内存——`dlg()` 造窗时游戏会把假 ID 写进 `char.dlgid/char.npcid` 内存，且带输入框等特殊真窗不会刷新它们，旧版按内存判会把真窗误认成自定义窗、**根本不发 67 包**（表现为 `btn('#…')` 返回 true 但服务器毫无反应）
  - 每次真实发包前日志记一行 `[Luna][btn] W67 x=… y=… did=… uid=… sel=… data='…'`（`log\luna_log.txt`），排障第一现场
  - 真实服务器对话框：发 67 号包 + 内存销毁（回执 `subclass`/`timer...`）

**返回**：成功 `true[, 路径]`（`no-send`=自定义窗只关窗 / `close-only`=关闭类按钮 /
`subclass` / `timer 回调线程...`=销毁执行路径）；失败 `false, 原因`。

#### 44.3 对话框类型编号表（0-15，sash 官方文档）

| 编号 | 说明 | | 编号 | 说明 |
|-|-|-|-|-|
| 0 | 文字+按钮对话框 | | 8 | 商品列表+离开 |
| 1 | 文字+输入框+按钮对话框 | | 9 | 声望商品列表+离开 |
| 2 | 文字+行号按钮+按钮对话框 | | 10 | 文字+全屏大空间+按钮对话框 |
| 3 | 选择宠物+按钮对话框 | | 11 | 文字+全屏大空间+输入框+按钮对话框 |
| 4 | 选择队友+按钮对话框 | | 12 | 出售+购买+离开对话框 |
| 5 | 选择宠物或队友+按钮对话框 | | 13 | 商品列表+上一页 |
| 6 | 购买+出售+离开对话框 | | 14 | 家族讯息+OK+离开 |
| 7 | 商品列表+上一页 | | 15 | 家族成员列表+离开 |

**类型使用注意**：

- 本机实测过 `0`（文字+按钮）造窗/读数/销毁全链路；`2`（行号按钮）与 sash 默认一致，行内容格式为 `占用行数|内容`（超出占用行数的行变行按钮）。
- 游戏 `openServerWindow` 限制：**已有窗开着时**，只有类型 `0/33/36/39/42` 能直接顶掉旧窗，其余类型会被丢弃——所以 `dlg` 对非 0 类型做了预检（`已有对话框(type=N), 先 close() 或改用 type 0`）。
- 类型 3-9、12-15 是商店/组队等专用窗，数据格式各异（`|` 分段），非测试状态慎用。

#### 44.4 实测记录与排障

- 造窗成功：`wt=0`（受理）、`handle` 非 0、`flag=1`；`close` 后 `wt=-1 handle=0 flag=0` 复位，不崩。
- **数据通道**：`dlg` 写入的文本，asc `let @s,=,@[对话.N]` 原样读回（已验证 3 行）。
- 注意 `0x5676FD`（mod 的对话框地址）与 assa `@[对话.N]` 实际读的缓冲**不是同一处**（luna 回读是旧聊天残留，asc 读到的才是窗口内容）——以 asc 读取为准。
- 自定义窗点击回执 `no-send` = 未发包（符合预期）；真实窗点击后新窗未弹 → 检查是否回执 `false` 及原因字符串。
- 实现路径回执：`subclass`=子类化窗口同步执行；`timer ...`=定时器回调执行（含回调线程 tid 校验）。

---

### 45. `exit()` —— 无条件结束脚本

```lua
exit()
```

脚本执行到它时**立即、无条件**结束整个脚本线程，不会返回：

- **寻路一并终止**：正在跑的 `path.walk` / `path.map`（含跨图推进、等战斗挂起、等换图）立刻清掉，不发完成回调、不屏显错误；
- **`pcall` 也拦不住**：exit 抛出的结束信号由计数钩子兜底（每 10 条 Lua 指令检查一次），就算脚本把错误包进 `pcall` 吞掉，也会立刻再次抛出——想逃是逃不掉的；
- **与 106 表右键"停止"等效**：脚本状态槽清零、锁释放，走的是同一条收尾路径；
- 控制台显示 `[Luna] exit() 结束脚本`（脚本报错形式，属正常提示）。

典型用法——满足条件就整脚本收工：

```lua
if char.hp <= 0 then
    cout('人物已倒地, 脚本收工')
    exit()          -- 到这里整个脚本停, 不会执行后面的代码
end
```

注意：`exit()` 之后的代码永远不会执行；只想结束一段逻辑请用 `return`（在函数内）或把主体包进 `if`。

---

### 46. `getdaily([超时ms])` / `daily` 表（任务日志）

```lua
getdaily()          -- 发 121 取 120，默认等 1500ms；成功 true，超时 false
```

向服务器要一份任务日志快照，收到 120 号包后**整表重建** `daily`（旧条目全部清掉，服务器给什么就是什么）：

| 写法 | 说明 |
|---|---|
| `daily.n` / `#daily` | 条目数（服务器原样给定，同名任务不合并） |
| `daily[i]` | 第 i 条（`1..n`），遍历用 `for i = 1, #daily do` |
| `daily[i].id` | 任务号（数字） |
| `daily[i].name` | 任务名（UTF-8，名字里的空格原样保留） |
| `daily[i].state` | 状态数值：`0` 无 / `1` 进行中 / `2` 已完成 |
| `daily[i].stateText` | 状态中文：`无` / `进行中` / `已完成` |
| `daily:find(名字)` | 按名字**模糊**找（子串），返回条目或 `nil` |
| `daily:state(名字)` | 只取状态串；表里没这个名字返回 `nil` |

同名任务服务器会给多条（如 `#5 托马任务` 既有「已完成」又有「进行中」）：**只要其中一条是已完成，`find` / `state` 就返回已完成那条**；全都是进行中才返回最后一条。但 `#daily` / `daily[i]` 仍是原始条目（重复不合并）。

```lua
print('getdaily ->', getdaily(), 'n =', #daily)
for i = 1, #daily do
    print(i, daily[i].id, daily[i].name, daily[i].stateText)
end

print(daily:state('托马任务'))     -- 已完成
print(daily:state('6转领宠装'))    -- 进行中
print(daily:state('不存在的任务')) -- nil

local e = daily:find('水田')
if e then print(e.id, e.stateText) end
```

注意：

- `getdaily()` 是**同步等回包**的（等待期间会释放脚本锁，收包线程照常解析），网络慢可传大一点：`getdaily(3000)`。
- 未调用过 `getdaily()` 时 `daily` 表就存在但为空，`#daily == 0`，`for` 不会报错。
- 服务器快照语义：脚本里不要手动改 `daily`，下次 `getdaily()` 会整表覆盖。

---

### 47. 登录状态与 token 保活（后台自动）

服务端 token 默认 1 小时有效，luna 在后台自动续期，正常情况下不用管：

- **启动即检查**，之后每 **2 分钟**检查一次；到期前 **15 分钟**开始续期，保证在过期前续上。
- **寻路入口先续期**：`path.walk` / `path.map` 判定「未登录」时会先尝试续期一次，续上就直接继续走，
  不再要求重新登录。
- **提示区分**：真续不上才提示——「登录已失效，请重新登录」= 服务端明确拒绝（token 过期 / 被踢）；
  「未登录，请先在登录框登录」= 本机还没有登录过。
- 挂机很久后界面看着仍是登录态、寻路却说「未登录」，一般是续期刚好没赶上，重试一次即可。

---

## 脚本结构建议

```lua
-- ===== 初始化 =====
local base = module_base()
local hp_offset  = 0x62BE98
local name_offset = 0x62BEF8

-- ===== 工具函数 =====
function get_player_info()
    local hp   = peek(base + hp_offset)
    local name = peek(base + name_offset, 'str')
    return name, hp
end

-- ===== 主流程 =====
function main()
    local name, hp = get_player_info()
    cout('角色:', name, '血量:', hp)

    -- 查看周围单位
    cout('周围单位数:', unit.n)
    for id, u in pairs(unit) do
        cout(u.name, u.x, u.y)
    end

    -- 查找指定 NPC
    local doc = unit:find('医生')
    if doc then
        cout('医生在:', doc.x, doc.y)
    end
end

main()
return 'done'
```

---

## 注意事项

1. **地址必须加 `0x` 前缀**：`0x462BE98` 是十六进制，`462BE98` 是十进制，二者指不同地址。
2. **优先使用 `module_base() + 偏移`**：游戏每次启动基址可能变化（ASLR），不应硬编码绝对地址。
3. **脚本编码**：`luna_cmd.txt` 必须以 **UTF-8** 编码保存，否则中文乱码。
4. **`return` 放末尾**：`return` 会终止当前脚本块，写在中间的代码不会执行。
5. **内存写入谨慎**：`poke` 直接修改游戏内存，写错地址可能导致游戏崩溃。
6. **文件大小限制**：`luna_cmd.txt` 当前限制 4KB，超长脚本建议拆分或用 `dofile` 加载。
7. **`unit` 表生命周期**：`unit` 表在换地图时会自动清空，脚本中不应缓存旧的子表引用。每次使用前应重新查询。
8. **`unit:find` 安全访问**：查找可能返回 `nil`，访问字段前务必判空（`if u then ... end`）。
9. **`npc` 表只读**：`npc` 表由引擎自动维护并持久化到 `lib\npc.json`，Lua 脚本不应尝试修改它。

---

## 总结

Luna v2.0 在原有的内存读写 + 屏幕输出 API 基础上，新增了 `unit` 表（实时周围单位查询）、`npc` 表（固定 NPC 持久化记录）、`item` 表（装备背包物品）、`recv_packet` 变量（最新解码收包）和 `cout`（彩色表展开输出），配合 Lua 5.5 标准库，可以编写任意复杂度的游戏自动化脚本。脚本通过文件触发，热更新无需重启游戏。


---

## 25. 彩色日志 `log.*`

### 25.1 四个级别

| 函数 | 颜色 | 用途 | 例子 |
|---|---|---|---|
| `log.error(...)` | **亮红** | 出错了,脚本要注意 | `log.error('找不到目标')` |
| `log.warn(...)` | **亮黄** | 有问题但还能继续 | `log.warn('血量偏低')` |
| `log.info(...)` | **亮青** | 普通信息 | `log.info('hp = ' .. hp)` |
| `log.debug(...)` | **亮白** | 调试细节 | `log.debug('调试信息')` |

每条日志前面带一个级别前缀(`[error]` `[warn]` `[info]` `[debug]`,全小写),
**颜色 = 严重度**,刷屏时红/黄自己会跳出来。控制台与 editer 转档**逐字节相同**。

### 25.2 用法

```lua
log.debug('调试信息')
log.info('hp = ' .. hp)
log.warn('血量偏低')
log.error('找不到目标')

-- 多参数, 格式和 con() 完全一样(表格会自动展开)
log.info('坐标', char.x, char.y)
log.info('背包:', { hp = 100, name = '药水' })
```

### 25.3 级别过滤 `log.level`

`log.level` 是个数字, 只显示 **级别 <= log.level** 的日志:

| log.level | 显示 |
|---|---|
| 4(默认) | 全部 |
| 3 | error / warn / info |
| 2 | error / warn |
| 1 | 只有 error |

```lua
log.level = 2      -- 调试阶段只留要紧的
-- ... 一堆调试 ...
log.level = 4      -- 调回来
```

### 25.4 实现要点

- 控制台颜色 = `SetConsoleTextAttribute`, **写完立刻还原属性**,
  所以 `con()` 的输出还是原来的默认色, 不会被染色
- 格式化复用了 `con()` 的那套规则(表格展开 / 引号 / 缩进),
  两边排版完全一致
- 同时写一份到 `OutputDebugStringA`(DebugView 能看)
- 注册在 `luna_api.c` 的 `luna_register_api()` 里, **所有版本都有**(公开版也一样)

### 25.5 转档到 editer(2026-10-23 新增)

`con()` 和 `log.*` 的输出, 除了写控制台, 还会**原样追加一份**写进
`user\luna_out.txt`; editer 的 `assa_luna` 插件低频轮询这个文件,
逐行送进**日志面板**。

| 项 | 行为 |
|---|---|
| 文件位置 | `<工具目录>\Lite_XL\user\luna_out.txt` |
| 谁会转档 | `con()` · `log.error/warn/info/debug` |
| 谁**不**转档 | `print()` / `cout()` —— 那两个是打给玩家看的游戏画面, 不是开发调试 |
| 行前缀 | `[con]` `[error]` `[warn]` `[info]` `[debug]`(全小写) |
| 控制台前缀 | 不变, 仍是 `[ERROR]` `[WARN ]` `[INFO ]` `[DEBUG]`(大写、带对齐空格) |
| 字节一致 | 与控制台**逐字节相同**, 不做任何额外编码/换行转换 |
| 文件上限 | 512 KB, 超过自动截断重来 |
| editer 侧 | **常开**、无需开关; 0.25s 轮询一次; 启动时只从文件末尾开始收, 不回放历史 |

**为什么要分大小写**: 控制台那套 `[WARN ]` 是为了四级对齐才补的空格, 直接搬进
editer 日志面板会多出个空隙; 文件这边用小写紧排, 与 `[con]` 同风格。

**改动位置**(需要重编 + 重新进游戏才生效):
- `src/luna_core.c` —— 新增 `luna_out_line()`(二进制追加写, 见函数内注释)
- `src/packet_hook.c` —— `l_dump()` 末尾加一行
- `src/luna_api.c` —— `l_log_common()` 拆出正文与两份带 tag 的完整行
- `Lite_XL/user/plugins/assa_luna.lua` —— 新增轮询线程

**注意**: 用**二进制模式**打开该文件。改用文本模式时 Windows 会把正文里的 `\n`
再翻成 `\r\n`, 与已有的 `\r` 叠成 `\r\r\n` —— 控制台看不出来, 但按文本解析会
多出一整行空行(实测踩过, 已在函数注释里留档)。

---

### 48. `addr` 表（名片匣）

名片匣里存的名片，登录后由服务器自动下发（30 号整册包），名片增删时单格更新（31 号包）。最多 **80 张**，表自动维护，脚本直接读。

#### 48.1 查表

| 用法 | 说明 |
|---|---|
| `addr.n` / `#addr` | 当前名片张数（两者恒等） |
| `addr[i]` | 第 i 张名片子表，`i` 为 `1..addr.n`（空格不占位置） |
| `addr:find(名字片段)` | 按名字模糊查找，返回索引（1基）；找不到返回 `nil` |

#### 48.2 名片子表字段

| 字段 | 说明 |
|---|---|
| `slot` | 这张名片在名片匣里的格号（1基），空格会跳过，所以 `slot` 不一定等于索引 |
| `name` | 角色名字 |
| `level` | 角色等级 |
| `dp` | 斗技点 |
| `online` | 在线星球编号，`0` 表示离线 |
| `modelid` | 造型编号 |
| `transmigration` | 转生次数 |
| `valid` | 是否有效（表内的项恒为 `true`） |

#### 48.3 用法示例

```lua
cout('名片数:', addr.n)
for i = 1, #addr do
    local c = addr[i]
    cout(i, c.slot, c.name, c.level, c.online)
end
local i = addr:find('小明')
if i then cout('找到:', addr[i].name, '等级', addr[i].level) end
```

**注意**：名字是模糊匹配（子串），`addr:find` 返回的是表的索引（给 `addr[i]` 用），不是名片匣格号（`slot`）。
