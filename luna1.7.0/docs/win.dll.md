# Win.dll API 接口一览表

### win.dll模块功能介绍:
- 1.内置了utils模块具体功能请看utils_api.md
- 2.内置了str模块具体功能请看str_api.md
- 3.本文档只介绍win.dll模块的api和使用方法

## 导入及使用说明 
- 库导入方法1(根目录下): 'local win = require("win")'
- 库导入方法2(根目录下): local win = package.loadlib("win.dll", "luaopen_win")()
- 库导入方法3(script目录下): local win = package.loadlib("./script/win.dll", "luaopen_win")()
- win窗口操作方法功能调用示例: 'win.msgbox("Hello, World!", "Win.dll 弹窗", 0)'
- utils方法调用示例: cout('hello world'), 其它方法要加ut:前缀（mod 工具库，见 script\mod\utils_API.md）
- str方法调用: local str = win.str
- local s = str:init('12345,上山打老虎') -- 初始化字符串对象
- cout(s.self) -- 输出字符串对象
- cout(s.split(',')) -- 输出字符串对象的split方法
- cout(s[7]) -- 输出字符串对象的第7个字符
- cout('a' * 5) -- 输出字符乘法结果 输出aaaaaaaa


## win.dll 全 API 速查表（共 84 个）

| 函数名 | 参数 | 返回值 | 简单说明 |
|--------|------|--------|----------|
| `win.msgbox(text, caption[, type])` | text(消息), caption(标题), type(按钮类型,0默认) | number: 点击按钮ID(1=OK,2=Cancel...) | 模态消息弹窗(MessageBoxW) |
| `win.find_window(title)` | title(窗口标题,UTF-8) | number: HWND,未找到返回0 | 按标题查找顶层窗口(FindWindowW) |
| `win.get_top_hwnd()` | 无 | number: HWND | 获取当前Z序顶部窗口(GetTopWindow) |
| `win.get_next_hwnd(hwnd)` | hwnd(起始窗口句柄) | number: 下一个兄弟HWND,无则返回0 | Z序下一个窗口(GW_HWNDNEXT) |
| `win.is_window_visible(hwnd)` | hwnd(窗口句柄) | boolean: 是否可见 | 判断窗口是否具有WS_VISIBLE样式 |
| `win.get_class_name(hwnd)` | hwnd(窗口句柄) | string: 窗口类名 | 获取窗口注册类名(GetClassNameW) |
| `win.get_window_pid(hwnd)` | hwnd(窗口句柄) | number: PID | 获取窗口所属进程ID(GetWindowThreadProcessId) |
| `win.get_foregroundhwnd()` | 无 | number: 当前前台HWND | 获取前台窗口(GetForegroundWindow) |
| `win.enum_all_windows()` | 无 | table: {hwnd,title,classname,pid,visible} | 枚举所有顶层窗口,最多2048条(EnumWindows) |
| `win.get_window_title(hwnd)` | hwnd(窗口句柄) | string: 窗口标题 | 读取窗口标题(GetWindowTextW) |
| `win.set_window_title(hwnd, newTitle)` | hwnd, newTitle(新标题) | boolean: 是否成功 | 修改窗口标题(SetWindowTextW) |
| `win.show_window(hwnd, cmd)` | hwnd, cmd(显示命令,0-9) | boolean: 之前是否可见 | 显示/隐藏窗口(ShowWindow) |
| `win.set_foreground(hwnd)` | hwnd(窗口句柄) | boolean: 是否成功 | 设为前台窗口(SetForegroundWindow) |
| `win.set_top_most(hwnd, enable)` | hwnd, enable(true置顶/false取消) | 无 | 始终置顶(HWND_TOPMOST) |
| `win.min_window(hwnd)` | hwnd(窗口句柄) | 无 | 最小化(SW_MINIMIZE) |
| `win.max_window(hwnd)` | hwnd(窗口句柄) | 无 | 最大化(SW_MAXIMIZE) |
| `win.restore_window(hwnd)` | hwnd(窗口句柄) | 无 | 还原窗口(SW_RESTORE) |
| `win.close_window(hwnd)` | hwnd(窗口句柄) | 无 | 同步WM_CLOSE关闭(SendMessageW) |
| `win.post_close(hwnd)` | hwnd(窗口句柄) | 无 | 异步WM_CLOSE关闭(PostMessageW) |
| `win.get_window_rect(hwnd)` | hwnd(窗口句柄) | 成功: left,top,right,bottom 四个number<br>失败: 四个nil | 窗口外框屏幕坐标(GetWindowRect) |
| `win.set_window_pos(hwnd, x, y, w, h)` | hwnd, x,y(左上角), w,h(宽高) | 无 | 移动缩放窗口 |
| `win.get_cursor_pos()` | 无 | number: x, y | 鼠标屏幕坐标(GetCursorPos) |
| `win.set_cursor_pos(x, y)` | x, y(目标坐标) | boolean: 是否成功 | 设置鼠标位置(SetCursorPos) |
| `win.get_clipboard()` | 无 | string: 剪贴板文本; 失败返回nil | 读取CF_UNICODETEXT |
| `win.set_clipboard(text)` | text(要写入的UTF-8文本) | boolean: 是否成功 | 写入剪贴板(清空旧内容) |
| `win.keybd(vk[, flags])` | vk(虚拟键码), flags(可选,默认0) | boolean: 始终true | 模拟按键(按下+10ms+弹起,keybd_event) |
| `win.send_message(hwnd, msg[, wP[, lP]])` | hwnd, msg(消息ID), wP/lP(默认0) | number: LRESULT | 同步发消息(SendMessageW) |
| `win.post_message(hwnd, msg[, wP[, lP]])` | 同上 | boolean: 是否投递成功 | 异步投消息(PostMessageW) |
| `win.mouse_click(btn)` | btn(1左键/2右键/3中键) | boolean: 是否成功 | 完整鼠标点击(mouse_event) |
| `win.mouse_down(btn)` | btn(1/2/3) | boolean: 始终true | 鼠标按下(用于拖拽) |
| `win.mouse_up(btn)` | btn(1/2/3) | boolean: 始终true | 鼠标松开 |
| `win.mouse_double_click()` | 无 | boolean: 始终true | 左键双击(间隔120ms) |
| `win.get_pid_by_name(exeName)` | exeName(进程名,如"StoneCat.exe") | number: PID; 未找到返回nil | 进程快照遍历查找 |
| `win.kill_process(pid)` | pid(进程ID) | boolean: 是否成功 | 强制结束(TerminateProcess) |
| `win.client_to_screen(hwnd, x, y)` | hwnd, x,y(客户区坐标) | 成功: x,y; 失败: nil,nil | 客户区→屏幕坐标(ClientToScreen) |
| `win.screen_to_client(hwnd, x, y)` | hwnd, x,y(屏幕坐标) | 成功: x,y; 失败: nil,nil | 屏幕→客户区坐标(ScreenToClient) |
| `win.beep(frequency, duration)` | frequency(Hz,37-32767), duration(ms) | boolean: 始终true | 主板蜂鸣器(Beep,阻塞) |
| `win.sleep(ms)` | ms(毫秒数) | boolean: 始终true | 阻塞线程睡眠(Sleep) |
| `win.perf_counter()` | 无 | number: 秒(double) | 高精度计时器(QueryPerformanceCounter) |
| `win.get_ntp_time()` | 无 | number: Unix时间戳(带小数); 失败nil | 阿里云NTP(203.107.6.88:123,超时2s) |
| `win.play_audio(file_path)` | file_path(mp3/wav路径,UTF-8) | boolean: 是否成功 | MCI异步播放,自动关闭上一条 |
| `win.stop_audio()` | 无 | boolean: 始终true | 停止并关闭当前音频 |
| `win.shell_execute([verb,] file[, params[, dir[, showCmd]]])` | verb("open"/"runas"/nil), file, params/dir/showCmd默认nil/1 | number: HINSTANCE,≤32失败 | ShellExecuteW封装 |
| `win.read_mem(pid, addr, len)` | pid, addr(64位地址), len(1-4096字节) | 成功: string(原始字节); 失败nil | ReadProcessMemory |
| `win.write_mem(pid, addr, data)` | pid, addr(64位地址), data(1-4096字节串) | boolean: 是否完整写入 | WriteProcessMemory |
| `win.unload()` | 无 | boolean: 是否成功 | FreeLibrary卸载自身DLL |
| `win.get_async_key_state(vk)` | vk(虚拟键码) | boolean: 是否正被按下 | 检测按键按下状态(GetAsyncKeyState) |
| `win.message_beep(type)` | type(提示音类型,0/16/32/48/64) | boolean: 是否成功 | 播放系统提示音(MessageBeep) |
| `win.flash_window_ex(hwnd[, count[, rate]])` | hwnd, count(闪烁次数,默认5), rate(间隔ms,默认200) | boolean: 是否成功 | 窗口标题栏闪烁提醒(FlashWindowEx) |
| `win.set_window_alpha(hwnd, alpha)` | hwnd, alpha(透明度0-255) | boolean: 是否成功 | 设置窗口透明度(WS_EX_LAYERED) |
| `win.get_system_metrics(idx)` | idx(系统指标索引) | number: 对应指标值 | 获取系统规格(GetSystemMetrics) |
| `win.get_system_info()` | 无 | table: {核心数,架构,页大小,处理器等级...} | 获取CPU/系统详细信息 |
| `win.get_memory_status()` | 无 | table: {总物理内存,可用内存,总虚拟内存,可用虚拟内存} | 获取内存使用状态(字节) |
| `win.get_smbios_info()` | 无 | table: {bios_serial, board_serial} | 获取BIOS/主板序列号(SMBIOS) |
| `win.get_volume_serial()` | 无 | number: C盘卷序列号 | 获取系统盘卷序列号 |
| `win.get_physical_disk_sn()` | 无 | table: {disk0="SN", disk1="SN", ...} | 获取物理硬盘序列号(最多16个) |
| `win.get_mac_address()` | 无 | table: {["网卡描述"]="XX:XX:XX:XX:XX:XX"} | 获取所有网卡MAC地址 |
| `win.crc32_str(text, salt)` | text(原始文本), salt(盐值) | number: CRC32校验值(无符号整数) | 计算带盐值的CRC32校验 |
| `win.get_mainboard_uuid()` | 无 | string: UUID格式("XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX") | 获取主板UUID(SMBIOS Type 1) |
| `win.md5_hex(text)` | text(原始文本) | string: 32位小写MD5(hex格式) | 计算文本MD5哈希值 |
| `win.find_window_ex(parent[, childAfter[, class[, title]]])` | parent(父窗口句柄), childAfter(起始子窗口), class(类名), title(标题) | number: 子窗口HWND; 未找到返回nil | 查找子窗口/控件(FindWindowExW) |
| `win.enum_child_windows(parent)` | parent(父窗口句柄) | table: {hwnd,class,title,ctrlID,visible,enabled} | 枚举所有子窗口(EnumChildWindows,最多1024个) |
| `win.get_control_text(hwnd)` | hwnd(控件句柄) | string: 控件文本 | 获取控件文本(支持长文本,GetWindowTextLengthW+GetWindowTextW) |
| `win.set_control_text(hwnd, text)` | hwnd(控件句柄), text(新文本UTF-8) | boolean: 是否成功 | 设置控件文本(SetWindowTextW) |
| `win.click_control(hwnd)` | hwnd(控件句柄) | boolean: 是否成功 | 点击控件中心(自动计算坐标+WM_LBUTTONDOWN/UP) |
| `win.get_parent_window(hwnd)` | hwnd(窗口句柄) | number: 父窗口HWND; 无父窗口返回0 | 获取父窗口句柄(GetParent) |
| `win.is_window_enabled(hwnd)` | hwnd(窗口句柄) | boolean: 是否可用 | 判断窗口是否可用(IsWindowEnabled) |
| `win.enable_window(hwnd, enable)` | hwnd(窗口句柄), enable(true启用/false禁用) | boolean: 之前是否已启用 | 启用或禁用窗口(EnableWindow) |
| `win.create_process(cmdline[, workDir[, showFlag]])` | cmdline(命令行), workDir(工作目录), showFlag(显示标志) | 成功: pid, processHandle<br>失败: nil, nil | 创建进程(CreateProcessW) |
| `win.wait_for_process(handle_or_pid[, timeout])` | handle_or_pid(进程句柄/PID), timeout(超时ms,默认INFINITE) | 成功: exitCode, false<br>超时: nil, true<br>错误: nil, false | 等待进程结束(WaitForSingleObject) |
| `win.get_process_path(pid)` | pid(进程ID) | string: 进程完整路径; 失败返回nil | 获取进程可执行文件路径(QueryFullProcessImageNameW) |
| `win.suspend_process(pid)` | pid(进程ID) | boolean: 是否全部挂起成功 | 挂起进程所有线程(SuspendThread) |
| `win.resume_process(pid)` | pid(进程ID) | boolean: 是否全部恢复成功 | 恢复进程所有线程(ResumeThread) |
| `win.enum_processes()` | 无 | table: {pid,ppid,threadCount,priority,exeName,path,...} | 增强版进程枚举(含完整路径) |
| `win.enum_all_child_windows(parent, callback)` | parent(父窗口句柄), callback(回调函数) | 无 | 枚举子窗口(回调版本,返回false停止) |
| `win.close_handle(handle)` | handle(Windows句柄) | 无 | 关闭句柄(CloseHandle) |
| `win.sha256_hex(text)` | text(原始文本) | string: 64位小写SHA256(hex格式) | 计算文本SHA256哈希值(带内置盐) |
| `win.open(file[, dir[, show]])` | file(要打开的文件/URL), dir(工作目录), show(窗口显示) | number: HINSTANCE,≤32失败 | ShellExecuteW简化版,固定使用"open"动词 |
| `win.create_process_bypass(cmdline[, workDir[, showFlag]])` | cmdline(命令行), workDir(工作目录), showFlag(显示标志) | 成功: pid, processHandle<br>失败: nil, NTSTATUS | 绕过hook走ntdll底层API创建进程(ZwCreateUserProcess) |
| `win.create_process_com(file[, workDir[, verb[, showFlag]]])` | file(要执行的文件), workDir(工作目录), verb(操作动词), showFlag(显示标志) | 成功: true, result<br>失败: nil, HRESULT | 通过COM Shell.Application创建进程,绕过常规hook |
| `win.set_english_ime()` | 无 | boolean: 始终true | 切换为英语输入法,关闭当前IME并全局禁用IME |
| `win.set_chinese_ime()` | 无 | boolean: 始终true | 还原中文输入法,恢复IME启用并设置当前窗口IME为打开状态 |
| `win.disable_ime()` | 无 | boolean: 始终true | 保存当前窗口IME上下文并解除关联,彻底禁用IME输入 |
| `win.enable_ime()` | 无 | boolean: 始终true | 恢复之前disable_ime保存的IME上下文,重新启用输入法 |


