# Luna 简介

> **当前版本：v1.7.0**（2026-11-15）
> **适用系统：Windows 7 及以上**（Win7 / 8 / 8.1 / 10 / 11，32 位程序，64 位系统直接可用）
> **脚本引擎：Lua 5.5.1**（官方 Lua，静态编译进 `lib\luna_core.dll`，另加一项 `!` 语法增强，见第三节）

---

## 一、Luna 是什么

Luna 是给《石器时代》（StoneAge / SA）用的**游戏内 Lua 脚本引擎**。它通过 DLL 注入把 Lua 解释器直接嵌进游戏进程，脚本跑在游戏里面，可以直接读游戏内存、发游戏封包、查游戏里的角色/宠物/物品/地图/战斗数据。

它与 assa 是**共存、互补**的关系，不是替换：

- **assa** 用原来的 asc 脚本语言，负责界面、脚本面板和它自己的一套指令；
- **Luna** 加了一层完整的 Lua 引擎，负责复杂逻辑、数据计算和底层操作；
- 两边**可以互相调用代码、互相启动对方的脚本文件**（第四节），老 asc 脚本一点不用改就能继续用。

写好的 `.lua` 脚本放在安装目录的 `script\` 下，用自带的编辑器 `Lite_XL\editer.exe` 打开，双击文件树里的脚本就能运行。

本版为**网络版**：账号登录后使用，寻路规则与验证码识别模型的重活放在云端，客户端只负责执行；对外发布的是**一份全兼容补丁**，Win7 及以上通吃，不用区分系统版本。

---

## 二、版本、环境与编码

| 项 | 说明 |
|---|---|
| 当前版本 | **Luna v1.7.0**（进游戏时画面会打一行 `[Luna] Luna v1.7.0 decode 就绪`） |
| API 文档 | 同目录 `Luna_API.md`，标题对应 v1.7.0 |
| Lua 引擎 | **Lua 5.5.1**（官方 2026-07 版，静态链接；不是 lua51.dll 那种老 5.1） |
| 脚本编码 | **UTF-8**（脚本里直接写中文；与游戏通信时引擎自动 UTF-8 ↔ GBK 转换） |
| 适用系统 | **Windows 7 及以上**，含 Win8 / 8.1 / 10 / 11 |
| 更新方式 | 退出游戏 → 覆盖 `luna_loader.dll`（根目录）、`lib\luna_loader.dll`、`lib\luna_core.dll` → 重启；脚本、配置、地图缓存都不用删 |

> 说明：Win7 是实际下限（程序用到了系统自带的 bcrypt.dll，Vista 才有）。XP 不在支持范围内。

---

## 三、Lua 语法增强：可以用 `!`

Luna 内置的 Lua 在**完全保留官方语法**的前提下，加了一条 C 风格的别名，写脚本时更顺手：

| 标准 Lua 写法 | Luna 里也可以写 | 含义 |
|---|---|---|
| `a ~= b` | `a != b` | 不等于 |
| `not x` | `!x` | 逻辑非 |
| `not (a == b)` | `!(a == b)` | 对整句取反 |
| `a ~ b` | `a ~ b`（不变） | 位异或，仍是 `~` |

**两种写法可以混用**，老脚本一个字都不用改；`~=`、`not` 照常有效。

几个能直接跑的例子（安装目录里 `script\my_test\test_not.lua` 就是这条语法的自检脚本）：

```lua
local a, b = 1, 2

if a != b and !(a == b) then
    con('不等于、取反都正常')
end

local s = nil
if !s then print('空值') end                 -- 等价 if not s then

