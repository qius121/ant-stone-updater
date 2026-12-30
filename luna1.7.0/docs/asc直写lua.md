# ASC 直写 Lua

在 ASC 脚本中直接编写标准 Lua 代码，执行时自动转到 `luna.exe` 进程里的 Lua 虚拟机（与 `print /luac:` 共用同一个 VM、同一个全局环境）。

> **最重要的一条：Lua 语法必须严格、完整。**
> ASC 只负责“把哪一行交给 Lua”，它不会帮你补括号、不会补 `end`。
> 写法不完整的行会原样丢给 Lua 直接报语法错误；
> 而首词是 ASC 原生命令、或整行不符合 Lua 判定条件的，会被 Assa 当作自己的语句处理。
> 写之前先确认：**这一行是合法 Lua 吗？**

> **长度限制（务必记住）：**
> - **单行上限：1024 字节**（中文按 GBK 2 字节/字算，≈ 500 个汉字）。超过这一行取不到原文，**整行不会被接管**。
> - **单个 `do ... end` 段上限：32768 字节（32KB）**。按每行 20 字节的纯英文算约 1600 行，中文行按 2 字节/字折算。
>   超出后**该行及后续行都不再进缓冲**，trace 打 `CMD BLK 超长丢弃`，已收集的部分照常执行。
> - **实际写代码时建议单段控制在 30000 字节以内**；太长就拆成多个 `do ... end` 段，段与段之间共享全局变量和函数。
> - 实测：**400 行**的段（约 20KB）可正常跑完。

- 源码：`E:\game\sa\tools\luna_net_c\src\luna_loader.c`（ASC 侧）、`luna_core.c`（Lua 侧）
- 日志：`E:\game\sa\tools\luna_net_all\luna_asc_trace.log`

---

## 1. 功能总览

| 功能 | 写法 | 说明 |
| --- | --- | --- |
| 单行 Lua | `cout("hi")` | 整行原样投给 Lua |
| 多行代码段 | `do` … `end` | 段内所有行拼成一个 chunk，可写循环/条件/函数 |
| 变量跨行 | `local a,b=1,2` | 行首 `local` 自动去掉，变成全局赋值 |
| 函数定义 | 放在 `do` 段内 | 定义为全局函数，段外可调用 |
| 函数调用 | `greet("x")` | 带括号的调用行自动识别 |
| 注释 | `-- 内容` | 只支持 Lua 的 `--` |
| 与 ASC 混用 | `dim @a` / `let` / `print` | ASC 原生命令保持原行为 |
| ASC 变量进 Lua | `dim @a`、`let @a,=,100` 后写 `cout(a)` | 变量自动同步成 Lua 全局名 `a` |
| 兼容旧写法 | `print /luac:代码` | 与直写并存，互不影响 |
| 大小写 | `Cout("x")` | 首词按白名单自愈成 `cout` |
| **长度限制** | **单行 ≤ 1024 字节** | **单个 `do ... end` 段 ≤ 32768 字节（32KB），建议 ≤ 30000** |

---

## 2. 写法详解

### 2.1 单行 Lua

```lua
cout("hello lua")
path.npc("药店")
x = 123
cout(x)
greet("c++")
```

规则：函数调用**必须带括号**；一行写完一条完整语句。

### 2.2 Lua 代码段：`do ... end`

以 `do` 开头，配平到 `end` 后整段作为一个 chunk 执行：

```lua
do
  cout("段开始")
  for i = 1, 3 do
    cout("i = "..i)
  end
  if x > 10 then
    cout("大于10")
  else
    cout("不大于10")
  end
  function greet(n)
    cout("hi "..n)
  end
  greet("lua")
end
greet("c++")
```

要点：

- `function greet` 定义在段内，但它是**全局函数**，出了 `do` 段照样能调用；
- 段内可以自由嵌套 `for ... do ... end`、`while ... do ... end`、`if ... then ... end`、`function ... end`、以及内层 `do ... end`；
- **段内是纯 Lua 环境**：`print`、`set`、`if` 这些名字不会被 ASC 抢走，可以正常用；
- 代价：段内也不能再混写 ASC 语法（`dim @a` 之类会当 Lua 解析）。

