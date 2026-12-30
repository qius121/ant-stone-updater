# Lua + ASC 混编手册

ASSA 的 `.asc` 脚本里可以直接写 Lua：一行、几行、一整段都行，执行结果还能回流给 ASC 的 `@变量`。
本文按**当前实现**讲清怎么写、怎么划边界、变量怎么两边走、哪些写法会失败。

> 三条底线：
> 1. **脚本文件必须保存为 GBK（ANSI）**，不要 UTF-8、不要 BOM。
> 2. **Lua 块（`do` / `for` / `while` / `if` / `function` / `repeat`）里只能写纯 Lua**，不能夹 ASC 命令（原因和后果见第 7 节）。
> 3. 单行原文 ≤ 1024 字节，单段 ≤ 32KB。

> **【重要】变量传参的两种写法，别记混：**
>
> - **`walkto` 是唯一支持 ASC 变量与 Lua 变量混写的命令。** 参数带 `@` 读 ASC 变量表；
>   裸名以 Lua 为准，Lua 里没有这个名字（或还是空值）时才回落 ASC 变量表。
>   - `walkto @x,y` → x 取 ASC 变量表，y 取 Lua
>   - `walkto x,@y` → x 取 Lua，y 取 ASC 变量表
>   - `walkto x,y` → 两个都取 Lua（Lua 没有才回落 ASC）
> - **`walkpos` 已交回 ASSA 原生（2026-11-25）**：短程移动用它，响应快、不走 luna 的规划；
>   只做原生朝目标直走，不支持变量、表达式、跨图。需要绕障碍/跨图的长途寻路请改用 `walkto`。
> - **除此之外，所有 ASC 语法只支持 `@` 形式的 ASC 变量，不支持混写 Lua 变量。**
>   `if` / `let` / `print` / `say` / `chmap` / `delay` / `goto` 等命令的参数一律写 `@名字`；
>   想让 Lua 的值参与这些命令，必须先让它回流成 ASC 变量（见第 1 节「变量两条路」）。
>   例：`if x,>,10,...` 里的 `x` 不会去读 Lua 的 `x`，正确写法是 `if @x,>,10,...`。

---

## 1. 执行模型（先看这个，后面的规则都由它决定）

```
.asc 文件（GBK）
   │  ASSA 逐行执行
   ▼
luna（装在 ASSA 进程里）每执行一条命令前，取当前行原文
   │  ① dim 行 → luna 接管（建变量、删变量）
   │  ② 正在收 Lua 段 → 这一行进段（遇到"铁定 ASC"的行会放弃整段）
   │  ③ 首行没闭合（括号 / 表 / 长字符串 / 行尾运算符）→ 开一个新段
   │  ④ ASC 原生命令 → 原样交给 ASSA 执行
   │  ⑤ 其余符合 Lua 判定的行 → 投给 Lua
   ▼
core（游戏进程里的 Lua VM）
   - 源码先由 GBK 转成 UTF-8 再执行（所以脚本里中文是 GBK，Lua 里是 UTF-8）
   - 一行 = 一个 chunk；一整段 = 一个 chunk
   - 整段是**同步执行**的：段跑完 ASSA 才继续下一行（段里写 sleep 会卡住这段脚本）
   - chunk 执行完，把 Lua 里的简单全局变量发布回 ASC
```

变量两条路：

| 方向 | 时机 | 说明 |
|---|---|---|
| ASC → Lua | 执行 `dim` / `let` 那一行时 | `dim @a,@b`、`let @name,=,Tom`、`let @a,+,1` 这类简单写法立刻变成同名 Lua 全局 |
| Lua → ASC | 每条 Lua 行 / 每个 Lua 段执行完之后 | 只发布简单值（字符串 / 数字 / 布尔），下一条 ASC 命令执行前写进 ASC 变量表，所以段后紧跟 `print @x` 能拿到 |

---

## 2. 文件编码：必须 GBK

- 保存为 **ANSI / GBK**，无 BOM（记事本「另存为 → 编码：ANSI」）。
- 原因：ASSA 按 ANSI 读脚本，luna 拿到的行原文是 GBK；luna 统一把它转成 UTF-8 再交给 Lua。存成 UTF-8 的话，ASSA 读进去就已经是乱码，Lua 里的中文也是乱码，`@变量` 的名字也会对不上。
- 结论：UTF-8 保存的中文注释、中文变量、中文字符串一律不要用。

