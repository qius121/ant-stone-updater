# ASC 与 Lua 变量桥（asc1 ~ asc32）

2026-11-17 新增。ASC 脚本和 Lua 脚本通过 32 个共享槽位互传数据，不需要 `dim`，不需要等待回执。

## 1. 基本用法

| 方向 | 写法 |
|---|---|
| ASC 写 | `let @[asc1],=,10`（`let @asc1,=,10` 也支持） |
| ASC 读 | `if @[asc1],>,10,标签` |
| Lua 写 | `asc.letv(asc1, 10)` |
| Lua 读 | `asc.getv(asc1)` |

Lua 侧预置常量 `asc1 = 1` … `asc32 = 32`，也可以直接写数字或字符串：

```lua
asc.letv(asc1, 10)
asc.letv(1, 10)
asc.letv("asc1", 10)
local v = asc.getv(asc1)
```

## 2. 值类型

| 写入 | 槽位类型 | Lua 读到的值 |
|---|---|---|
| `let @[asc1],=,10` | 数字 | `10` |
| `let @[asc1],=,你好` | 字符串 | `"你好"` |
| `let @[asc1],=` | 空 | `nil` |
| `asc.letv(asc1, 10)` | 数字 | `10` |
| `asc.letv(asc1, "你好")` | 字符串 | `"你好"` |
| `asc.letv(asc1, nil)` | 空 | `nil` |

- 不支持布尔：ASC 本身没有布尔类型。
- `let @[asc1],+,1` / `-` / `*` / `/` / `%` 会在槽位当前数字上运算；槽位为空时按 0 计算。
- `let @[asc1],&,文本` 为字符串拼接：把文本追加到槽位当前值后面（数字会先转成文本）。
- 一次性写入的字符串最长 511 字节（UTF-8），约 170 个汉字 / 511 个 ASCII 字符，超出截断。

## 3. 编码

- ASC 侧字符串是 GBK，Lua 侧是 UTF-8，桥内部统一存 UTF-8，由 loader 自动互转。
- 纯英文/数字两边完全一致，不涉及转换。

## 4. 保留名

`asc1` ~ `asc32` 在两边都是保留名：

- ASC：`let @asc1` / `let @[asc1]` / `dim @asc1` 会被 luna 接管，不再进入 ASC 自己的变量表，所以**不需要 `dim`**。
- Lua：`asc1` ~ `asc32` 已被预置为 1~32 的常量，不能再当自己的全局变量名。
- 其它名字（如 `@a`、`@hp`）仍按原逻辑：`dim/let` 的值会同步成同名 Lua 全局，跟以前一样。

## 5. 限制

1. `print @[asc1]` 依赖 assa 是否在 `print` 参数里展开系统变量；若不展开，请用 `if` 判断或 `let @x,=,@[asc1]` 转存。
2. ASC 侧只能写**字面量**或「字面量 + 运算符」。`let @[asc1],=,@b` 这种引用另一个 ASC 变量的写法不会生效（值在 VB6 变量表里，loader 拿不到），会写一条 `ASCVAR` 以外的 trace 后跳过。
3. 数字槽内部按 double 存；ASC 读取时，整数按 32 位整数返回，小数或超出 int 范围的值按字符串返回（如 `"3.14"`），Lua 侧始终保留 double。
4. 槽位按游戏进程隔离，多开互不影响。

## 6. 自测脚本

- ASC：`script\ticket_lua\ascvar_test.asc`
- Lua：`script\test\my_test\ascvar_test.lua`