### 2.3 变量

每行是独立的 Lua chunk，`local` 只活一行。为了满足“变量跨行可用”，
行首 `local` 会被自动去掉，等价于全局赋值：

```lua
local a,b=1,2
cout(a,b)      -- 1   2
x = a + b
cout(x)        -- 3
```

变量名**大小写要一致**（Lua 区分大小写），建议全部小写。

### 2.4 注释

```lua
cout(a,b) -- 输出a和b
```

只认 `--`。全角符号、`←`、`//`、`#` 都会导致语法错误。

### 2.5 与 ASC 原生命令混用（ASC 变量自动同步进 Lua）

`dim` 定义的变量会被自动同步成 Lua 全局变量，Lua 里**直接用名字**读取，不用写 `@`：

```lua
cls
dim @a,@name,@age
let @a,=,100
print @a
cout('a = ', a)        -- a = 100
let @name,=,Tom
let @age,=,18
cout(name,age)         -- Tom  18
```

同步规则：

| ASC 语句 | 投给 Lua 的代码 |
| --- | --- |
| `dim @a` | `a = nil` |
| `dim @a,@b,@c` | `a = nil`、`b = nil`、`c = nil` |
| `let @a,=,100` | `a = 100` |
| `let @name,=,Tom` | `name = "Tom"`（非数字按字符串处理） |
| `let @a,=,@b` | `a = b` |
| `let @a,+,1` | `a = a + 1` |
| `let @a,-,2` | `a = a - 2` |
| `let @a,*,2` | `a = a * 2` |
| `let @a,/,2` | `a = a / 2` |
| `let @a,%,3` | `a = a % 3` |
| `let @a,+,@b` | `a = a + b` |

- ASC 原生命令本身照常由 Assa 执行（`print @a` 打印的仍是 ASC 变量）；
- 双方向是**单向**的：ASC → Lua。Lua 里改了 `a`，ASC 的 `@a` 不会变；
- 只同步**简单值**：数字、字符串、单个 `@变量`，以及 `+ - * / %` 后跟数字或 `@变量` 的运算。`let @a,=,@b+1` 这类右侧表达式不同步（trace 打印 `CMD VAR skip`），Lua 侧保持旧值；
- **循环里的累加会逐条同步**：`if @a,<,15,-1` 这种回跳循环每执行一次 `let @a,+,1`，Lua 侧就执行一次 `a = a + 1`，最后 `cout(a)` 与 `print @a` 结果一致；
- 中文变量名（`dim @血量`）不同步，因为 Lua 标识符不支持中文；
- 变量名建议全小写，Lua 区分大小写。

### 2.6 Lua 表

表就是普通全局变量，定义后后面任意行都能用。

**单行写法**

```lua
t = {a = 1, b = "hello"}
arr = {10, 20, 30}
cout(t.a, t.b)          -- 1  hello
cout(arr[1] + arr[3])   -- 40
```

**跨行写法**：必须放在 `do ... end` 里

```lua
do
  t = {
    a = 1,
    b = 2,
    arr = {
      addr = '上海',
      pho = 13888888
    }
  }
  t.c = t.a + t.b
  stu = {name = 'Tom', age = 18}
end
cout(t.a, t.c)          -- 1  3
cout(stu.name)          -- Tom
cout(t.arr.addr)        -- 上海
```

- 字段之间**必须有逗号**，漏了会报 `unexpected symbol`；
- 不能“上一行写 `t = {`、下一行接着写”，每行独立编译，必须单行写完整或放进 `do` 段；
- `t = {...}` 是整体重建，同名字段被覆盖；
- 嵌套表用 `.` 逐层取：`t.arr.addr`；`stu` 是独立全局表，不能用 `t.stu` 取。

### 2.7 兼容旧写法