---

## 3. 单行 Lua

### 3.1 判定顺序

一行进来，先问"这是不是 ASC 自己的命令"，不是才考虑 Lua：

1. 行首单词是 ASC 原生命令或 luna 的 `walkto`（`print` `say` `walkto` `walkpos` `let` `dim` `label` `goto` `check` `if` …）→ **ASC**。
   例外：`cls()` 带括号算 Lua，`cls` 不带括号算 ASC 清屏。
2. 行首单词在 Lua 名单里（`path` `P` `con` `cout` `sleep` `cls` `lua` `sys` `local` `function` `nil` `true` `false` `if` `for` `while` `repeat` `do`）→ **Lua**。
3. 行内有 `=` → **Lua**。
4. 行内有 `(` → **Lua**。
5. 都没有 → 交回 ASSA（会按 ASC 非法命令报错）。

另外：ASC 的 `if`（`if` 开头、有逗号、逗号前有比较符、且没有 `then`）**永远归 ASC**；
`if ... then` 才是 Lua 的 if。

ASC 命令表与 editer 指令树一致（另加 luna 的 `walkto`），`check`、`ifmap`、`ifpos`、`ifstone`、
`waitdlg`、`walkto`（luna 长途寻路）、`chmap`、`buy`、`sellitem`、`packet`、`select` 等都在内。首词是 ASC 命令的行一律归 ASC，
**即使带括号**（如 `print abc(1)` 仍由 ASC 原样打印）。`select` 已补进命令表，写在 `do ... end`
里也不会被整段投给 Lua。

### 3.2 例子

```asc
''ASC 注释：两个单引号开头
cls
cout('这一行是 Lua，因为首词 cout 在 Lua 名单里')
x = 1 + 2
name = 'Tom'
if x == 3 then cout('单行 if 也合法') end
```

- `cls` → ASC 清屏；`cls()` → Lua 的 cls 函数。
- `print x` → ASC 的 print（想用 Lua 的打印用 `cout`）。
- `foo()` 有括号也会交给 Lua，但 `foo` 必须真的存在，否则报"调用 nil"。

### 3.3 单行的两条硬规矩

- **一行 ≤ 1024 字节原文**（中文按 GBK 2 字节/字，约 500 汉字）。超了取不到原文，整行不会被接管。
- **一行就是一个 chunk**：`local` 只活这一行，下一行就没了。要在多行之间传值，用普通（全局）赋值：`x = 1`。
- **单个 `;` 会被还原成逗号**（ASC 直写通道沿用的输入约定）。所以要写两条语句请分两行；确实要 Lua 的字面分号，写 `;;`（字符串里的 `;` 也一样会被换，写 `;;`）。

```asc
a = 1; b = 2      ''错：单个 ; 被还原成逗号，变成 a = 1, b = 2
a = 1             ''对：分成两行
b = 2
```

---

## 4. 多行 Lua（续行，不开块）

首行"没写完"就自动进入续行收集，直到配平为止。触发条件：

- 圆括号 `(`、花括号 `{`、方括号 `[` 没闭合
- 长字符串 `[[ ... ]]` 没闭合
- 行尾是运算符或分隔符：`= , + - * / % ^ & | < > . ~ :`

```asc
t = {
  a = 1,
  b = 2
}
cout(
  '括号跨行也可以',
  t.a + t.b
)
s = [[
长字符串里
换行原样保留
]]
```

结束判定：括号 / 表 / 长字符串全部配平，且最后一行不是以运算符结尾 → 立刻整段投给 Lua。

---

## 5. 代码块（do / for / while / if / function / repeat）

### 5.1 什么时候开一个块

首行带 `do` 或用到了需要 `end` 的结构（`for` `while` `if...then` `function` `repeat...until`），且这一行本身能判定为 Lua（第 3 节规则）→ 开段收集。
段内每一行都追加到同一个缓冲，**不再交给 ASSA**；直到 `do/then/function/repeat` 与 `end/until` 配平、括号也配平，才整段交给 Lua。