## 所有api分类速查表(共 84 个)
| 分类 | 函数名 |
|------|--------|
| **对话框** | win.msgbox |
| **窗口查找与信息** | win.find_window, win.get_top_hwnd, win.get_next_hwnd, win.is_window_visible, win.get_class_name, win.get_window_pid, win.get_foregroundhwnd, win.enum_all_windows, **win.find_window_ex**, **win.enum_child_windows**, **win.get_parent_window**, **win.is_window_enabled** |
| **窗口标题** | win.get_window_title, win.set_window_title |
| **窗口状态控制** | win.show_window, win.set_foreground, win.set_top_most, win.min_window, win.max_window, win.restore_window, win.close_window, win.post_close, win.flash_window_ex, win.set_window_alpha, **win.enable_window** |
| **控件操作** | **win.get_control_text**, **win.set_control_text**, **win.click_control** |
| **窗口尺寸与位置** | win.get_window_rect, win.set_window_pos |
| **鼠标光标** | win.get_cursor_pos, win.set_cursor_pos |
| **剪贴板** | win.get_clipboard, win.set_clipboard |
| **键盘操作** | win.keybd, win.get_async_key_state |
| **窗口消息** | win.send_message, win.post_message |
| **鼠标模拟** | win.mouse_click, win.mouse_down, win.mouse_up, win.mouse_double_click |
| **进程操作** | win.get_pid_by_name, win.kill_process, **win.create_process**, **win.wait_for_process**, **win.get_process_path**, **win.suspend_process**, **win.resume_process**, **win.enum_processes**, **win.create_process_bypass**, **win.create_process_com** |
| **坐标转换** | win.client_to_screen, win.screen_to_client |
| **系统工具** | win.beep, win.message_beep, win.sleep, win.perf_counter, win.get_ntp_time |
| **音频播放** | win.play_audio, win.stop_audio |
| **Shell执行** | win.shell_execute, **win.open** |
| **进程内存读写** | win.read_mem, win.write_mem |
| **DLL管理** | win.unload |
| **系统信息获取** | win.get_system_metrics, win.get_system_info, win.get_memory_status |
| **硬件标识** | win.get_smbios_info, win.get_volume_serial, win.get_physical_disk_sn, win.get_mac_address, win.get_mainboard_uuid |
| **哈希算法** | win.crc32_str, win.md5_hex, **win.sha256_hex** |
| **句柄管理** | **win.close_handle** |
| **高级枚举** | **win.enum_all_child_windows** |
| **输入法控制** | **win.set_english_ime**, **win.set_chinese_ime**, **win.disable_ime**, **win.enable_ime** |
## api详细分类介绍