```lua
print /luac:cout("老写法")
```

仍然可用，和直写走同一个队列、同一个 VM。

---

## 3. 判定规则

ASC 读到一条语句时，按下面顺序决定归属：

| 顺序 | 条件 | 结果 |
| --- | --- | --- |
| 1 | 首词是 ASC 原生命令 | 交给 Assa |
| 2 | 首词是 `do` | 进入代码段收集 |
| 3 | 首词在白名单，或整行含 `=`，或整行含 `(` | 整行投给 Lua |
| 4 | 以上都不满足 | Assa 报“非法命令” |

**ASC 原生命令**（优先交给 Assa）：

| 分类 | 命令 |
| --- | --- |
| 基础/流程 | `cls` `beep` `end` `pause` `msg` `print` `delay` `log` `nearpos` `label` `goto` `call` `return` `dim` `let` `input` `set` `usefunc` |
| 等待/鼠标 | `waitmap` `waitdlg` `waitsay` `waititem` `mousemove` `lclick` `rclick` |
| 行走 | `walkpos` `W` `chmap` |
| 对话/道具 | `say` `button` `buy` `sellitem` `get` `put` `pickup` `doffitem` `useitem` `moveitem` `usemagic` `LL` `packet` `pass` |
| 金钱/邮件 | `save` `load` `mail` `petmail` |
| 宠物 | `chpet` `doffpet` |
| 判断 | `if` `ifmap` `ifpos` `ifstone` `ifitem` `iffight` `ifpet` `ifdlg` `check` |

> 这份名单与 editer 指令树（`Lite_XL\user\plugins\assa_layout.lua` 的 `ASSA_CMD_DATA`）一致，共 52 条。
> 早期版本只认 14 条（`dim`/`if`/`let`/`input`/`cls`/`print`/`set`/`ll`/`doffitem`/`useitem`/`moveitem`/`usemagic`/`usefunc`），
> 于是 `check`、`ifstone` 这类不在名单里的 ASC 语句会被规则 3 的 `=` 误判成 Lua 投走（典型：`check 人物,攻击,=,900,队长`）。

**同名命令的归属**：首词是 ASC 命令的行**一律交给 Assa，即使带括号**。
这是硬规矩——`print /luac:send(81,1)` 就是靠 ASC 的 `print` 把片段送进 `/luac:` 通道的，
若按括号判成 Lua，就会报 `syntax error near '/'`。

要在顶层直接用 Lua 的 `print` / `set` / `say`，把它们放进 `do ... end` 段（段内一律纯 Lua）。

**Lua 白名单首词**：
`path`、`P`、`con`、`cout`、`sleep`、`lua`、`sys`、
`local`、`function`、`nil`、`true`、`false`

**`function` 可以简写成 `def`（2026-11-18 用户定案）**：
ASC 行首写 `def` 等价于 `function`，例如 `def f(x)` 与 `function f(x)` 完全一样，
`def` 后面必须跟空格或行尾，`define`、`default` 这类词不受影响。
只处理行首词，Lua 表字段（`t.def`）、字符串里的 `def` 不会被替换。
Lua 脚本（`.lua` 文件）里不支持 `def`，只在 ASC 语句通道生效。

推导结论：ASC 语法里没有小括号，所以**凡是不属于 ASC 原生命令、又带成对括号的行，一定是 Lua**。

### ASC 的 if 与 Lua 的 if

ASC 运行时会把 `if` 和后面的变量名粘在一起（`if stone` → `ifstone`），所以只按首词认不出 `if`。
额外的判定规则：**`if` 开头且整行没有 `then` 的，一律按 ASC 处理**。

| 写法 | 归属 | 原因 |
| --- | --- | --- |
| `if stone >=,50000,+3` | ASC | 无 `then` |
| `ifstone <=,100,+2` | ASC | 无 `then` |
| `if a == 1 then cout(a) end` | Lua | 有 `then` |
| `ifx, ify = 1, 2` | Lua | 逗号前没有比较符，是普通赋值 |

