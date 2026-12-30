# Luna 简介 v1.7.0

给《石器时代》用的**游戏内 Lua 脚本引擎**：Lua 5.5.1 静态编译进 `lib\luna_core.dll`，注入游戏进程运行，能直接读游戏数据、收发封包、操作内存。与 assa **共存互补**（assa 管界面和 asc 指令，Luna 管复杂逻辑），老 asc 脚本不用改。

- 系统：Windows 7 及以上（32 位程序，64 位系统直接可用）
- 脚本编码：UTF-8，中文直接写
- 更新：退出游戏 → 覆盖 `luna_loader.dll`（根目录）、`lib\luna_loader.dll`、`lib\luna_core.dll` → 重启；脚本、配置、地图缓存都不用删

## 亮点

- **Lua × ASC 双向互通**：asc 能跑 Lua 文件/代码，Lua 也能跑 asc 文件/代码；变量两侧互通
- **跨图寻路**：A* 最短路、自动过传点、按服学习门边，失败给出原因
- **战斗托管**：人物/宠物各一个 Lua 文件，每回合跑一次决定指令，异常自动放行 assa 原包，不会卡战斗
- **云端验证码识别**：`sobmp()` 一句话调用，模型在云端
- **内存与封包直通**：`send` 发包、`peek`/`poke` 读写内存
- **实时数据表**：`char`/`pet`/`unit`/`item`/`battle`/`map` 等随封包刷新，直接当 Lua 表读

## 特点

- 官方 Lua 5.5.1（不是老的 lua51），保留全部标准语法
- 语法糖：`a != b`、`!x` 可直接写（`!` 优先级同 `not`，整句取反要写 `!(a == b)`；`!=` 不能有空格）
- **一个 luna 进程只有一个 Lua 状态**：脚本之间 Lua 全局变量、`__ascvar` 镜像、ASC 变量都保留，直到关闭 luna；`local` 和临时量出作用域即失效
- ASC 变量表每轮脚本启动会被 ASSA 清空，Luna 自动按备份补回，所以跨脚本能直接读
- 单文件全兼容补丁，Win7 及以上通吃，不用区分系统版本

## 功能

| 能力 | 入口 |
|---|---|
| 双向互通 | `print /lua:名字`（asc→lua 文件）、asc 直接写 Lua 行、`runasc()`、`doasc()` |
| 寻路 | `path.find` / `path.walk` / `path.map(mapid)` |
| 战斗托管 | `script\battle\battle_char.lua`、`battle_pet.lua` |
| 验证码 | `sobmp()`；被加速器劫持 TCP 时在 `lib\luna.ini` 的 `[net]` 加 `udp_captcha=1` |
| 发包/收包 | `send()`、`say()`、`redirect()`、`recv_packet`、`recv_dec` |
| 内存 | `module_base()`、`peek`/`poke`、`readint`/`readstr`/`writeint`/`writestr`、`gbk2utf8`/`utf82gbk` |
| 数据表 | `char` `pet` `magic` `skill` `team` `unit` `npc` `item` `bag` `map` `battle` `dialog` `chat` `game` |
| 任务日志 | `getdaily()` → `daily` 表，`daily:find()` / `daily:state()` |
| 对话框 | `dlg()` / `btn()` / `close()`，内容可被 asc 用 `@[对话.N]` 读 |
| 设置 | `set('项', 值)`、`saveset` / `loadset` |
| 扩展库 | `require('win')`、`require('str')` |
| 输出调试 | `print`（游戏屏）、`cout`（彩色表）、`con`（控制台）、`log.info/warn/error/debug` |
| 编辑器 | `Lite_XL\editer.exe`：双标签、指令树、断点、单步 F11/F10、加密解密；「脚本制作」窗的脚本内容框支持标点自动配对（`' " ( [ {` 自动补右半、右半跳过、选区包裹、Ctrl+Z 整对撤销） |

## 注意事项

1. **同一时刻只有一个 Lua 脚本在跑**：`/lua:` 遇到忙会提示排队，ASC 里直写的 Lua 行在忙时会被丢弃并提示。
2. `doasc()` / `runasc()` **立即返回**，asc 在 assa 里异步执行；要等结果就让它用 `print /lua:xxx` 回调。
3. **文件与大小限制**：只认本目录下的文件（Lua 在 `script\`，asc 在 `脚本\`），不许带 `..`、盘符、通配符。
   - Lua 脚本文件：不超过 **256KB**（262144 字节），超过会提示「超过上限 256KB」并拒绝启动；
   - ASC 脚本文件（编辑器 / 远程运行）：不超过 **8MB**，且不超过 **20000 行**；
   - `runasc()` 读的 asc 文件：小于 **64KB**（65535 字节），超过报「脚本文件为空或超64K」；
   - `doasc()` 的代码串：不超过 **60000 字节**，超过报「代码超64K」；
   - ASC 单行长度：不超过 **1023 字符**，超了语法检查报「行过长」。
4. **中文 ASC 变量在 Lua 里不能直接当变量名**（会报 `unexpected symbol near '<\229>'`）：用 `ascval('名字')` 读、`ascval('名字', 新值)` 写；老写法 `__ascvar['名字']` 仍可用。数值变量返回数字，文本返回字符串。
5. 发包前确认包号与字段格式，**错误封包可能导致掉线**。
6. 控制台右上角 X 已摘除防误关游戏，要关闭按 **Ctrl+Alt+Q** 并确认。
7. ASC 里直写 Lua 时，单个 `;` 会按历史约定还原成 `,`；要字面分号写 `;;`。复杂逻辑建议写成 `.lua` 文件。
8. 脚本报错、路径问题都会打控制台并转档到 `Lite_XL\user\luna_out.txt`，排障先看 `log\luna_log.txt`。

## 三步开始

1. 脚本放进 `script\`（**UTF-8**，中文直接写）。
2. 打开 `Lite_XL\editer.exe`，文件树双击运行；或在游戏脚本面板勾选「lua」后运行。
3. 看游戏屏幕 / 控制台 / `luna_out.txt` 的输出。

## 文档导航（docs 目录）

| 文件 | 内容 |
|---|---|
| `Luna_API.md` | 总 API 参考 |
| `asc_lua混编.md` | asc 与 Lua 混编写法 |
| `asc_api改造.md` | Luna 对 asc 命令的改造记录 |
| `asc系统变量.md` | `@[...]` 内置变量速查 |
| `Path_API.md` | 寻路 API |
| `Battle_API.md` | 战斗托管 |
| `set_api.md` | assa 设置直写 |
| `Assa_API.md` | asc 原生指令大全 |
| `win.dll.md` | win 扩展库 |
| `editer.md` | 编辑器与调试 |
| `SA_protocol.md` | 封包协议资料 |
| `luna1.7.0版更新日志.md` | 每版改了什么、怎么操作 |