### 1. 对话框

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.msgbox(text, caption[, type])` | `text` (string): 消息内容<br>`caption` (string): 标题<br>`type` (number, 可选): 按钮类型 <br>`MB_OK`(0)默认，只有`确定`按钮 | `number`: 用户点击的按钮 ID（如 1=OK, 2=Cancel） | 调用 Windows `MessageBoxW` 弹出模态对话框 |

**type 常用值：**

| 常量名（自行定义） | 值 | 含义 |
|---------------------|----|------|
| MB_OK | 0 | 仅"确定"按钮 |
| MB_OKCANCEL | 1 | 确定 + 取消 |
| MB_ABORTRETRYIGNORE | 2 | 中止 + 重试 + 忽略 |
| MB_YESNO | 3 | 是 + 否 + 取消 |
| MB_YESNO | 4 | 是 + 否 |
| MB_RETRYCANCEL | 5 | 取消 + 重试 |
| MB_YESNO | 6 | 是 + 否 + 取消 |
| MB_ICONERROR | 16 | 错误图标 (X) |
| MB_ICONQUESTION | 32 | 问题图标 (？) |
| MB_ICONWARNING | 48 | 警告图标 (!) |
| MB_ICONINFORMATION | 64 | 信息图标 (i) |



### 2. 窗口查找与信息

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.find_window(title)` | `title` (string): 窗口标题（UTF-8） | `number`: 窗口句柄 HWND（整数，未找到返回 0） | 按标题查找顶层窗口（封装 `FindWindowW`） |
| `win.get_top_hwnd()` | 无 | `number`: HWND | 获取当前 Z 序最顶部的窗口（`GetTopWindow(NULL)`） |
| `win.get_next_hwnd(hwnd)` | `hwnd` (number): 起始窗口句柄 | `number`: 下一个兄弟窗口的 HWND，若无则返回 0 | 获取 Z 序中的下一个窗口（`GW_HWNDNEXT`） |
| `win.is_window_visible(hwnd)` | `hwnd` (number): 窗口句柄 | `boolean`: 是否可见 | 判断窗口是否具有 `WS_VISIBLE` 样式 |
| `win.get_class_name(hwnd)` | `hwnd` (number): 窗口句柄 | `string`: 窗口类名（UTF-8） | 获取窗口注册类名（`GetClassNameW`） |
| `win.get_window_pid(hwnd)` | `hwnd` (number): 窗口句柄 | `number`: 进程 ID (PID) | 获取创建该窗口的进程 ID（`GetWindowThreadProcessId`） |
| `win.get_foregroundhwnd()` | 无 | `number`: 当前前台窗口 HWND | 获取用户当前正在操作的窗口句柄（`GetForegroundWindow`） |
| `win.enum_all_windows()` | 无 | `table`: 顶层窗口数组，每个元素为 `{hwnd, title, classname, pid, visible}` | 枚举系统所有顶层窗口（封装 `EnumWindows`），最多返回 2048 条 |
---

### 3. 窗口标题

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.get_window_title(hwnd)` | `hwnd` (number): 窗口句柄 | `string`: 窗口标题（UTF-8） | 读取窗口标题文本（`GetWindowTextW`） |
| `win.set_window_title(hwnd, newTitle)` | `hwnd` (number): 窗口句柄<br>`newTitle` (string): 新标题（UTF-8） | `boolean`: 是否成功 | 修改窗口标题（`SetWindowTextW`） |

---

### 4. 窗口状态控制

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.show_window(hwnd, cmd)` | `hwnd` (number): 窗口句柄<br>`cmd` (number): 显示命令 | `boolean`: 之前是否可见 | 通用窗口显示/隐藏（`ShowWindow`） |
| `win.set_foreground(hwnd)` | `hwnd` (number): 窗口句柄 | `boolean`: 是否成功 | 将窗口置顶为前台焦点（`SetForegroundWindow`） |
| `win.set_top_most(hwnd, enable)` | `hwnd` (number): 窗口句柄<br>`enable` (boolean): `true`=置顶，`false`=取消置顶 | 无 | 设置 / 取消窗口始终置顶（`HWND_TOPMOST`） |
| `win.min_window(hwnd)` | `hwnd` (number): 窗口句柄 | 无 | 最小化窗口（`SW_MINIMIZE`） |
| `win.max_window(hwnd)` | `hwnd` (number): 窗口句柄 | 无 | 最大化窗口（`SW_MAXIMIZE`） |
| `win.restore_window(hwnd)` | `hwnd` (number): 窗口句柄 | 无 | 还原窗口（从最小化/最大化恢复，`SW_RESTORE`） |
| `win.close_window(hwnd)` | `hwnd` (number): 窗口句柄 | 无 | **同步**发送 `WM_CLOSE` 关闭窗口（`SendMessageW`） |
| `win.post_close(hwnd)` | `hwnd` (number): 窗口句柄 | 无 | **异步**发送 `WM_CLOSE` 关闭窗口（`PostMessageW`），不阻塞 |

**showwindow 的 cmd 常用值：**

| 值 | 常量 | 含义 |
|----|------|------|
| 0 | SW_HIDE | 隐藏窗口 |
| 1 | SW_SHOWNORMAL | 正常显示（并激活） |
| 2 | SW_SHOWMINIMIZED | 最小化 |
| 3 | SW_SHOWMAXIMIZED | 最大化 |
| 5 | SW_SHOW | 显示（不改变大小/位置） |
| 9 | SW_RESTORE | 还原 |

---

### 5. 窗口尺寸与位置

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.get_window_rect(hwnd)` | `hwnd` (number): 窗口句柄 | 成功：4 个 `number` → `left, top, right, bottom`<br>失败：4 个 `nil` | 获取窗口外框在屏幕坐标中的矩形（`GetWindowRect`） |
| `win.set_window_pos(hwnd, x, y, w, h)` | `hwnd` (number): 窗口句柄<br>`x`, `y` (number): 左上角坐标<br>`w`, `h` (number): 宽和高 | 无 | 移动并缩放窗口（使用 `SWP_NOZORDER | SWP_NOACTIVATE`） |

---

### 6. 鼠标光标

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.get_cursor_pos()` | 无 | `number` x, `number` y | 获取当前鼠标光标屏幕坐标（`GetCursorPos`） |
| `win.set_cursor_pos(x, y)` | `x` (number): 目标 X<br>`y` (number): 目标 Y | `boolean`: 是否成功 | 设置鼠标光标位置（`SetCursorPos`） |

---

### 7. 剪贴板

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.get_clipboard()` | 无 | `string`: 剪贴板文本（UTF-8），失败或为空返回 `nil` | 读取剪贴板中的 Unicode 文本（`CF_UNICODETEXT`） |
| `win.set_clipboard(text)` | `text` (string): 要写入的文本（UTF-8） | `boolean`: 是否成功 | 将文本写入剪贴板，会先清空旧内容 |

---

### 8. 键盘模拟

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.keybd(vk[, flags])` | `vk` (number): 虚拟键码 (Virtual Key Code)<br>`flags` (number, 可选): 扩展标志，默认 0 | `boolean`: 始终 `true` | 模拟一次完整的按键（按下 + 等待 10ms + 弹起），底层调用 `keybd_event` |

**常用虚拟键码（十进制）：**

| 按键 | 键码 | 按键 | 键码 |
|------|------|------|------|
| Enter | 13 | Esc | 27 |
| Space | 32 | Tab | 9 |
| Backspace | 8 | Delete | 46 |
| ↑ | 38 | ↓ | 40 |
| ← | 37 | → | 39 |
| A–Z | 65–90 | 0–9 | 48–57 |
| F1–F12 | 112–123 | Ctrl | 17 |
| Shift | 16 | Alt | 18 |