规律：**Lua 的 `if` 必须带 `then`，ASC 的 `if` 一定没有 `then`**，两者不会冲突。
注意不能简单用「有逗号就是 ASC」来判断——Lua 里逗号很常见（`local a,b=1,2`、`cout(a,b)`、`{1,2,3}`）。

### 大小写

ASC 会把命令词转大写，Lua 区分大小写。投递前自动修正：

- 首标识符按白名单还原规范写法（`COUT` → `cout`、`PATH` → `path`）；
- `.` / `:` 之后连续的大写字段名转小写（`PATH.NPC` → `path.npc`）；
- 引号内、`[[ ]]` 内的内容原样保留。

自己写的变量名不在白名单里，**不会被修正**，所以要自己保持大小写一致。

---

## 4. 代码段配对规则

`do ... end` 内按关键字计数，累计深度回到 0 时整段投递。

| 关键字 | 计数 |
| --- | --- |
| `do`、`then`、`function`、`repeat` | +1 |
| `end`、`until` | -1 |
| `elseif` | -1（抵消它自己的 `then`） |

扫描时跳过字符串和 `--` 注释，所以字符串里的 `do`、`end` 不会干扰计数。

**防吞保护**：段收集期间若遇到「铁定是 ASC」的行（首词是 ASC 命令、无成对括号、
首词后不是 `=` `.` `:` `[`、不含 `then`、首词不是 Lua 关键字），立即放弃本段并交回 ASC，
trace 打 `CMD BLK 放弃(遇 ASC 命令) line=...`。
这样即使 `do` 段漏写 `end`，后面的 `check 人物,攻击,>,900,队长` 也不会被整段吞进 Lua。

---

## 5. 正确 / 错误写法对照

### 5.1 函数调用

| 错误写法 | 现象 | 正确写法 |
| --- | --- | --- |
| `cout hello` | 首词在白名单 → 投给 Lua → `unexpected symbol` | `cout("hello")` |
| `cout 血量:,1234` | 同上，逗号/中文都会报语法错 | `cout("血量:",1234)` |
| `cout（"你好"）` | 全角括号不是 `(`，按 Lua 解析必报错 | `cout("你好")` |
| `cout("a"，"b")` | 全角逗号，语法错误 | `cout("a","b")` |
| `greet 'c++'` | 缺括号，不是合法 Lua 调用 | `greet("c++")` |

### 5.2 注释

| 错误写法 | 现象 | 正确写法 |
| --- | --- | --- |
| `cout(x) ← 应该是 3` | `unexpected symbol near '<\226>'` | `cout(x) -- 应该是 3` |
| `cout(x) // 注释` | `//` 不是 Lua 注释 | `cout(x) -- 注释` |
| `cout(x) # 注释` | `#` 是长度运算符，报错 | `cout(x) -- 注释` |

### 5.3 块结构

| 错误写法 | 现象 | 正确写法 |
| --- | --- | --- |
| `for i=1,3` 单行 | 含 `=` → 投 Lua → 缺 `do ... end`，语法错误 | 放进 `do` 段，写完整 `for i=1,3 do ... end` |
| `if x>1 then` 单行 | 首词是 ASC 原生命令 → 被 Assa 当自己的 IF 处理 | 放进 `do` 段写完整 `if ... then ... end` |
| `while x<10 do` 单行 | 缺 `end`，语法错误 | 放进 `do` 段 |
| `function f(x)` 单行 | 缺 `end`，语法错误 | 放进 `do` 段，写完整 `function f(x) ... end` |
| `do` 段里漏写 `end` | 一直收集，直到 3 秒超时被丢弃 | 补 `end` |
| `do` 段里混写 `dim @a` | 段内是纯 Lua，`@` 非法 | ASC 语句写在段外 |

### 5.4 变量