- 段上限 **32KB**（超了本段后续行不再加入，并记一笔 `CMD BLK 超长丢弃`）。
- **3 秒没有任何新行** → 段作废（`CMD BLK 超时丢弃`），后面的行恢复正常分流。
- 段一直没闭合、脚本执行到结尾 → **强制交给 Lua 报语法错误**（不再静默消失）。

### 5.2 配平规则

- `do` / `then` / `function` / `repeat`：+1
- `end` / `until`：-1；`elseif`：-1 再 +1（净 0）
- 字符串、注释里的关键字不算数（`'end'` 不会提前收尾）
- `[[ ... ]]` 长字符串整块跳过

### 5.3 for（数值循环）

```asc
cls
do
  local sum = 0
  for i = 1, 5 do
    sum = sum + i
  end
  total = sum
end
cout('sum = ', total)
print @total
```

### 5.4 for（泛型循环 / pairs、ipairs）

```asc
do
  local t = { name = 'Tom', age = 18 }
  local keys = ''
  for k, v in pairs(t) do
    keys = keys .. k .. ' '
  end
  tkeys = keys

  local arr = { 10, 20, 30 }
  local s = 0
  for idx, val in ipairs(arr) do
    s = s + val
  end
  asum = s
end
cout(tkeys)
cout('数组累加 = ', asum)
```

### 5.5 while

```asc
do
  local i = 0
  while i < 5 do
    i = i + 1
  end
  count = i
end
print @count
```

### 5.6 repeat ... until

```asc
do
  local i = 0
  repeat
    i = i + 1
  until i >= 3
  r = i
end
print @r
```

### 5.7 if / elseif / else

```asc
do
  local hp = 80
  if hp >= 90 then
    grade = '优'
  elseif hp >= 60 then
    grade = '良'
  else
    grade = '差'
  end
end
print @grade
```

### 5.8 函数定义与调用

```asc
do
  function add(a, b)
    return a + b
  end
  function twice(n)
    return add(n, n)
  end
  ret = twice(7)
end
cout('twice(7) = ', ret)
cout('段外调用 add = ', add(1, 2))
```

> 段内定义的 `function` 是全局的（不要写 `local function`，除非只在本段用）。

**简写 `def`**：ASC 脚本行首写 `def f(x)` 与 `function f(x)` 完全相同，适合在 `do ... end`
段里定义函数。只认行首词——`define`、`default`、表字段 `t.def`、字符串里的 `def` 都不会被替换。
只对 ASC 生效；`.lua` 脚本里 `def` 不是关键字，仍要写 `function`。

### 5.9 表（table）的定义与遍历

```asc
do
  t = { a = 1, b = { 2, 3 } }     -- 定义（可跨行，见第 4 节）
  t.c = t.a + t.b[2]              -- 取字段 / 下标
  t.d = { x = 1, y = 2 }          -- 嵌套表
  sum = 0
  for k, v in pairs(t) do
    if type(v) == 'number' then
      sum = sum + v
    end
  end
end
cout(t.c, t.d.x, sum)
```

### 5.10 块里怎么读 ASC 变量

`dim`/`let` 过的变量，在 Lua 里**直接用名字**（不加 `@`）：

```asc
dim @a,@name
let @a,=,100
let @name,=,Tom
cout('@a = ', a)
cout('名字 = ', name)
```

块里一样：

```asc
dim @price,@qty
let @price,=,15
let @qty,=,4
do
  local total = price * qty
  amount = total
end
print @amount
```

### 5.11 块结束后 ASC 拿到什么

块（或单行）执行完，Lua 里的**简单全局**会发布给 ASC：

| Lua 侧的值 | ASC 侧拿到 |
|---|---|
| 数字 `5` / `3.5` | 整数文本 `5`；小数按 `%.10g`，如 `3.5` |
| 字符串 `'Tom'` | 原样字符串（内部会转成 GBK 写进变量表） |
| 布尔 `true` / `false` | `1` / `0` |
| `nil` | 删掉我们之前发布的那一项（ASC 里等于变量没了） |
| 表 / 函数 | 不发布 |

于是块内算完，块外用 `print @名字` / `if @名字,...` 直接判断：

```asc
do
  hp = 42
end
if @hp,<,50,low
print 血量正常
goto done
label low
print 血量偏低
label done
```