if char.name != '' then print(char.name) end
until path.state() != 'walk'                 -- repeat 条件里同样能用
```

**两个要注意的地方**：

1. `!` 就是 `not` 的别名，**优先级和 `not` 完全一样**（高于比较运算）。所以 `!a == b` 的意思是 `(!a) == b`，**想对整个表达式取反必须加括号**写成 `!(a == b)`。
2. `!=` 必须连写，中间不能有空格；`!` 只作逻辑非，不是 C 里的按位取反。

---

## 四、Lua 与 ASC 双向互通（含文件互通）

这是 Luna 最有特色的能力：**两套语言不是各跑各的，而是四个方向都能互相启动**——既能传一段代码，也能直接跑对方的文件。

| 方向 | 写法 | 作用 |
|---|---|---|
| asc → lua **文件** | `print /lua:脚本名` | 启动 `script\脚本名.lua` |
| asc → lua **代码** | `print /luac:一段代码` | 不落文件，直接执行 |
| lua → asc **文件** | `runasc('脚本名')` | 启动 `脚本\脚本名.asc` |
| lua → asc **代码** | `doasc('一段代码')` | 不落文件，直接执行 |

### 案例 1：asc 里启动一个 lua 文件

```asc
print /lua:一键往返漆黑20        ' 跑 script\一键往返漆黑20.lua
print /lua:clear.lua             ' 带后缀也行，可写子目录
```

### 案例 2：asc 里直接执行 lua 代码

```asc
print /luac:print(map.id;map.x;map.y)       ' 屏幕上打当前坐标
print /luac:send(38;2)                       ' 直接发包
print /luac:sobmp()                          ' 直接调打码
```

> **关键约定**：asc 的 `print 内容,颜色,x,y` 里逗号是参数分隔符，会把代码切断，所以**片段里的逗号一律写成 `;`**（2026-11-05 起，原 `$` 转义已废弃）；要字面分号写 `;;`。例如 `send(38;2)` 等于执行 `send(38,2)`，`local t={1;2;3}` 等于 `{1,2,3}`。带复杂逻辑、字符串、中文的代码建议直接写成 `.lua` 文件，用案例 1 的方式跑。

### 案例 3：lua 反过来指挥 asc

```lua
-- 直接送一段 asc 代码过去（多行用 \n，UTF-8 自动转 GBK）
local ok, err = doasc('print 你好\nmove 10,10')
if !ok then con('doasc 失败:', err) end

-- 直接跑 assa 的脚本文件（安装目录 脚本\ 下）
local ok2, err2 = runasc('run_lua')          -- 后缀可省，自动补 .asc
if !ok2 then con('runasc 失败:', err2) end
```

安装目录里 `script\lua_test\test_doasc.lua`、`script\my_test\test_runasc.lua` 就是这两个 API 的现成例子，`脚本\run_lua.asc` 是被调的 asc 文件。

### 案例 4：两边文件互通 + 回调闭环（完整一圈）

```lua
-- 【lua 脚本】script\demo.lua
dlg('选项A\n选项B', 'OK', 0)   -- 在游戏里造一个对话框，文本自动进 @[对话.N]
runasc('run_lua')              -- 启动 asc 文件
```

```asc
' 【asc 文件】脚本\run_lua.asc
print @[对话.1]                ' 读到 lua 刚写进对话框的内容
print @[对话.2]
print /lua:下一步              ' 再回调 script\下一步.lua，形成闭环
```

`dlg()` 造的窗口内容能被 asc 用 `@[对话.N]` 读到，这是 **lua → asc 传数据**的通道；反过来 asc 用 `print /lua:名字` 把控制权交回 lua。这样复杂流程可以用 Lua 算、用 assa 显示，两边各干各擅长的。

**互通时的几条规矩**：

- 同一时刻**只有一个 lua 脚本在跑**；`/lua:` 遇到忙会提示并排队，`/luac:` 片段遇忙会丢弃并提示。
- `doasc()` / `runasc()` **立即返回**，asc 脚本在 assa 里异步跑；要等它跑完，让 asc 端用 `print /lua:xxx` 回调。
- 文件名只认本目录下的文件，不许带 `..`、盘符、通配符；lua 文件在 `script\`，asc 文件在 `脚本\`。
- 片段最长 500 字节，脚本文件最长 64KB；`runasc` / `doasc` 的代码自动按行写入，返回 `true` 或 `false, 原因`。

---

## 五、发包与内存读写

Luna 跑在游戏进程内，所以既能**直接发协议包**，也能**直接读写游戏内存**。

### 发包 `send(包号, ...)`

字段按 Lua 类型自动判定编码（整数 / 字符串 / 布尔），末尾自动补校验和，**不用写类型串**；中文字符串自动 UTF-8 → GBK，直接写中文即可。

```lua
send(48, 33)                 -- 关窗
send(94, 'S|P')              -- 银行操作
send(62, '小火龙')           -- 改名，中文自动转码
send(67, char.x, char.y, char.dlgid, char.npcid, 0, 'C')
```

相关的还有 `say('内容', 颜色)` 说话、`redirect('H|12')` / `redirect_pet('W|0|12')` 改下一条战斗指令、`redirected()` 查改道次数。收包侧有 `recv_packet`（最新解码封包原文）、`recv_dec` 协议对照表，以及由收包自动刷新的 `unit` / `item` / `battle` / `map` 等数据表。

> 发包前请确认包号与字段格式，错误的包可能导致掉线。

### 内存读写

`module_base()` 取模块基址，`peek` / `poke` 按类型读写，另有 `readint` / `readbyte` / `readstr` / `writeint` / `writestr` 和 `gbk2utf8` / `utf82gbk` 便于处理中文。

```lua
local base = module_base()