| 错误写法 | 现象 | 正确写法 |
| --- | --- | --- |
| `@a = 1` | 含 `=` → 投 Lua → `@` 非法 | `let @a = 1`（ASC） |
| `cout(a)` 但只 `let a = 1` | `let a` 不是 ASC 变量语法，没有 `@` 就不会同步 | `let @a = 1` 后 `cout(a)` |
| `cout(@a)` | `@` 不是 Lua 语法 | `cout(a)`（变量已自动同步） |
| `dim @血量` 后 `cout(血量)` | 中文不是合法 Lua 标识符，不同步 | 用英文变量名 |
| `let @a,=,@b+1` 后 `cout(a)` | 表达式不同步，`a` 是旧值 | 拆开：`let @b,...` 后在 Lua 里 `a = b + 1` |
| `A = 1` 后 `cout(a)` | Lua 区分大小写，读不到 | 统一小写 `a` |
| 两行都写 `local x` | `local` 被去掉，实际是同一个全局 `x` | 正常现象，按全局理解 |

### 5.5 名字被 ASC 抢走

首词是 ASC 命令就一定归 Assa，括号也救不回来：

| 想写 | 实际结果 | 替代 |
| --- | --- | --- |
| `print("x")` | 首词 `print` 是 ASC 命令 → 交给 Assa，不执行 Lua | 放进 `do` 段用 `print("x")`，或改 `cout("x")` |
| `set(...)` | 首词 `set` 是 ASC 命令 | 放进 `do` 段 |
| `say('你好')` | 首词 `say` 是 ASC 命令 | 放进 `do` 段，或用 `cout` |

段内同理：`do ... end` 里的一切都按纯 Lua 执行。

---

## 6. 注意事项

1. **严格 Lua 语法**。括号、逗号、`end`、引号成对，一个都不能少。判定通过但语法不对的行，会直接 `/luac 错误`。
2. **不要把 ASC 写法当 Lua 用**。`cout 你好`、`@a = 1`、`cout(@a)` 都不是合法 Lua；ASC 变量在 Lua 里直接写名字 `a`。
3. **ASC 变量是单向同步**（ASC → Lua），且只同步简单值；`let @a,=,@b+1` 不会同步，中文变量名也不同步。
4. **块结构必须用 `do ... end` 包裹**，且 `do` 必须单独出现在行首。
5. **注释只能 `--`**。
6. **大小写要一致**，变量名不会被自动纠正。
7. **`print`、`set`、`say` 等名字在段外属于 ASC**，即使带括号；要在顶层用 Lua 版请放进 `do` 段。
   注意 `print /luac:send(81,1)` 是 `/luac:` 片段通道的标准写法，必须留给 ASC 的 `print`。
8. **代码段必须配平**：`do` 之后 3000ms 没有新行，残段会被丢弃（trace 打 `CMD BLK 超时丢弃`）。
9. **有长脚本运行时新语句会被丢弃**，控制台提示 `[Luna] /luac 丢弃: 脚本运行中`。
10. **单行上限 1024 字节**（约 500 汉字，中文按 GBK 2 字节/字算）。超过这一行取不到原文，整行不会被接管。
11. **单个 `do ... end` 段上限 32768 字节（32KB）**（约 1600 行 × 20 字节的纯英文；中文行按 2 字节/字算）。超出后该行及后续行不再加入缓冲，trace 打 `CMD BLK 超长丢弃: 段已达 32KB 上限, 本段后续行不再加入`，已收集的部分仍会执行。**实际写代码建议单段控制在 30000 字节以内**，太长就拆成多个段。
12. **每行独立 chunk**：跨行的只能是 `do ... end` 段，普通语句不能折行。

---

## 7. 执行模型

- Lua VM 在 core 初始化时创建一次，进程内常驻，只随进程退出关闭；
- 所有语句进入同一队列，由同一 worker 线程串行执行，共享同一全局表；
- ASC 在 Assa 进程、Lua 在游戏进程：优先同进程导出 `luna_core_post_luac`，
  取不到则通过命名管道发送 `__LUNA_LUAC__<代码>`，core 收到后与 `/luac:` 入同一队列；