---

## 6. ASC 与 Lua 穿插

- ASC 命令和 Lua 行可以**逐行交替**，每行各自独立判定（第 3 节）。
- Lua 的值要立刻被 ASC 用，就在**这一行/这一段结束后**写 ASC 命令行；中间不要指望"块里写一半 ASC 就能看见"。

### 6.1 ASC 判断 + Lua 计算 + ASC 打印

```asc
cls
dim @n,@msg
let @n,=,0
label loop_start
let @n,+,1
if @n,<,5,loop_start
do
  local s = 0
  for i = 1, n do
    s = s + i
  end
  msg = '1..' .. n .. ' 累加 = ' .. s
end
print @msg
```

### 6.2 ASC 赋值 → Lua 计算 → ASC 再读

```asc
cls
dim @i,@x
let @i,=,0
let @x,=,0
do
  for k = 1, 3 do
    x = x + k
  end
end
print @x
let @i,=,@x
print @i
```

### 6.3 Lua 与 ASC 交替（测试脚本同款）

```asc
cls()
clear()
dim @i
let @i,+,1
cout('i = ' .. i)
delay 300
if @i,<,3,-3
print asc循环执行完成
x = 0
while x < 3 do
  cout('x = ' .. x)
  x = x + 1
  sleep(500)
end
print while执行完成
```

### 6.4 `run` 子脚本的路径写法

- 同目录的子脚本只写文件名：`run asc_直写函数测试.asc`。
- 带路径的写法一律**相对脚本根目录**（`脚本\`）：`run 子目录\子脚本.asc`。
- 不要再把当前目录名拼进路径（例如脚本本身就在 `asc_lua混编测试` 目录里，又写成
  `run asc_lua混编测试/xxx.asc`，会拼成两层，子脚本加载不到）。
- 子脚本的每一行与主脚本走同一条 ASC 命令分发，`function` / `return` / `end` 组成的 Lua 块
  照常收集执行，不会被当成原生命令。

---

## 7. ★ Lua 块里不能写 ASC 语法

### 7.1 为什么

- 切行的是 luna 的 loader：一旦开了段，后续行**全部当这一段的 Lua 源码往缓冲里追加**，不再送 ASSA 执行，也不逐行同步变量。
- 执行的是 core 里的 Lua：整段配平后才一次性编译执行，中间没有"ASC 那条命令"的位置。
- 所以段内写 `let` / `print` / `say` 之类，要么被当成 Lua 解析（语法错），要么触发"放弃整段"（被丢弃）。

### 7.2 写错了是什么后果（按实现）

| 段内写了什么 | 实际结果 |
|---|---|
| `let @a,=,1`、`print @a`、`say 你好`、`walkto 100,200`、`label x`、`goto x` 这类"铁定 ASC"的行 | **整段已收集的 Lua 全部丢弃**（不执行、不报错，trace 里是 `CMD BLK 放弃(遇 ASC 命令)`），然后这一行按 ASC 正常执行，后面的行继续按 ASC/Lua 分流 → 表现为"块里的代码静默消失" |
| `if @a,<,5,-1`（ASC 的 if） | 首词 `if` 是 Lua 关键字，不会触发放弃 → 被拼进 Lua → **编译报语法错误**，整段都不执行 |
| `x = @a` | `@` 不是 Lua 语法 → **编译报语法错误**，整段都不执行 |
| `dim @a` | 特例：dim 在进段之前就被 luna 抢先接管，会真的建变量，段继续收集（**不要依赖这个行为**） |
| `cout(...)`、`print(...)`、`t.x = 1` | 这些本来就是 Lua，没问题 |

### 7.3 正确做法：块内纯 Lua，ASC 放块外

**错误示范**（块里写 ASC）：

```asc
do
  let @n,=,1
  cout('算完了')
end
```

实际结果：遇到 `let` 就"放弃整段"，`cout('算完了')` 被丢弃；只执行了 `let @n,=,1`。

**正确示范**（ASC 在块外，值用 Lua 全局传）：

```asc
let @n,=,1
do
  cout('算完了 n=' .. n)
end
```

再看一个典型错误：

```asc
do
  a = a + 1
  print @a        ''错：print 是 ASC 命令，触发放弃整段