> 完整列表参考 MSDN: [Virtual-Key Codes](https://learn.microsoft.com/en-us/windows/win32/inputdev/virtual-key-codes)

---

### 9. 窗口消息

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.send_message(hwnd, msg[, wParam[, lParam]])` | `hwnd` (number): 目标窗口<br>`msg` (number): 消息 ID<br>`wParam` (number, 可选): 默认 0<br>`lParam` (number, 可选): 默认 0 | `number`: LRESULT 返回值 | **同步**发送消息（`SendMessageW`），会等目标窗口处理完毕才返回 |
| `win.post_message(hwnd, msg[, wParam[, lParam]])` | 同上 | `boolean`: 是否投递成功 | **异步**投递消息（`PostMessageW`），立即返回不等待处理 |

**常用消息常量（十进制）：**

| 消息 | 值 | 消息 | 值 |
|------|----|------|----|
| WM_CLOSE | 16 | WM_DESTROY | 2 |
| WM_PAINT | 15 | WM_SIZE | 5 |
| WM_MOVE | 3 | WM_QUIT | 18 |
| WM_USER | 1024 | -- | -- |

---

### 10. 鼠标模拟

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.mouse_click(btn)` | `btn` (number): 1=左键，2=右键，3=中键 | `boolean`: 是否成功 | 模拟一次完整的鼠标点击（按下 + 10ms + 弹起），底层 `mouse_event` |
| `win.mouse_down(btn)` | `btn` (number): 1=左键，2=右键，3=中键 | `boolean`: 始终 `true` | 只模拟鼠标按键**按下**（用于拖拽等场景） |
| `win.mouse_up(btn)` | `btn` (number): 1=左键，2=右键，3=中键 | `boolean`: 始终 `true` | 只模拟鼠标按键**松开**（与 `mouse_down` 配对使用） |
| `win.mouse_double_click()` | 无 | `boolean`: 始终 `true` | 模拟左键**双击**（两次 click 间隔 120ms） |

> ⚠️ 使用前建议先 `setcursorpos` 把鼠标移到目标位置。`mouse_event` 在某些反作弊/游戏环境下可能被拦截。

---

### 11. 进程操作

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.get_pid_by_name(exeName)` | `exeName` (string): 进程可执行文件名，如 `"StoneCat.exe"` | `number`: PID，未找到返回 `nil` | 通过 `CreateToolhelp32Snapshot` 遍历进程查找 |
| `win.kill_process(pid)` | `pid` (number): 进程 ID | `boolean`: 是否成功 | 强制结束进程（`TerminateProcess`），使用 `PROCESS_TERMINATE` 权限 |

> ⚠️ `killprocess` 会立即终止目标进程，不执行清理，请谨慎使用。

---

### 12. 坐标转换

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.client_to_screen(hwnd, x, y)` | `hwnd` (number): 目标窗口<br>`x`, `y` (number): 客户区坐标 | 成功：`number` x, `number` y<br>失败（无效 hwnd）：`nil`, `nil` | 将窗口客户区坐标转换为屏幕绝对坐标（`ClientToScreen`） |
| `win.screen_to_client(hwnd, x, y)` | `hwnd` (number): 目标窗口<br>`x`, `y` (number): 屏幕坐标 | 成功：`number` x, `number` y<br>失败（无效 hwnd）：`nil`, `nil` | 将屏幕坐标转换为窗口客户区坐标（`ScreenToClient`） |

---

### 13. 系统工具

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.beep(frequency, duration)` | `frequency` (number): 频率 Hz（约 37–32767）<br>`duration` (number): 持续毫秒数 | `boolean`: 始终 `true` | 使主板蜂鸣器发声（`Beep`），**注意：会阻塞调用线程** |
| `win.sleep(ms)` | `ms` (number): 毫秒数 | `boolean`: 始终 `true` | 阻塞当前线程睡眠指定毫秒数（封装 `Sleep`） |
| `win.perf_counter()` | 无 | `number`: 当前高精度计时器值（秒，double） | 基于 `QueryPerformanceCounter`，精度远高于 `os.clock()`，适用于性能计时/帧间隔测量 |
| `win.get_ntp_time()` | 无 | `number`: Unix 时间戳（秒，带小数）；失败返回 `nil` | 从阿里云 NTP 服务器（`203.107.6.88:123`）获取网络时间，超时 2000ms |

---

### 14. 音频播放

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.play_audio(file_path)` | `file_path` (string): 音频文件路径（UTF-8），支持 `.mp3` / `.wav` | `boolean`: 是否成功 | 使用 Windows MCI 接口异步播放音频，内部自动关闭上一条音频并创建别名 `audio_alias`，**不会阻塞主线程** |
| `win.stop_audio()` | 无 | `boolean`: 始终 `true` | 停止并关闭当前播放的音频（`stop audio_alias` + `close audio_alias`） |

> ⚠️ `playaudio` 内部会先 `stop` + `close` 上一次的音频再播放新的，因此不支持同时播放多条音频。

**音频示例：**
```lua
local win = require("win")
-- 播放背景音乐
win.playaudio("BGM/start.mp3")
win.sleep(5000)
win.stopaudio()
```

---

### 15. Shell 执行

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.shell_execute([verb,] file[, params[, dir[, showCmd]]])` | `verb` (string, 可选): 操作动词，如 `"open"` / `"runas"` / `NULL`<br>`file` (string): 要执行的文件或 URL（UTF-8）<br>`params` (string, 可选): 命令行参数，默认 `NULL`<br>`dir` (string, 可选): 工作目录，默认 `NULL`<br>`showCmd` (number, 可选): 窗口显示命令，默认 `SW_SHOWNORMAL`(1) | `number`: `HINSTANCE` 句柄，值 ≤ 32 表示失败 | 封装 `ShellExecuteW`，可打开文件、启动程序、打开 URL、以管理员权限运行等 |
| `win.open(file[, dir[, show]])` | `file` (string): 要打开的文件/URL/程序（UTF-8）<br>`dir` (string, 可选): 工作目录<br>`show` (number, 可选): 窗口显示命令，默认 `SW_SHOWNORMAL`(1) | `number`: `HINSTANCE` 句柄，值 ≤ 32 表示失败 | `shell_execute` 的简化版，固定使用 `"open"` 动词，不支持传参（无 params）。适合快速打开文件、URL 或启动程序 |

**showCmd 常用值：**

| 值 | 常量 | 含义 |
|----|------|------|
| 0 | SW_HIDE | 隐藏窗口 |
| 1 | SW_SHOWNORMAL | 正常显示 |
| 3 | SW_SHOWMAXIMIZED | 最大化 |
| 7 | SW_SHOWMINNOACTIVE | 最小化但不激活 |

**常用 verb：**

| verb | 含义 |
|------|------|
| `open` | 默认操作，打开/执行目标 |
| `runas` | 以管理员权限运行（UAC 提权） |
| `explore` | 用资源管理器打开目录 |
| `print` | 打印文件 |
| `NULL` | 使用文件默认关联操作 |

**示例：**
```lua
-- 打开记事本
win.shellexecute("notepad.exe")
-- 打开网址
win.shellexecute("open", "https://www.baidu.com")
-- 以管理员权限运行
win.shellexecute("runas", "C:/tools/app.exe")
```

---

### 16. 进程内存读写

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.read_mem(pid, addr, len)` | `pid` (number): 目标进程 ID<br>`addr` (number): 目标内存地址（64 位整数）<br>`len` (number): 要读取的字节数，范围 1–4096 | 成功：`string`（原始字节串，可用 `string.byte` 解析）<br>失败：`nil` | 打开进程（`PROCESS_VM_READ`）后调用 `ReadProcessMemory` 读取原始内存 |
| `win.write_mem(pid, addr, data)` | `pid` (number): 目标进程 ID<br>`addr` (number): 目标内存地址（64 位整数）<br>`data` (string): 要写入的原始字节串，长度 1–4096 | `boolean`: 是否完整写入 | 打开进程（`PROCESS_VM_WRITE | PROCESS_VM_OPERATION`）后调用 `WriteProcessMemory` 写入 |

**使用示例：**
```lua
-- 读取进程 PID=1234 中地址 0x00401000 的 4 字节
local data = win.readmem(1234, 0x00401000, 4)
if data then
    local b1, b2, b3, b4 = string.byte(data, 1, 4)
    print(string.format("%02X %02X %02X %02X", b1, b2, b3, b4))
end
-- 写入 4 字节 (NOP 指令补丁示例)
win.writemem(1234, 0x00401000, string.char(0x90, 0x90, 0x90, 0x90))
```

> ⚠️ 目标进程必须允许当前用户访问（权限完整性级别不能低于目标）。地址和长度超出有效范围时读取/写入会失败。单次最大 4096 字节。部分游戏有反作弊保护，可能拦截读写。

---

### 17. DLL 管理

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.unload()` | 无 | `boolean`: 是否成功卸载 | 对自身 DLL 调用 `FreeLibrary` 减少引用计数。注意：卸载后当前 Lua 状态无法再调用任何 `win.*` 函数，一般用于脚本退出前的资源清理 |

---

## 类型映射说明

| C 类型 | Lua 类型 | 备注 |
|--------|----------|------|
| `HWND` / `DWORD` | `number`（整数） | 通过 `lua_pushinteger` 传递，Lua 侧当作普通整数使用 |
| `const char*` (UTF-8) | `string` | Lua 传入 UTF-8 字符串，内部自动 `MultiByteToWideChar` |
| `wchar_t*` | `string` | 返回时自动 `WideCharToMultiByte` 转回 UTF-8 |
| `BOOL` | `boolean` | 0 → `false`，非 0 → `true` |
| 失败情况 | `nil` / `false` | 部分函数失败时返回 `nil`，部分返回 `false`，见各函数说明 |

---

---

### 18. 键盘状态检测

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.get_async_key_state(vk)` | `vk` (number): 虚拟键码 | `boolean`: 当前是否正被按下 | 检测按键是否处于按下状态（`GetAsyncKeyState`），非阻塞式轮询 |

**示例：**
```lua
-- 检测Shift键是否被按下
if win.get_async_key_state(16) then
    print("Shift键被按下")
end
```

---

### 19. 系统提示与窗口特效

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.message_beep(type)` | `type` (number): 提示音类型 | `boolean`: 是否成功 | 播放系统默认提示音（`MessageBeep`） |
| `win.flash_window_ex(hwnd[, count[, rate]])` | `hwnd` (number): 窗口句柄<br>`count` (number, 可选): 闪烁次数，默认5<br>`rate` (number, 可选): 间隔ms，默认200 | `boolean`: 是否成功 | 窗口标题栏闪烁（`FlashWindowEx`），用于任务栏提醒用户 |
| `win.set_window_alpha(hwnd, alpha)` | `hwnd` (number): 窗口句柄<br>`alpha` (number): 透明度 0(完全透明)~255(不透明) | `boolean`: 是否成功 | 设置窗口透明度（需开启`WS_EX_LAYERED`样式） |

**message_beep 常用类型：**

| 值 | 含义 |
|----|------|
| 0 | 简单蜂鸣 |
| 16 | 手形图标 + 错误音 |
| 32 | 问号图标 + 问题音 |
| 48 | 感叹号 + 警告音 |
| 64 | 信息图标 + 信息音 |

**示例：**
```lua
-- 窗口闪烁提醒
win.flash_window_ex(hwnd, 5, 200)
-- 设置半透明
win.set_window_alpha(hwnd, 128)
-- 播放提示音
win.message_beep(64)
```

---

### 20. 系统信息获取

#### 20.1 系统度量

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.get_system_metrics(idx)` | `idx` (number): 系统指标索引 | `number`: 对应指标值 | 获取系统规格（`GetSystemMetrics`），如屏幕尺寸、边框宽度等 |

**常用索引值：**

| 索引 | 常量 | 含义 |
|------|------|------|
| 0 | SM_CXSCREEN | 主显示器宽度(像素) |
| 1 | SM_CYSCREEN | 主显示器高度(像素) |
| 23 | SM_CXSMALLICON | 小图标宽度 |
| 24 | SM_CYSMALLICON | 小图标高度 |

#### 20.2 系统硬件信息

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.get_system_info()` | 无 | `table`: {dwNumberOfProcessors, dwProcessorType, wProcessorArchitecture, dwPageSize, dwActiveProcessorMask, dwAllocationGranularity, wProcessorLevel, wProcessorRevision} | 获取CPU和系统架构详细信息 |
| `win.get_memory_status()` | 无 | `table`: {ullTotalPhys, ullAvailPhys, ullTotalVirtual, ullAvailVirtual} | 获取内存使用状态（字节） |

**示例：**
```lua
local info = win.get_system_info()
print("CPU核心数:", info.dwNumberOfProcessors)
print("处理器架构:", info.wProcessorArchitecture) -- 0=x86, 9=AMD64

local mem = win.get_memory_status()
print("总物理内存:", math.floor(mem.ullTotalPhys / 1024 / 1024), "MB")
print("可用内存:", math.floor(mem.ullAvailPhys / 1024 / 1024), "MB")
```

---

### 21. 硬件标识与序列号(授权/指纹用途)

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.get_smbios_info()` | 无 | `table`: {bios_serial, board_serial} | 从SMBIOS读取BIOS序列号和主板序列号 |
| `win.get_volume_serial()` | 无 | `number`: C盘卷序列号 | 获取系统盘卷序列号（`GetVolumeInformationA`） |
| `win.get_physical_disk_sn()` | 无 | `table`: {disk0="SN1", disk1="SN2", ...} | 遍历获取所有物理硬盘序列号（最多16个） |
| `win.get_mac_address()` | 无 | `table`: {["网卡描述"]="XX:XX:XX:XX:XX:XX", ...} | 获取所有网卡的MAC地址 |
| `win.get_mainboard_uuid()` | 无 | `string`: UUID格式（如"XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX"） | 获取主板UUID（从SMBIOS Type 1解析） |

> ⚠️ 这些函数主要用于**机器指纹识别/软件授权**场景。部分虚拟机环境下可能返回空值或虚拟化特征值。

**示例：**
```lua
local smbios = win.get_smbios_info()
print("BIOS序列号:", smbios.bios_serial or "未获取")
print("主板序列号:", smbios.board_serial or "未获取")

print("C盘序列号:", win.get_volume_serial())

local disks = win.get_physical_disk_sn()
for k,v in pairs(disks) do
    print(k, v)
end

local macs = win.get_mac_address()
for desc, mac in pairs(macs) do
    print(desc, "=>", mac)
end

print("主板UUID:", win.get_mainboard_uuid())
```

---

### 22. 哈希与校验算法

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.crc32_str(text, salt)` | `text` (string): 原始文本<br>`salt` (string): 盐值 | `number`: CRC32校验值（无符号整数） | 计算 `"text\|salt"` 的CRC32，用于生成设备指纹或完整性校验 |
| `win.md5_hex(text)` | `text` (string): 原始文本 | `string`: 32位小写MD5哈希（hex格式） | 计算文本的MD5摘要，纯C实现无依赖 |
| `win.sha256_hex(text)` | `text` (string): 原始文本 | `string`: 64位小写SHA256哈希（hex格式） | 计算文本的SHA256摘要，**内置固定盐值**（盐写在C代码内部，Lua侧不可见），纯C实现 |

**示例：**
```lua
-- CRC32带盐值（适合做设备指纹）
local crc = win.crc32_str("我的电脑", "secret_salt_2024")
print(string.format("CRC32: %08X", crc))

-- MD5哈希
local hash = win.md5_hex("hello world")
print("MD5:", hash) -- 输出: 5eb63bbbe01eeed093cb22bb8f5acdc3

-- SHA256哈希（带内置盐）
local hash256 = win.sha256_hex("hello world")
print("SHA256:", hash256) -- 输出: 64位hex字符串，含内置盐计算
```
---


---

### 23. 窗口增强操作（子窗口与控件）

#### 23.1 查找子窗口

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.find_window_ex(parent[, childAfter[, class[, title]]])` | `parent` (number): 父窗口句柄，0表示桌面<br>`childAfter` (number, 可选): 起始子窗口，0表示从头开始<br>`class` (string, 可选): 窗口类名（UTF-8）<br>`title` (string, 可选): 窗口标题（UTF-8） | `number`: 子窗口 HWND；未找到返回 `nil` | 查找符合条件的子窗口/控件（封装 `FindWindowExW`） |

**示例：**
```lua
local parent = win.find_window("记事本")
if parent then
    -- 查找类名为"Edit"的编辑框
    local edit = win.find_window_ex(parent, 0, "Edit", nil)
    if edit then
        local text = win.get_control_text(edit)
        print("编辑框内容:", text)
    end
    
    -- 查找标题为"打开"的按钮
    local btn = win.find_window_ex(parent, 0, nil, "打开")
end
```

#### 23.2 枚举子窗口

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.enum_child_windows(parent)` | `parent` (number): 父窗口句柄 | `table`: 子窗口数组，每个元素为 `{hwnd, class, title, ctrlID, visible, enabled}` | 枚举指定窗口的所有子窗口（`EnumChildWindows`），最多返回 1024 个 |

**返回值结构说明：**

| 索引 | 字段名 | 类型 | 说明 |
|------|--------|------|------|
| 1 | hwnd | number | 子窗口句柄 |
| 2 | class | string | 窗口类名 |
| 3 | title | string | 窗口标题/文本 |
| 4 | ctrlID | number | 控件ID（`GWLP_ID`） |
| 5 | visible | boolean | 是否可见 |
| 6 | enabled | boolean | 是否可用 |

**示例：**
```lua
local hwnd = win.find_window("计算器")
if hwnd then
    local children = win.enum_child_windows(hwnd)
    print("子窗口数量:", #children)
    for i, child in ipairs(children) do
        print(string.format("[%d] hwnd=%d class=%s title=%s id=%d visible=%s enabled=%s",
            i, child[1], child[2], child[3], child[4], child[5], tostring(child[6]), tostring(child[7])))
    end
end
```

#### 23.3 控件文本操作

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.get_control_text(hwnd)` | `hwnd` (number): 控件句柄 | `string`: 控件文本（UTF-8）；空控件返回空字符串 | 获取控件文本（先调用 `GetWindowTextLengthW` 获取长度，再分配缓冲区读取，支持长文本） |
| `win.set_control_text(hwnd, text)` | `hwnd` (number): 控件句柄<br>`text` (string): 要设置的文本（UTF-8） | `boolean`: 是否成功 | 设置控件文本（`SetWindowTextW`） |

**示例：**
```lua
local hwnd = win.find_window("记事本")
if hwnd then
    local edit = win.find_window_ex(hwnd, 0, "Edit", nil)
    if edit then
        -- 读取当前内容
        local content = win.get_control_text(edit)
        print("当前内容:", content)
        
        -- 设置新内容
        win.set_control_text(edit, "这是通过API设置的新内容")
    end
end
```

#### 23.4 控件点击操作

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.click_control(hwnd)` | `hwnd` (number): 控件句柄 | `boolean`: 是否成功 | 自动计算控件中心坐标，并发送 `WM_LBUTTONDOWN` + `WM_LBUTTONUP` 消息模拟点击 |

**实现原理：**
1. 调用 `GetWindowRect` 获取控件屏幕坐标
2. 计算中心点 `(left + width/2, top + height/2)`
3. 将屏幕坐标转换为客户区坐标（`ScreenToClient`）
4. 发送鼠标按下和松开消息（间隔 10ms）

**示例：**
```lua
local hwnd = win.find_window("记事本")
if hwnd then
    -- 查找"保存"按钮并点击
    local btnSave = win.find_window_ex(hwnd, 0, 0, "保存")
    if btnSave then
        win.click_control(btnSave)
    end
end
```

> ⚠️ `click_control` 发送的是窗口消息，不是真实的鼠标事件。某些程序可能不响应这种模拟方式。

#### 23.5 窗口父子关系与状态

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.get_parent_window(hwnd)` | `hwnd` (number): 窗口句柄 | `number`: 父窗口 HWND；无父窗口返回 0 | 获取父窗口句柄（`GetParent`） |
| `win.is_window_enabled(hwnd)` | `hwnd` (number): 窗口句柄 | `boolean`: 是否可用（非灰色状态） | 判断窗口是否处于启用状态（`IsWindowEnabled`） |
| `win.enable_window(hwnd, enable)` | `hwnd` (number): 窗口句柄<br>`enable` (boolean): `true`=启用，`false`=禁用 | `boolean`: 之前是否已启用 | 启用或禁用指定窗口（`EnableWindow`） |

**示例：**
```lua
local hwnd = win.find_window("某个应用")
if hwnd then
    -- 获取父窗口
    local parent = win.get_parent_window(hwnd)
    print("父窗口句柄:", parent)
    
    -- 检查窗口是否可用
    if not win.is_window_enabled(hwnd) then
        print("窗口已被禁用，正在启用...")
        win.enable_window(hwnd, true)
    end
    
    -- 禁用某个按钮（如防止重复点击）
    local btn = win.find_window_ex(hwnd, 0, nil, "提交")
    if btn then
        win.enable_window(btn, false)  -- 灰色禁用
        win.sleep(3000)
        win.enable_window(btn, true)   -- 重新启用
    end
end
```

#### 23.6 回调式子窗口枚举

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.enum_all_child_windows(parent, callback)` | `parent` (number): 父窗口句柄<br>`callback` (function): 回调函数 `function(hwnd) -> boolean` | 无 | 枚举子窗口，对每个子窗口调用回调函数。回调返回 `false` 时停止枚举 |

**示例：**
```lua
local hwnd = win.find_window("资源管理器")
if hwnd then
    print("开始枚举子窗口:")
    win.enum_all_child_windows(hwnd, function(child_hwnd)
        local cls = win.get_class_name(child_hwnd)
        local title = win.get_window_title(child_hwnd)
        print(string.format("  hwnd=%d class=%s title=%s", child_hwnd, cls or "", title or ""))
        return true  -- 继续枚举下一个
        -- return false  -- 取消注释可提前停止枚举
    end)
end
```

> 💡 **使用场景**：当你需要在枚举过程中进行复杂逻辑判断或提前终止时，使用回调版本更灵活。

---

### 24. 进程增强操作

#### 24.1 创建进程

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.create_process(cmdline[, workDir[, showFlag]])` | `cmdline` (string): 命令行（UTF-8），如 `"notepad.exe test.txt"`<br>`workDir` (string, 可选): 工作目录<br>`showFlag` (number, 可选): 窗口显示标志，默认 `SW_SHOWNORMAL`(1) | 成功：`pid` (number), `processHandle` (number)<br>失败：`nil`, `nil` | 创建新进程（`CreateProcessW`），返回 PID 和进程句柄 |

**showFlag 常用值：**

| 值 | 常量 | 含义 |
|----|------|------|
| 0 | SW_HIDE | 隐藏窗口 |
| 1 | SW_SHOWNORMAL | 正常显示 |
| 3 | SW_SHOWMAXIMIZED | 最大化显示 |
| 7 | SW_SHOWMINNOACTIVE | 最小化但不激活 |

**示例：**
```lua
-- 打开记事本
local pid, handle = win.create_process("notepad.exe")
if pid then
    print("进程已创建, PID =", pid)
    print("进程句柄 =", handle)
    
    -- 等待用户关闭记事本
    local exitCode, timedOut = win.wait_for_process(handle, 10000)
    if timedOut then
        print("10秒内未关闭")
    else
        print("进程已退出, 退出码 =", exitCode)
    end
    
    -- 关闭句柄
    win.close_handle(handle)
else
    print("创建进程失败")
end

-- 以特定工作目录启动程序
local pid2, h2 = win.create_process("cmd.exe /c dir", "C:\\", 0)
```

#### 24.2 等待进程结束

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.wait_for_process(handle_or_pid[, timeout])` | `handle_or_pid` (number): 进程句柄（>65536）或 PID（≤65536）<br>`timeout` (number, 可选): 超时时间（毫秒），默认 `INFINITE`（无限等待） | 成功：`exitCode` (number), `false` (boolean)<br>超时：`nil`, `true`<br>错误：`nil`, `false` | 等待进程退出（`WaitForSingleObject` + `GetExitCodeProcess`） |

**返回值说明：**

| 场景 | 返回值1 | 返回值2 | 含义 |
|------|---------|---------|------|
| 进程正常退出 | 退出码（number） | `false` | 成功获取退出码 |
| 超时未退出 | `nil` | `true` | 达到超时时间 |
| 句柄/PID无效 | `nil` | `false` | 无法打开进程或句柄无效 |

**示例：**
```lua
-- 方式1：使用PID等待（内部会临时打开进程）
local pid = win.get_pid_by_name("notepad.exe")
if pid then
    local code, timeout = win.wait_for_process(pid, 5000)  -- 等待5秒
    if timeout then
        print("Notepad仍在运行")
    else
        print("Notepad已退出, 代码=", code)
    end
end

-- 方式2：使用句柄等待（推荐，更高效）
local pid, handle = win.create_process("calc.exe")
if handle then
    win.sleep(2000)
    local code = win.wait_for_process(handle)  -- 无限等待
    print("计算器退出码:", code)
    win.close_handle(handle)
end
```

#### 24.3 获取进程路径

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.get_process_path(pid)` | `pid` (number): 进程 ID | `string`: 进程可执行文件的完整路径（UTF-8）；失败返回 `nil` | 获取进程的完整文件路径（`QueryFullProcessImageNameW`） |

**示例：**
```lua
-- 查找并显示记事本的完整路径
local pid = win.get_pid_by_name("notepad.exe")
if pid then
    local path = win.get_process_path(pid)
    if path then
        print("Notepad路径:", path)  -- 输出类似: C:\Windows\System32\notepad.exe
    else
        print("无法获取路径（权限不足或进程已退出）")
    end
end

-- 结合枚举进程使用
local processes = win.enum_processes()
for _, proc in ipairs(processes) do
    local pid = proc[1]
    local name = proc[5] or "Unknown"
    local path = proc[6] or "N/A"
    if name ~= "Unknown" then
        print(string.format("PID=%-8d Name=%-30s Path=%s", pid, name, path))
    end
end
```

#### 24.4 进程挂起与恢复

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.suspend_process(pid)` | `pid` (number): 进程 ID | `boolean`: 所有线程是否都挂起成功 | 挂起进程的所有线程（遍历 `TH32CS_SNAPTHREAD`，对每个线程调用 `SuspendThread`） |
| `win.resume_process(pid)` | `pid` (number): 进程 ID | `boolean`: 所有线程是否都恢复成功 | 恢复进程的所有线程（`ResumeThread`） |

**⚠️ 重要提示：**
- 挂起进程会导致其完全冻结（UI无响应、网络超时等）
- 恢复前请确保不会造成数据不一致
- 需要足够的权限（通常需要管理员权限或相同用户上下文）

**示例：**
```lua
local pid = win.get_pid_by_name("some_game.exe")
if pid then
    print("正在挂起进程...")
    local ok = win.suspend_process(pid)
    if ok then
        print("✓ 进程已挂起（游戏暂停）")
        win.sleep(5000)  -- 暂停5秒
        
        print("正在恢复进程...")
        ok = win.resume_process(pid)
        if ok then
            print("✓ 进程已恢复（游戏继续）")
        else
            print("✗ 恢复失败")
        end
    else
        print("✗ 挂起失败（权限不足？）")
    end
end
```

#### 24.5 增强版进程枚举

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.enum_processes()` | 无 | `table`: 进程信息数组，每个元素包含详细信息 | 枚举系统所有进程（`CreateToolhelp32Snapshot`），比 `get_pid_by_name` 返回更多信息 |

**返回值结构说明（每个元素）：**

| 索引 | 字段名 | 类型 | 说明 |
|------|--------|------|------|
| 1 | pid | number | 进程 ID |
| 2 | ppid | number | 父进程 ID |
| 3 | threadCount | number | 线程数 |
| 4 | priority | number | 基础优先级 |
| 5 | exeName | string | 可执行文件名（UTF-8） |
| 6 | path | string | 完整路径（UTF-8）；无法获取时为 `nil` |

**示例：**
```lua
local processes = win.enum_processes()
print("系统进程总数:", #processes)

-- 查找所有Node.js进程
local node_processes = {}
for _, proc in ipairs(processes) do
    local pid, ppid, threads, prio, name, path = proc[1], proc[2], proc[3], proc[4], proc[5], proc[6]
    
    -- 只显示有名称的进程
    if name and name ~= "" then
        if name:match("node%.exe") then
            table.insert(node_processes, {
                pid = pid,
                name = name,
                path = path or "N/A",
                threads = threads
            })
        end
        
        -- 格式化输出前20个进程
        if #node_processes <= 20 then
            print(string.format("PID=%-8d PPID=%-8d Threads=%-3d Prio=%-3d %-25s %s",
                pid, ppid, threads, prio, name, path or ""))
        end
    end
end

print("\n找到 Node.js 进程数:", #node_processes)

-- 高级用法：构建进程树
print("\n=== 进程树示例 ===")
for _, proc in ipairs(processes) do
    if proc[2] == 0 then  -- ppid=0 表示系统进程或孤儿进程
        print(string.format("[根进程] PID=%d Name=%s", proc[1], proc[5] or "System"))
    end
end
```

**对比旧版 `get_pid_by_name`：**

| 特性 | `get_pid_by_name` | `enum_processes` |
|------|-------------------|------------------|
| 返回信息 | 仅 PID | 完整信息（PID、PPID、线程数、优先级、名称、路径） |
| 用途 | 快速查找单个进程 | 批量分析/监控系统进程 |
| 性能 | 更快（找到即返回） | 较慢（遍历所有进程） |
| 适用场景 | 知道进程名，只需PID | 需要详细进程信息或批量处理 |

#### 24.6 绕过Hook创建进程（ntdll底层）

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.create_process_bypass(cmdline[, workDir[, showFlag]])` | `cmdline` (string): 命令行（UTF-8）<br>`workDir` (string, 可选): 工作目录<br>`showFlag` (number, 可选): 窗口显示标志，默认 1 | 成功：`pid` (number), `processHandle` (number)<br>失败：`nil`, `NTSTATUS` (number) | 绕过用户层hook，直接调用 `ntdll.dll` 的 `ZwCreateUserProcess` 底层API创建进程。**不会被常规的 `CreateProcessW` Hook拦截** |

**实现原理：**
1. 动态加载 `ntdll.dll` 获取 `RtlInitUnicodeString`、`RtlCreateProcessParametersEx`、`RtlDestroyProcessParameters`、`ZwCreateUserProcess` 函数指针
2. 使用 `RtlCreateProcessParametersEx` 手动构造进程参数块
3. 通过 `ZwCreateUserProcess` 直接从内核模式创建进程，绕过用户态的 API Hook

**示例：**
```lua
-- 绕过Hook启动Notepad
local pid, handle = win.create_process_bypass("notepad.exe")
if pid then
    print("绕过Hook创建成功, PID =", pid)
    win.wait_for_process(handle, 5000)
    win.close_handle(handle)
else
    print("创建失败, NTSTATUS =", handle)
end

-- 带工作目录和隐藏窗口
local pid2, h2 = win.create_process_bypass("cmd.exe /c whoami", "C:\\Windows\\Temp", 0)
```

> ⚠️ **注意事项**：需要 `ntdll.dll` 存在（始终存在）。函数指针获取失败时会返回 `nil, "ntdll func missing"`。此API创建的子进程继承了当前进程的安全上下文，适用于反作弊/安全软件环境下需要绕过Hook的场景。

#### 24.7 通过COM组件创建进程（Shell.Application）

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.create_process_com(file[, workDir[, verb[, showFlag]]])` | `file` (string): 要执行的文件路径（UTF-8）<br>`workDir` (string, 可选): 工作目录<br>`verb` (string, 可选): 操作动词，如 `"open"` / `"runas"`<br>`showFlag` (number, 可选): 窗口显示标志，默认 1 | 成功：`true` (boolean), `result` (number)<br>失败：`nil`, `HRESULT` (number) | 通过 COM 接口 `Shell.Application` 的 `ShellExecute` 方法创建进程。**绕过常规 Win32 API Hook，走COM调度路径** |

**实现原理：**
1. 通过 `CLSIDFromProgID("Shell.Application")` 获取 Shell 对象的 CLSID
2. 使用 `CoCreateInstance` 创建 IDispatch 接口实例
3. 通过 `Invoke` 调用 `ShellExecute` 方法执行目标文件

**示例：**
```lua
-- 方式1：默认打开
local ok, result = win.create_process_com("notepad.exe")
if ok then
    print("COM创建成功, result =", result)
else
    print("COM创建失败, HRESULT =", result)
end

-- 方式2：以管理员权限运行
local ok2, r2 = win.create_process_com("C:\\tools\\admin_tool.exe", nil, "runas")

-- 方式3：指定工作目录和隐藏窗口
local ok3, r3 = win.create_process_com("myapp.exe", "C:\\work", "open", 0)
```

> ⚠️ **注意事项**：初次调用会自动初始化 COM (`CoInitializeEx`)。与 `shell_execute` 不同，`create_process_com` 走 IDispatch 调度而非直接 Win32 API 调用。返回值模型为 `(bool, result)`，成功时第一个返回值为 `true`。

---

### 25. 句柄管理

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.close_handle(handle)` | `handle` (number): Windows 内核对象句柄 | 无 | 关闭指定的句柄并释放相关资源（`CloseHandle`） |

**重要说明：**
- ⚠️ **仅关闭通过 `create_process` 返回的句柄或其他你明确拥有的句柄**
- ❌ **不要关闭**窗口句柄（HWND）、`find_window` 返回的值等
- ✅ **应该关闭**：`create_process` 返回的 processHandle、文件句柄等内核对象
- 调用后句柄立即失效，后续使用会导致未定义行为

**示例：**
```lua
-- 正确用法：关闭创建进程返回的句柄
local pid, hProcess = win.create_process("notepad.exe")
if hProcess then
    -- 使用句柄做一些操作...
    local code = win.wait_for_process(hProcess, 5000)
    
    -- 操作完成后关闭句柄释放资源
    win.close_handle(hProcess)
    print("句柄已关闭")
end

-- 错误用法示例（不要这样做！）：
-- local hwnd = win.find_window("记事本")
-- win.close_handle(hwnd)  -- ❌ 这是窗口句柄，不能这样关闭！
```

**何时需要手动关闭句柄：**
1. ✅ `create_process` 返回的 `processHandle` - 使用完毕后必须关闭
2. ✅ 通过 WinAPI 自行打开的文件/进程/线程/事件等内核对象句柄
3. ❌ 窗口句柄（HWND）- 由系统管理，不需要也不应该手动关闭
4. ❌ 其他 win.* 函数返回的 HWND 值

---

## 新增 API 使用注意事项

### 🔒 权限要求

1. **`suspend_process` / `resume_process`**：需要足够的权限访问目标进程的所有线程，通常要求：
   - 相同安全上下文（同一用户）
   - 或管理员权限（UAC 提权）
   - 部分系统关键进程（如 `csrss.exe`）即使管理员也无法挂起

2. **`get_process_path`**：需要 `PROCESS_QUERY_INFORMATION` 权限
   - 普通用户可以查询自己的进程
   - 查询其他用户的进程可能需要提升权限

3. **`create_process`**：以调用者的权限运行
   - 如需管理员权限，结合 `shell_execute("runas", ...)` 使用

### ⚡ 性能建议

1. **`enum_processes` vs `get_pid_by_name`**：
   - 只需查找单个进程 → 用 `get_pid_by_name`（更快）
   - 需要批量信息或进程树 → 用 `enum_processes`

2. **`enum_child_windows` vs `enum_all_child_windows`**：
   - 需要完整数据表格 → 用 `enum_child_windows`（返回 table）
   - 需要在枚举过程中动态过滤/中断 → 用 `enum_all_child_windows`（回调版本）

3. **`wait_for_process` 的参数选择**：
   - 传入 **句柄**（>65536）→ 更高效，无需重复 OpenProcess
   - 传入 **PID**（≤65556）→ 方便，但每次调用都会临时打开/关闭进程

### 🎯 典型应用场景

**场景1：自动化测试 - 操作第三方应用界面**
```lua
local win = require("win")

-- 1. 找到目标窗口
local hwnd = win.find_window("目标应用标题")
if not hwnd then return end

-- 2. 查找并填写输入框
local edit = win.find_window_ex(hwnd, 0, "Edit", nil)
if edit then
    win.set_control_text(edit, "自动填入的内容")
end

-- 3. 点击确定按钮
local btnOK = win.find_window_ex(hwnd, 0, nil, "确定")
if btnOK then
    win.click_control(btnOK)
end
```

**场景2：进程监控与管理**
```lua
-- 启动一个子进程并监控
local pid, hProc = win.create_process("worker.exe", "C:\\work", 0)
if hProc then
    -- 主循环：定期检查进程状态
    for i = 1, 60 do  -- 最多监控60次（约1分钟）
        local exitCode, timedOut = win.wait_for_process(hProc, 1000)  -- 每秒检查一次
        if not timedOut then
            print("进程正常退出, 代码:", exitCode)
            break
        end
        
        -- 可以在这里做其他事情...
        print("进程仍在运行... 已等待", i, "秒")
    end
    
    -- 如果超时强制结束
    local _, stillRunning = win.wait_for_process(hProc, 0)
    if stillRunning then
        print("超时，强制结束进程")
        win.kill_process(pid)
    end
    
    win.close_handle(hProc)
end
```

**场景3：游戏暂停/继续（调试用途）**
```lua
local GAME_NAME = "TargetGame.exe"
local pid = win.get_pid_by_name(GAME_NAME)

if pid then
    -- 按F10键切换暂停/继续
    while true do
        if win.get_async_key_state(121) then  -- F10键码
            print("切换暂停状态...")
            -- 这里可以实现状态切换逻辑
            win.suspend_process(pid)
            win.sleep(3000)
            win.resume_process(pid)
            
            -- 防止连续触发
            win.sleep(500)
        end
        win.sleep(100)
    end
end
```


---

### 26. 输入法控制（IME）

| 函数 | 参数 | 返回值 | 说明 |
|------|------|--------|------|
| `win.set_english_ime()` | 无 | `boolean`: 始终 `true` | 切换为英语输入法：先关闭当前前台窗口的 IME 打开状态（`ImmSetOpenStatus(FALSE)`），再全局禁用 IME（`ImmDisableIME(-1)`） |
| `win.set_chinese_ime()` | 无 | `boolean`: 始终 `true` | 还原中文输入法：先全局启用 IME（`ImmDisableIME(0)`），再将当前前台窗口的 IME 设为打开状态（`ImmSetOpenStatus(TRUE)`） |
| `win.disable_ime()` | 无 | `boolean`: 始终 `true` | 彻底禁用指定窗口的 IME：保存当前前台窗口的原始 IME 上下文（`ImmGetContext` + `ImmAssociateContext(NULL)`），解除 IME 与窗口的关联。**调用后即使切换输入法也不会在该窗口中输入中文** |
| `win.enable_ime()` | 无 | `boolean`: 始终 `true` | 恢复 `disable_ime` 禁用的 IME：将之前保存的 IME 上下文重新关联回原窗口（`ImmAssociateContext(hwnd, saved_imc)`），并设置 IME 为打开状态 |

**作用区别：**

| 函数 | 作用范围 | 效果 | 是否有状态记录 |
|------|---------|------|---------------|
| `set_english_ime` | 全局 + 当前窗口 | 关闭中文输入，全局禁用IME | 无（每次独立执行） |
| `set_chinese_ime` | 全局 + 当前窗口 | 恢复中文输入，启用IME | 无（每次独立执行） |
| `disable_ime` | 单个窗口（解除关联） | 彻底禁止该窗口接收IME输入，即使切换输入法也无效 | 有（保存上下文到全局变量） |
| `enable_ime` | 单个窗口（恢复关联） | 恢复之前 `disable_ime` 保存的IME上下文 | 有（读取之前保存的上下文） |

> ⚠️ `disable_ime` 和 `enable_ime` 是配对使用的，内部使用全局变量保存状态。**单窗口单实例**：同一时间只能对一个窗口进行 disable/enable 操作。第二次调用 `disable_ime` 会覆盖之前的保存状态。

**示例：**
```lua
-- 场景1：自动化脚本中临时切换到英文避免输入法干扰
win.set_english_ime()
win.sleep(2000)
-- 执行需要英文输入的操作...
win.set_chinese_ime()

-- 场景2：特定窗口中彻底禁用中文输入
-- （用户在游戏/应用中不想被输入法打断）
win.disable_ime()
win.sleep(10000)  -- 10秒内该窗口无法输入中文
win.enable_ime()
```

**底层实现说明：**
- `set_english_ime` / `set_chinese_ime` 使用 `ImmSetOpenStatus` 控制输入法开关 + `ImmDisableIME` 全局控制
- `disable_ime` / `enable_ime` 使用 `ImmAssociateContext` 将窗口与 IME 解除/恢复关联，效果更彻底
- 全局变量 `g_saved_imc` 和 `g_ime_hwnd` 存储 `disable_ime` 时的状态


## 注意事项

1. **句柄是整数**：所有 `HWND` 在 Lua 中以整数形式传递，**不要**对其进行算术运算。
2. **字符串编码**：所有传入和传出的字符串都是 **UTF-8**。如果你的 Lua 脚本使用 GBK/ANSI 编码保存，会出现乱码，请确认脚本文件编码。
3. **权限**：部分操作（如 `setforeground`、`findwindow` 查找管理员权限窗口）在 UAC 或 Session 隔离下可能失败，此时返回值会表示失败（`false` 或 `0`）。
4. **keybd 限制**：`keybd_event` 在某些游戏/反作弊环境下可能被拦截。
5. **setclipboard 内存管理**：C 层已将内存所有权交给系统剪贴板，无需（也不能）在 Lua 侧释放。
6. **线程安全**：所有函数均非线程安全，请勿在多线程 Lua 环境中并发调用。

## 库函数调用示例
```lua
local win = require("win")

function win.enumwindow(filterVisible, skip_taskbar, skip_uwp)
    filterVisible = filterVisible or false
    skip_taskbar = skip_taskbar ~= false
    skip_uwp = skip_uwp ~= false

    local skipClasses = {
        ["Shell_TrayWnd"] = true,
        ["Windows.UI.Core.CoreWindow"] = true,
        ["ApplicationFrameWindow"] = true,
        ["WTWindow"] = true,
    }

    local ret = {}
    local h = win.gettophwnd()
    local MAX = 256
    local cnt = 0
    while h ~= 0 and cnt < MAX do
        local ok = true
        if filterVisible then
            ok = win.iswindowvisible(h)
        end

        local cls = win.getclassname(h)
        local title = win.getwindowtitle(h)

        local skip = false
        if skip_taskbar and skipClasses[cls] then
            skip = true
        end
        if skip_uwp then
            if cls == "Windows.UI.Core.CoreWindow" or cls == "ApplicationFrameWindow" or cls == "WTWindow" then
                skip = true
            end
        end

        if ok and not skip then
            table.insert(ret, {
                hwnd = h,
                title = title,
                class = cls
            })
        end

        h = win.getnexthwnd(h)
        cnt = cnt + 1
    end
    return ret
end

print("==========1.窗口枚举测试==========")
local list = win.enumwindow(true, true, true)
print("应用窗口数量：",#list)
for i,v in ipairs(list) do
    print(i, string.format("%d", v.hwnd), v.title, v.class)
end

-- 拿到StoneCat窗口
local sc_hwnd = nil
for _,v in ipairs(list) do
    if v.class == "StoneCat" then
        sc_hwnd = v.hwnd
        break
    end
end
if not sc_hwnd then
    print("未找到StoneCat窗口，终止后面窗口相关测试")
    return
end
print("\nStoneCat hwnd = "..sc_hwnd)

print("\n==========2.getwindowpid 获取进程PID==========")
local pid = win.getwindowpid(sc_hwnd)
print("StoneCat PID = "..pid)

print("\n==========3.getwindowrect 窗口坐标==========")
local l,t,r,b = win.getwindowrect(sc_hwnd)
print(string.format("left=%d top=%d right=%d bottom=%d 宽=%d 高=%d",l,t,r,b,r-l,b-t))

print("\n==========4.getwindowtitle 读取窗口标题==========")
local curTitle = win.getwindowtitle(sc_hwnd)
print("当前标题："..curTitle)

print("\n==========5.iswindowvisible 窗口可见性==========")
local vis = win.iswindowvisible(sc_hwnd)
print("窗口可见："..tostring(vis))

print("\n==========6.getcursorpos 获取鼠标坐标==========")
local mx,my = win.getcursorpos()
print(string.format("鼠标当前 x=%d y=%d",mx,my))

print("\n==========7.剪贴板读写测试==========")
--写剪贴板
local okSetClip = win.setclipboard("测试文本123 abc 中文")
print("写入剪贴板结果："..tostring(okSetClip))
--读剪贴板
local clipText = win.getclipboard()
print("读取剪贴板内容：["..tostring(clipText).."]")

print("\n==========8.msgbox弹窗测试==========")
win.msgbox("这是msgbox测试弹窗","提示",0)

--==================== 下面是会改变窗口状态的，需要测试把--去掉 ====================
print("\n----- 1.setwindowpos 移动窗口测试(250,250,800,600) -----")
win.setwindowpos(sc_hwnd,250,250,800,600)

print("\n----- 2.settopmost 置顶 -----")
win.settopmost(sc_hwnd,true)
os.execute("timeout /t 1 /nobreak >nul")
win.settopmost(sc_hwnd,false)

print("\n----- 3.minwindow最小化 + restore还原 -----")
win.minwindow(sc_hwnd)
os.execute("timeout /t 1 /nobreak >nul")
win.restorewindow(sc_hwnd)

print("\n----- 4.maxwindow最大化 + restore还原 -----")
win.maxwindow(sc_hwnd)
os.execute("timeout /t 1 /nobreak >nul")
win.restorewindow(sc_hwnd)

print("\n----- 5.setwindowtitle 修改标题，测试完改回去 -----")
win.setwindowtitle(sc_hwnd,"【测试修改标题】")
os.execute("timeout /t 1 /nobreak >nul")
win.setwindowtitle(sc_hwnd,curTitle)

print("\n----- 6.setcursorpos 设置鼠标位置 -----")
win.setcursorpos(400,300)

print("\n----- 7.keybd简单按键(回车键) -----")
win.keybd(13)

print("\n----- 8.closewindow关闭窗口（谨慎！会关掉StoneCat） -----")
win.closewindow(sc_hwnd)

print("\n==========9.getforegroundhwnd 前台窗口==========")
local fg = win.getforegroundhwnd()
print("当前前台 hwnd = "..tostring(fg))

print("\n==========10.enumallwindows 枚举所有窗口(前5个可见)==========")
local all = win.enumallwindows()
local show_cnt = 0
for _,w in ipairs(all) do
    local hwnd, title, cls, pid, vis = w[1], w[2], w[3], w[4], w[5]
    if vis and title and title ~= "" then
        print(string.format("  hwnd:%-10d pid:%-8d class=%s  【%s】", hwnd, pid, cls or "", title))
        show_cnt = show_cnt + 1
        if show_cnt >= 5 then break end
    end
end
print("总共枚举出 "..#all.." 个顶层窗口")

print("\n----- 11.clienttoscreen / screentoclient 坐标转换 -----")
local fg2 = win.getforegroundhwnd()
if fg2 ~= 0 then
    local sx, sy = win.clienttoscreen(fg2, 0, 0)
    print("前台窗口 client(0,0) → screen("..sx..", "..sy..")")
    local cx, cy = win.screentoclient(fg2, sx, sy)
    print("screen("..sx..", "..sy..") → client("..cx..", "..cy..")")
end

print("\n----- 12.beep 蜂鸣测试 800Hz 200ms -----")
win.beep(800, 200)
win.beep(1200, 200)

print("\n----- 13.以下为 sendmessage/postmessage 示例（只读，不关闭窗口） -----")
print("向 StoneCat 发送 WM_NULL(0) 探测消息：")
local sc_hwnd3 = win.findwindow(curTitle)
if sc_hwnd3 and sc_hwnd3 ~= 0 then
    local ret = win.sendmessage(sc_hwnd3, 0, 0, 0)
    print("  sendmessage WM_NULL 返回值="..tostring(ret))
    local ok = win.postmessage(sc_hwnd3, 0, 0, 0)
    print("  postmessage WM_NULL ok="..tostring(ok))
else
    print("  未找到 StoneCat 窗口，跳过消息测试")
end

print("\n----- 14.以下为进程/鼠标/close/postclose 测试（默认注释，取消后慎用） -----")

win.msgbox('1秒后,将自动打开易语言', "鼠标双击测试", 0)
local x,y = win.getcursorpos()
print("鼠标当前位置：",x,y)
win.setcursorpos(20,440)
sleep(1000)
-- 左键双击
win.mousedoubleclick()
-- win.mouseclick(1)
-- win.mouseclick(1)
win.setcursorpos(x,y) --移动鼠标
sleep(5000)
win.msgbox('\n请检查是否自动打开易语言', "鼠标双击测试", 0)
print("\n请检查左键双击是否完成")
-- 右键单击
-- win.mouseclick(2)
-- 拆分按下松开，用于拖拽
-- win.mousedown(1)
-- sleep(1000)
-- win.mouseup(1)

print("\n----- 15. killprocess 进程杀死示例 ⚠️慎用 -----")
win.msgbox('3秒后,将自动关闭易语言', "关闭进程测试", 0)
sleep(3000)
local pid = win.getpidbyname("e.exe")
if pid then
	print("-- win.killprocess(pid) 传入进程PID强制结束进程")
	local ok = win.killprocess(pid)
	print("kill result:", ok)
end

print("\n=====全部只读接口测试完成，修改类接口请手动打开注释测试=====")
```