- ASC 当前行的原文取自 Assa 中 ID=95 的 `ThunderRT6ListBox` 控件（执行到哪行就选中哪行），
  因此空格、逗号、括号、大小写全部保持原样。

---

## 8. 排错

看 `E:\game\sa\tools\luna_net_all\luna_asc_trace.log`：

| 日志 | 含义 | 处理 |
| --- | --- | --- |
| `CMD ENTRY ok=1 src=... lua=...` | 单行已接管并投递 | 正常 |
| `CMD ENTRY ok=0 ...` | 识别为 Lua 但投递失败 | core 未启动 / 管道不通，先开游戏 |
| `CMD BLK bal=+1 depth=1 line=...` | 代码段收集，行内容与深度 | 深度应最终回到 0 |
| `CMD BLK flush ok=1 lua=...` | 整段投递 | 正常 |
| `CMD BLK 超时丢弃` | 3 秒没有新行，未配平的残段被复位丢弃 | 检查 `do` 段是否漏了 `end` |
| `CMD BLK 超长丢弃` | 段累计已达 32KB 上限，后续行没进缓冲 | 拆成多个 `do ... end` 段 |
| `CMD VAR ok=1 lua="a = 100"` | `dim`/`let` 已同步进 Lua 全局 | 正常 |
| `CMD VAR skip name=... val=...` | 值含运算符等，跳过了同步 | 需要就在 Lua 里自己算 |
| `CMD LIST idx=N line=...` | 取到的当前行原文 | 检查 `line` 是否就是写的那行 |
| `CMD LIST none idx=-1 hwnd=...` | 没取到当前行 | Assa 未把当前行设为选中 |
| `CMD LUA skip src=...` | 两条链路都不认 | 检查是否写了 ASC 风格、缺括号、缺 `=` |
| `STACK off=...` | 诊断：栈上残留语句 | 仅排查用 |

控制台侧：

- `[Luna] /luac 完成: ...` → Lua 执行成功；
- `[Luna] /luac 错误: [string "..."]:1: ...` → 语法/运行时错误，按提示改写法；
- `[Luna] /luac 丢弃: 脚本运行中` → 有长脚本在跑，稍后重试。

---

## 9. 相关代码

| 功能 | 位置 |
| --- | --- |
| ASC 语句入口 hook（`0x4796EC`） | `luna_loader.c` → `patch_asc_cmd` / `luna_asc_cmd` |
| 未识别语句拦截（`0x488366`） | `luna_loader.c` → `patch_asc_lua_stmt` / `luna_asc_lua_stmt` |
| 判定、`local` 处理 | `asc_line_to_lua` / `asc_strip_local` / `asc_lua_known` / `asc_is_asc_cmd` |
| ASC 变量同步到 Lua 全局 | `asc_sync_vars` / `asc_sync_var` / `asc_lua_ident` |
| 大小写修正 | `asc_lua_fixcase` |
| 代码段收集与配平 | `asc_blk_feed` / `asc_kw_balance` |
| 取 ASC 当前行原文 | `asc_list_line`（控件 ID=95，`ThunderRT6ListBox`） |
| 投递到 core | `core_post_luac` / `core_pipe_send` |
| core 侧接收与执行 | `luna_core.c` → `__LUNA_LUAC__` 处理、`lua_exec_snippet`、`lua_start_worker` |


## 10. 案例代码

```
do
  cls()
  log.warn('*****while循环测试*****')
  local i = 0
  while i < 4 do
    print('i = ' .. i)
    i = i + 1
  end
  cout('****************************')
  sleep(1000)
  log.info('*****数字for遍历*****')
  for i = 0, 3 do
    local t = item[i]
    if t and t.valid then cout(i, t.name) end
  end
  cout('****************************')
  sleep(1000)
  log.debug('*****泛型for遍历*****')
  for i, it in pairs(item) do
    if i > 8 and i < 13 then
      cout(i, it.name, it.stack)
    end
  end
end
```