end
print @a          ''对：放在 end 之后
```

---

## 8. 变量规则

### 8.1 全局同步，局部不同步

- **全局**（直接写名字）= 双向同步：`dim`/`let` 写进 Lua；Lua 里赋值再回到 ASC。（见第 1 节表格）
- **`local`** = 只活当前 chunk：单行里 `local x = 1` 下一行就没了；块里 `local` 只在块内有效，块外 ASC 也看不到。
- 想跨行、跨块、给 ASC 用，就用全局名字（不要 `local`）。

### 8.2 `dim @x`：luna 接管，重复不报错

`dim` 行由 luna 接管（原生的 DIM 不再执行）：

| 情况 | 结果 |
|---|---|
| 两边都没有 | ASC 表补一个**空值**项；Lua 侧建 `x = ""`（空字符串，不是 nil） |
| 已经存在（不管哪一边） | **跳过，保持原值**，不覆盖 |
| 一行写多个 `dim @a,@b,@c` | 逐个处理 |
| 重复 `dim @a` | 正常，不报"变量已定义" |
| `dim @a(10)` 数组声明 | 交给原生 ASSA（luna 不接管） |
| 行里有不带 `@` 的参数 | 该参数忽略；整行只要有一个 `@名字` 就由 luna 处理 |

#### 8.2.1 变量表被重建 / 清空后自动回填

ASSA 每轮启动会重建变量表。luna 检测到表被重建 / 清空后，会按当前 Lua 侧的现值把同名变量
重新写回去（日志里可见 `[ascdrain] restore`），所以：

- 同一个脚本连跑几轮、脚本里重复 `dim @x`，第二轮起都不会因为表是新的就读不到值；
- `dim @x` 之后 Lua 里 `x` 是空串 `""`；只有 `dim -@x` 之后才是 `nil`。

### 8.3 `dim -@x` 与 `nil`：两边一起删

```asc
dim -@x        ''ASC 变量表里删掉 x，同时 Lua 里 x = nil
```

Lua 里写 `x = nil`（或让某个全局消失）→ 下一条 ASC 命令前，会把我们发布过的那一项从 ASC 变量表删掉。
删掉之后再要用，必须重新 `dim @x`（见 8.5）。

### 8.4 三种 `@` 写法怎么处理

| 写法 | 处理 |
|---|---|
| `@x` | **luna 不做文本替换**，原样交给 ASSA；ASSA 用变量表里的值（表里由 `dim`/`let` 或 Lua 发布写入）。未定义的变量 `print @x` 打出来是**空**，不报错 |
| `@[x]` | 同样原样放行（内置变量）。 |
| `@[名称.下标]` | 只有"下标部分不是纯数字"时才做**动态下标替换**：用 luna 记录到的变量值替换成数字。例如 `let @i,=,2` 后写 `@[宠物名称.i]` → 发给 ASSA 的变成 `@[宠物名称.2]` |

动态下标的细节：

- 只认**最后一个** `.`；`@[宠物名称.数字]`、`@[宠物名称]` 原样不动。
- 记录值来自 ASC 侧的 `dim` / `let`：`let @i,=,3`（纯数字）、`let @i,+,1`（纯数字）、`let @i,=,@j` 会更新；`dim @i` 会把记录清空。
- 变量没有记录到值 → **原样保留**（交给 ASSA，它会报错或按空处理）。
- 记录表最多 96 个名字。

### 8.5 ASC 侧 `let` 的规矩

- `let @x,...` 要求 `@x` **已经在 ASC 变量表里**（先 `dim @x`，或由 Lua 发布过）。没有就会报"变量未定义"。
- 支持的简单写法会同步给 Lua：

| 写法 | Lua 侧 |
|---|---|
| `let @a,=,100` / `let @a,=,Tom` | `a = 100` / `a = "Tom"` |
| `let @a,=,@b` | `a = b` |
| `let @a,+,1` `-` `*` `/` `%`（右侧纯整数） | `a = (tonumber(a) or 0) ± 1` 之类 |
| `let @a,+,@b` 等（右侧是 `@变量`） | 用变量的当前值运算 |
| `let @a,&,后缀` | 字符串拼接 `a = tostring(a or '') .. '后缀'` |
| 含其它表达式（`@b+1`、函数调用、带空格） | **不同步**给 Lua（ASSA 那边照旧） |

### 8.6 Lua → ASC 发布的过滤规则

不是所有 Lua 全局都会被发布，以下情况跳过：

- 名字不以 ASCII 字母开头、含非 ASCII 标识符字符，或以 `_` 开头
- 名字在脚本启动时就已经存在（luna 提供的 API、Lua 标准库等"系统全局"）
- 值不是字符串 / 数字 / 布尔（表、函数不发布）
- 字符串里含 `@`、含换行，或长度 ≥ 256 字节
- 数字绝对值 ≥ 3.4e38
- 名字长度 ≥ 40 字节
- 中文变量名不发布（Lua 标识符只支持 ASCII）

发布通道固定 **1024 个名字槽**；满了会淘汰"最久没有更新"的那个名字（它之前写进 ASC 的那一项会一起删掉）。变量特别多时注意这一点。

---

## 9. 已知限制清单

1. 单行原文 ≤ **1024 字节**；单个段 ≤ **32KB**。
2. 一块必须配平；3 秒没有新行会作废；到脚本结束还没闭合 → 强制报语法错误。
3. 块内不能写 ASC 语法（第 7 节）。
4. 单个 `;` 会变成 `,`；要字面分号写 `;;`。
5. 一行一个 chunk：`local` 不跨行。
6. Lua 全局要发布到 ASC，必须满足 8.6 的过滤条件；值里不能带 `@` 和换行。
7. `let @x,...` 仍然要先 `dim @x`。
8. Lua 正在跑一个长脚本时，ASC 直写的 Lua 行会被丢弃（控制台提示 `[Luna] Lua 片段丢弃: 脚本运行中`）。
9. 脚本文件必须是 GBK；UTF-8 保存会乱码。
10. ASC 注释行用 `''` 开头（行首两个单引号）。因为判定规则里"含 `=` 或 `(` 就算 Lua"，**注释内容里不要出现 `=` 和 `(`**，否则这一行会被投给 Lua 报错。段内的 `--` 注释没问题；段外单独一行 `-- 注释` 不会被当 Lua。

---

## 10. 排错

打开 DbgView（或 `luna_net_all\Lite_XL\user\luna_out.txt` 之类）能看到 luna 的判定结果：

| 日志片段 | 含义 |
|---|---|
| `CMD ENTRY ok=1 src="..." lua="..."` | 单行已被 Lua 接管 |
| `CMD BLK flush ok=1 len=...` | 一个 Lua 段已交给 Lua 执行 |
| `CMD BLK 放弃(遇 ASC 命令) line="..."` | 段内写了 ASC 命令，**整段被丢弃**（最常踩的坑） |
| `CMD BLK 未闭合段遇新语句，强制报错` | 段没闭合就遇到新语句，这一段被强制交给 Lua 报错，当前行不执行 |
| `CMD BLK 超时丢弃: 3 秒无新行` | 段收集器复位，已收内容作废 |
| `CMD BLK 超长丢弃: 段已达 32KB 上限` | 段太大，后面的行没进段 |
| `CMD BLK 脚本结束时仍未闭合，强制交给 Lua 报错` | 少写了 `end` / `}` / `]]` |
| `CMD VAR ok=1 lua="a = 100"` | `dim` / `let` 已同步进 Lua 全局 |
| `[ascdim] decl=1 del=0 ...` | `dim` 行被 luna 接管 |

常见症状对照：

| 症状 | 原因 |
|---|---|
| 块里的代码"没跑" | 块内写了 `let` / `print` / `say` 之类 → 整段被丢弃，看 trace 的 `CMD BLK 放弃` |
| 控制台一片语法错误 | 块内写了 ASC 的 `if @a,...`、`x = @a`，或少写 `end` |
| `print @x` 是空的 | x 不是简单值、名字被过滤（`_` 开头 / 中文 / 太长），或值里带 `@`、换行 |
| `let @x` 报"变量未定义" | 没有先 `dim @x` |
| 段落跨了好几行都不执行 | 上一段少写 `end`，被"未闭合"卡住，3 秒后作废 |