local hp = peek(base + 0x62BE98, 'i32')     -- 读 4 字节整数
local x  = peek(base + 0x2000, 'f32')       -- 读浮点
local nm = peek(base + 0x62BEF8, 'str')     -- 读 \0 结尾字符串

poke(base + 0x62BE98, 9999, 'i32')          -- 写整数
poke(base + 0x62BEF8, '新名字', 'str')      -- 写字符串
```

支持的类型：`i32` / `u32` / `i16` / `u16` / `i8` / `u8` / `f32` / `str`（默认 `i32`）。

---

## 六、其它能力一览

| 能力 | 说明 |
|---|---|
| **跨图寻路** | `path.find` / `path.walk` / `path.map(mapid)`，A* 最短路、自动过传点、长途跨图，成功显示图链、失败显示原因；按服分别保存学到的门边表 |
| **战斗托管** | `script\battle\battle_char.lua`（人物）与 `battle_pet.lua`（宠物）每回合各跑一次，返回值当成本回合战斗指令；**改完保存下一回合立即生效**，任何异常都自动放行 assa 原包，不会卡战斗 |
| **验证码识别** | 云端模型识别，`sobmp()` 直接调；被加速器劫持 TCP 的用户可在 `lib\luna.ini` 的 `[net]` 段加 `udp_captcha=1` 走 UDP 旁路（默认 0，改完不用重启） |
| **游戏数据表** | `char` / `pet` / `magic` / `skill` / `team` / `unit` / `npc` / `item` / `bag` / `map` / `battle` / `dialog` / `chat` / `game`，全都随游戏封包实时刷新，直接当 Lua 表读 |
| **任务日志** | `getdaily()` 向服务器要一次任务快照，条目进 `daily` 表（`id`/`name`/`state`）；`daily:find(名字)` / `daily:state(名字)` 按名模糊查，同名任务任一已完成即按已完成 |
| **对话框** | `dlg()` 造窗、`btn()` 点按钮、`close()` 关窗，可阻塞等点击并取回结果；配合 asc 的 `@[对话.N]` 传数据 |
| **设置直写** | `set('战斗物品补气', 30)` 不开窗改 assa 设置，`saveset` / `loadset` 一键存读 `.SET` 配置文件 |
| **扩展库** | `require('win')` / `require('str')` 调 `lib\win.dll`、`lib\str.dll`，可操作窗口、播声音、读写文件等 |
| **日志与调试** | `print` 打游戏屏、`cout` 彩色展开表、`con` 打控制台、`log.info/warn/error/debug` 分级彩色日志；控制台输出转档到 `Lite_XL\user\luna_out.txt` |
| **脚本编辑器** | `Lite_XL\editer.exe`，lua / asc 双标签、指令树、文件树双击运行、行号与当前行、**断点 / 单步 F11 / F10 调试**、脚本加密解密、日志面板 |
| **控制台** | 右上角 X 已摘除防误关游戏，要关闭请按 **Ctrl+Alt+Q** 并确认 |
| **网络授权** | 账号密码登录，权限与有效期由服务端管理；支持共享试玩号多机同时登录；规则与识别模型在云端，客户端不留核心资产 |

---

## 七、随包文档导航

| 文件 | 看什么 |
|---|---|
| `luna简介.md` | 本文件，整体介绍与快速上手 |
| `Luna_API.md` | **总 API 参考**（全部函数、参数、示例） |
| `Path_API.md` | 寻路 API 详解 |
| `Battle_API.md` | 战斗托管说明 |
| `set_api.md` | assa 设置直写 |
| `Assa_API.md` | assa / asc 原生指令大全 |
| `win.dll.md` | win 扩展库（窗口、文件、声音等） |
| `editer.md` | 脚本编辑器与调试用法 |
| `SA_protocol.md` | 游戏封包协议资料 |
| `luna更新日志.md` | 每次更新改了什么、要怎么操作 |

---

## 八、三步开始

1. 把 `.lua` 脚本放进安装目录的 `script\` 下（**UTF-8 编码**，中文可直接写）。
2. 打开 `Lite_XL\editer.exe`，在右栏文件树里双击脚本即运行；或在游戏脚本面板勾选「lua」后运行。
3. 看游戏屏幕 / 控制台 / `Lite_XL\user\luna_out.txt` 里的输出；复杂流程参考第四节的双向互通案例。

> 脚本报错、文件路径、asc 互调失败等原因都会打在控制台并转档，排障先看 `log\luna_log.txt`。
> 更新补丁只需覆盖三处 DLL，**脚本、边表、地图缓存、配置文件都不用删**。
