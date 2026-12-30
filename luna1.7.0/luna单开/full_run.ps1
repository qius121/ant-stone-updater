# -*- coding: utf-8 -*-
# full_run.ps1 v3 - full autonomous chain (ASCII comments only, PS5.1 safe):
#   NOTE    luna.exe IS the old assa.exe (renamed). The "assa" main window
#           (ThunderRT6Main / ThunderRT6FormDC) belongs to luna.exe, and
#           luna_loader.dll is injected into it via the import table.
#           So every "assa" mention below == luna.exe in this tree.
#   step0   NEVER touch the ini; 47/48/69/70 follow ini, 52/53 gated by login
#   step0b  read creds from <脚本目录>\usrinfo.txt (账号/密码/主机/副机)
#           usrinfo.txt 跟着 luna单开 文件夹走, 用户自己改; 缺失时自动生成模板并退出
#   step1   assa up; find btn77; leave id70 exactly as assa left it;
#           不点 id9（不填脚本列表）、不跑脚本（2026-10-20 用户要求：本脚本只拉游戏上线）
#   step2   已有 sa_8001 时读 game 进程内存 GAME@0x4630DF0==3 && WORLD@0x4630DD8==9
#           就当已上线, 跳过登录段; 否则 BM_CLICK btn77 -> 等"隐藏窗口"信号 ->
#           按父子关系认 sa_8001(同 runs) -> focus
#           (2026-11-14 用户要求: 上线判定只认 GAME/WORLD 内存值, 不看人物名/窗口标题)
#   step3   (login) WriteProcessMemory creds 72675960/72723032 + byte verify
#   step4   (login) combo84 选主机(usrinfo 的主机号) + WM_COMMAND notify
#   step4b  (login) combo85 选副机(usrinfo 的副机号; 0/空 = 用游戏默认)
#   step5   (login) refresh creds + checkbox81 (auto-login) checked
#   step6   wait in-game by mem signal GAME=3/WORLD=9 only, 300ms poll (同 runs, 240s)
#   step6b  after in-game: check 13 auto-fight / 14 fast-fight / 18 auto-KNPC
#   step8   asserts + full log
#   usage   本脚本在 <成品>\luna单开\ 下, 默认 -root = 上一级目录(成品目录), 整个 luna_net_all 搬到哪都能用;
#           也可带 -root <成品目录> 指定别的成品
#           (2026-11-04: luna_net 已删除, 只维护 all 版/msvcrt)
#   2026-10-20: 删掉 step7（原本直接双击列表跑 go_out/test_find/send_home 三个脚本）
#     与列表指纹校验 —— 本脚本只负责"拉游戏 + 登录上线"，跑脚本走 editer / 游戏内手动。
param([string]$root = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference = 'Stop'
# 2026-11-14: 本脚本放在 <成品>\luna单开\ 下, 默认 root = 上一级目录(成品目录), 不再写死绝对路径;
#   传相对路径时按 luna单开 目录解析, 保证整个 luna_net_all 搬到哪都能拉起来。
if (-not [IO.Path]::IsPathRooted($root)) { $root = Join-Path $PSScriptRoot $root }
$root = (Resolve-Path -LiteralPath $root).Path
Add-Type -Path (Join-Path $PSScriptRoot 'win_ffi.cs')
Add-Type -Path (Join-Path $PSScriptRoot 'read_console.cs')
$td = $PSScriptRoot
$logfile = Join-Path $td 'full_run_log.txt'
$iniPath = Join-Path $root 'lib\luna.ini'
$log = New-Object Text.StringBuilder

function Note([string]$m) {
    [void]$log.AppendLine((('[{0:HH:mm:ss}] ' -f (Get-Date)) + $m))
    try { Flush } catch { }   # 2026-11-02: 即时落盘, 卡住也能看到步骤
}
function Flush {
    [IO.File]::WriteAllText($logfile, $log.ToString(), (New-Object Text.UTF8Encoding $false))
}
function Die([string]$m) {
    Note ('FATAL ' + $m)
    Flush
    exit 1
}
function AscZ([string]$s) {
    return ,([Text.Encoding]::ASCII.GetBytes($s + [char]0))
}
function WpMem([uint32]$procId, [int64]$addr, [byte[]]$data) {
    $h = [W2]::OpenProcess(0x438, $false, $procId)
    if ($h -eq [IntPtr]::Zero) { return 'open_fail_' + [Runtime.InteropServices.Marshal]::GetLastWin32Error() }
    $wr = [uint32]0
    $ok = [W2]::WriteProcessMemory($h, [IntPtr]$addr, $data, [uint32]$data.Length, [ref]$wr)
    $err = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
    [void][W2]::CloseHandle($h)
    if (-not $ok) { return 'wr_fail_' + $err }
    return 'ok_' + $wr
}
function RdMem([uint32]$procId, [int64]$addr, [uint32]$len) {
    $h = [W2]::OpenProcess(0x438, $false, $procId)
    if ($h -eq [IntPtr]::Zero) { return $null }
    $buf = [byte[]]::new([int]$len)
    $rd = [uint32]0
    $ok = [W2]::ReadProcessMemory($h, [IntPtr]$addr, $buf, $len, [ref]$rd)
    [void][W2]::CloseHandle($h)
    if (-not $ok) { return $null }
    return ,$buf
}
function VerifyMem([uint32]$procId, [int64]$addr, [byte[]]$expect, [string]$tag) {
    $back = RdMem $procId $addr ([uint32]$expect.Length)
    if ($back -eq $null) { Die ($tag + ' readback null') }
    for ($i = 0; $i -lt $expect.Length; $i++) {
        if ($back[$i] -ne $expect[$i]) { Die ($tag + ' verify mismatch at index ' + $i) }
    }
    Note ($tag + ' verified')
}
function TopsOf([uint32]$procId) {
    $script:ePid = $procId
    $script:eTops = New-Object System.Collections.ArrayList
    $cb = [W2+EnumProc]{ param($hh, $ll)
        $tp = [uint32]0
        [void][W2]::GetWindowThreadProcessId($hh, [ref]$tp)
        if ($tp -eq $script:ePid) { [void]$script:eTops.Add($hh) }
        return $true
    }
    [void][W2]::EnumWindows($cb, [IntPtr]::Zero)
    return ,($script:eTops.ToArray())
}
function ChildrenOf([IntPtr]$win) {
    $script:eKids = New-Object System.Collections.ArrayList
    $cb = [W2+EnumProc]{ param($hh, $ll) [void]$script:eKids.Add($hh); return $true }
    [void][W2]::EnumChildWindows($win, $cb, [IntPtr]::Zero)
    return ,($script:eKids.ToArray())
}
# 列出某个父进程的子进程 pid —— 每个 luna.exe 拉起来的 8001 就是它的子进程,
# 一家归一家, 按父子关系认"本实例自己的游戏"(同 runs.ps1, 多开不认错)。
function ChildrenOfPid([uint32]$parentPid) {
    $snap = [W2]::CreateToolhelp32Snapshot([W2]::TH32CS_SNAPPROCESS, 0)
    if ($snap -eq [IntPtr]::Zero -or $snap -eq [IntPtr](-1)) { return ,@() }
    $pe = New-Object 'W2+PROCESSENTRY32'
    $pe.dwSize = [uint32][Runtime.InteropServices.Marshal]::SizeOf($pe)
    $out = @()
    if ([W2]::Process32First($snap, [ref]$pe)) {
        do {
            if ($pe.th32ParentProcessID -eq $parentPid) { $out += [uint32]$pe.th32ProcessID }
        } while ([W2]::Process32Next($snap, [ref]$pe))
    }
    [void][W2]::CloseHandle($snap)
    return ,$out
}
# 读按钮文字 —— btn77 的文字就是"初始化到哪一步了"的信号灯(同 runs):
#   启动石器 = assa 初始化完成;  隐藏窗口 = 8001 初始化完成
function GetBtnText([IntPtr]$h) {
    $sb = New-Object Text.StringBuilder 256
    [void][W2]::GetWindowTextA($h, $sb, 256)
    return $sb.ToString().Trim()
}
# luna 标题就绪判据 —— ★ 2026-12-08 实测(自己启动 luna.exe, 逐 100ms 记录所有窗口标题):
#   1) 初始化完成: 类名 ThunderRT6FormDC 的窗口, 标题 = "luna辅助"
#   2) 点「启动石器」拉起 sa_8001 后约 2.3 秒, **同一个窗口**标题变成 "AS8B7"
#   3) MainWindowHandle 指向的是 ThunderRT6Main, 标题恒为 "Assa8.0B7", 全程不变。
#      ★ 之前就是读了它、又用宽松匹配把 Assa8.0B7 当成 AS8B7 -> 0 秒误判就绪,
#        置主副机比真正时机早了 2.3 秒, 被 assa 初始化还原(这就是"还是早"的根因)。
#   => 判据: 类名 ThunderRT6FormDC 且标题**全等** "AS8B7"。不加变体、不做归一化模糊匹配。
function TtlReady([string]$s) { return ($s -ceq 'AS8B7') }
function FindCtrl([object[]]$kids, [int]$wantId, [string]$wantCls) {
    foreach ($h in $kids) {
        if ([W2]::GetDlgCtrlID($h) -ne $wantId) { continue }
        $cn = New-Object Text.StringBuilder 128
        [void][W2]::GetClassNameA($h, $cn, 128)
        if ($cn.ToString() -eq $wantCls) { return $h }
    }
    return [IntPtr]::Zero
}
function FindClass([uint32]$procId, [string]$cls) {
    $script:ePid = $procId
    $script:eCls = $cls
    $script:eHit = [IntPtr]::Zero
    $cb = [W2+EnumProc]{ param($hh, $ll)
        $tp = [uint32]0
        [void][W2]::GetWindowThreadProcessId($hh, [ref]$tp)
        if ($tp -eq $script:ePid) {
            $cn = New-Object Text.StringBuilder 128
            [void][W2]::GetClassNameA($hh, $cn, 128)
            if ($cn.ToString() -eq $script:eCls) { $script:eHit = $hh; return $false }
        }
        return $true
    }
    [void][W2]::EnumWindows($cb, [IntPtr]::Zero)
    return $script:eHit
}
function TitleOf([IntPtr]$win) {
    $tt = New-Object Text.StringBuilder 512
    [void][W2]::GetWindowTextA($win, $tt, 512)
    return $tt.ToString()
}
function BestTop([uint32]$procId) {
    $tops = TopsOf $procId
    $best = [IntPtr]::Zero
    $ba = -1
    foreach ($h in $tops) {
        $r = New-Object 'W2+RECT'
        [void][W2]::GetWindowRect($h, [ref]$r)
        $a = ($r.R - $r.L) * ($r.B - $r.T)
        if ($a -gt $ba) { $ba = $a; $best = $h }
    }
    return $best
}
function ShowFocus([IntPtr]$h) {
    if ([W2]::IsIconic($h)) { [void][W2]::ShowWindow($h, 9) }
    if (-not [W2]::IsWindowVisible($h)) { [void][W2]::ShowWindow($h, 5) }
    return [W2]::SetForegroundWindow($h)
}
function GetChk([IntPtr]$h) {
    return [W2]::SendMessage($h, 0x00F0, [IntPtr]::Zero, [IntPtr]::Zero).ToInt64()
}
function SetChk([IntPtr]$h, [int]$want, [string]$tag, [bool]$soft = $false) {
    # 2026-11-14 修: 原来发完 BM_CLICK 固定睡 700ms 就回读断言 —— assa(VB6) 主线程
    # 忙时(游戏刚起 1 秒/刚选完线路), 点击还压在消息队列里没被处理, 回读仍是旧值,
    # 直接 FATAL(当天实测: check 0 -> 0, 但点击随后其实生效了)。改为: 点一次 ->
    # 轮询等状态(最多 5 秒) -> 仍不对再补点一次(防 assa 程序化弹回) -> 共 10 秒
    # 还不到 want 才 Die。
    $s0 = GetChk $h
    if ($s0 -eq $want) {
        Note ($tag + ' check already ' + $s0)
        return
    }
    for ($try = 1; $try -le 2; $try++) {
        [void][W2]::PostMessage($h, 0x00F5, [IntPtr]::Zero, [IntPtr]::Zero)
        $sw = Get-Date
        while (((Get-Date) - $sw).TotalSeconds -lt 5) {
            Start-Sleep -Milliseconds 200
            if ((GetChk $h) -eq $want) {
                Note ($tag + ' check ' + $s0 + ' -> ' + $want + ' (第' + $try + '次点击, 用时 ' + [math]::Round(((Get-Date) - $sw).TotalSeconds, 1) + ' 秒)')
                return
            }
        }
        Note ($tag + ' 第 ' + $try + ' 次点击后 5 秒内状态=' + (GetChk $h) + ' (want=' + $want + '), 重试')
    }
    if ($soft) { Note ('[WARN] ' + $tag + ' 勾选没生效(chk=' + (GetChk $h) + ', want=' + $want + '), 游戏已上线, 继续') ; return }
    Die ($tag + ' check state wrong, want=' + $want)
}
# validate list order via LB_GETTEXTLEN fingerprint: LB_GETTEXT returns LB_ERR
# cross-process on this VB6 listbox, but the full length sequence proves the
# NTFS-alpha order (6 folders shown as [name] => len+2, then .lua/.txt files),
# giving exact name->index mapping.
# NOTE: adding/removing files in script\ root changes this -- update the array.
# 2026-10-10: new1.lua(8)->my_test01.lua(13), test_find.lua(13)->test_sets.lua(13)
# 2026-10-10 later: user added new1.lua(8)@12; send_home moved 14 -> 15. 20 items.
# NB: this PS SendMessage is ANSI => GBK byte lengths (Chinese-name file = 14,
#     while python SendMessageW would report 16-bit chars = 9). lbdump.py=chars.
function FingerprintList([IntPtr]$lbb) {
    $expected = @(8, 10, 10, 10, 5, 9, 9, 7, 10, 13, 13, 13, 8, 13, 12, 13, 13, 13, 13, 14)
    $cnt = [W2]::SendMessage($lbb, 0x018B, [IntPtr]::Zero, [IntPtr]::Zero).ToInt64()
    Note ('list count=' + $cnt + ' expected=' + $expected.Count)
    if ($cnt -ne $expected.Count) { Die ('list count mismatch got=' + $cnt) }
    $obs = @()
    for ($i = 0; $i -lt $cnt; $i++) {
        $ln = [W2]::SendMessage($lbb, 0x018A, [IntPtr]$i, [IntPtr]::Zero).ToInt64()
        $obs += [int]$ln
        [void]$log.AppendLine(('  item[' + $i + '] len=' + $ln))
    }
    $fpOk = $true
    for ($i = 0; $i -lt $cnt; $i++) { if ($obs[$i] -ne $expected[$i]) { $fpOk = $false } }
    if (-not $fpOk) { Die ('list order fingerprint mismatch: ' + ($obs -join ',')) }
    Note 'list fingerprint OK -> go_out=8 send_home=15 (test_find removed; new1.lua@12)'
    return @{'go_out.lua' = 8; 'send_home.lua' = 15}
}
function PostDblClick([IntPtr]$lbb, [int]$idx, [int]$ih) {
    $y = [int]($idx * $ih + [Math]::Floor($ih / 2))
    if ($y -lt 2) { $y = 2 }
    $pt = [IntPtr](($y -shl 16) -bor 10)
    [void][W2]::PostMessage($lbb, 0x0201, [IntPtr]1, $pt)   # WM_LBUTTONDOWN MK_LBUTTON (selects item)
    [void][W2]::PostMessage($lbb, 0x0202, [IntPtr]0, $pt)   # WM_LBUTTONUP
    [void][W2]::PostMessage($lbb, 0x0203, [IntPtr]1, $pt)   # WM_LBUTTONDBLCLK -> run
    [void][W2]::PostMessage($lbb, 0x0202, [IntPtr]0, $pt)   # WM_LBUTTONUP
}
function WaitCon([uint32]$procId, [string]$needle, [int]$sec) {
    $n = 0
    while ($n -lt $sec) {
        $t = [ConRd]::ReadAll($procId)
        if ($t -ne $null -and $t.Contains($needle)) { return $true }
        Start-Sleep -Seconds 2
        $n = $n + 2
    }
    return $false
}

Note '==== full_run v3 start ===='

# step0: 2026-11-04 user rule -- the ini belongs to the user, NEVER overwrite it.
#        52/53/70 are applied by the loader only AFTER a successful login.
Note 'step0 ini left untouched (47/48/69/70 by ini, 52/53 after login)'

# step0b: 账号信息 —— 来自本脚本同目录(luna单开)下的 usrinfo.txt (随 luna_net_all 走, 用户自己改)
#   格式: 每行 键=值, # 开头是注释; 中文键/英文键都认
#   账号/密码 必填; 主机 缺省 15; 副机 0/空 = 用游戏默认线路
$uinfoPath = Join-Path $PSScriptRoot 'usrinfo.txt'
if (-not (Test-Path $uinfoPath)) {
    $tpl = @(
        '# usrinfo.txt —— 拉游戏用的账号/线路, 改这里就行, 不用动脚本',
        '# 每行一项: 键=值; 以 # 开头的行是注释; 保存后双击 一键拉游戏.bat 生效',
        '',
        '# 账号 / 密码 (必填)',
        '账号=',
        '密码=',
        '',
        '# 主机 = 登录界面"主机"(线组)编号, 例如 15',
        '主机=15',
        '# 副机 = 该主机下的线路编号; 0 或留空 = 不指定, 用游戏默认',
        '副机=0'
    )
    [IO.File]::WriteAllLines($uinfoPath, $tpl, (New-Object Text.UTF8Encoding $true))
    Die ('step0b 已生成模板 ' + $uinfoPath + ' —— 填好 账号/密码 后再双击拉游戏')
}
$uinfo = @{}
foreach ($ln in [IO.File]::ReadAllLines($uinfoPath, [Text.Encoding]::UTF8)) {
    $s = $ln.Trim()
    if ($s -eq '' -or $s.StartsWith('#')) { continue }
    $eq = $s.IndexOf('=')
    if ($eq -lt 1) { continue }
    $uinfo[$s.Substring(0, $eq).Trim()] = $s.Substring($eq + 1).Trim()
}
function UGet([string[]]$keys) {
    foreach ($k in $keys) { if ($uinfo.ContainsKey($k)) { return $uinfo[$k] } }
    return ''
}
$acct = UGet @('账号', '帐号', 'acc', 'account')
$pw = UGet @('密码', 'pwd', 'password')
$hostNum = UGet @('主机', 'host')
$subNum = UGet @('副机', 'subhost', 'sub')
# 兜底: usrinfo 里账密留空(例如打包用的空模板)时, 回退读旧的 cred.txt(前两行 = 账号/密码)
if ($acct -eq '' -or $pw -eq '') {
    foreach ($cp in @((Join-Path $PSScriptRoot 'cred.txt'), (Join-Path $env:TEMP 'opencode\cred.txt'), 'E:\opencode备份\cred.txt')) {
        if (-not (Test-Path $cp)) { continue }
        $c = @([IO.File]::ReadAllLines($cp) | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' -and -not $_.StartsWith('#') })
        if ($c.Count -ge 2) { $acct = $c[0]; $pw = $c[1]; Note ('step0b usrinfo 账密为空, 回退 ' + $cp); break }
    }
}
if ($acct -eq '' -or $pw -eq '') { Die ('step0b ' + $uinfoPath + ' 里 账号/密码 不能为空') }
if ($hostNum -eq '') { $hostNum = '15' }
Note ('step0b usrinfo loaded: 账号长度=' + $acct.Length + ' 主机=' + $hostNum + ' 副机=' + $subNum)

# step1: assa up + controls + lua switch + list map
# luna.exe == the old assa.exe (renamed); it hosts the assa main window
# and gets luna_loader.dll injected through the import table.
# ★ 同 runs: 不再固定睡 6 秒 —— 300ms 一轮轮询控件 + 等 btn77 文字信号灯
#   "启动石器"(assa 初始化完成)。机器快就早点走, 机器慢也不会点早。
# ★ 2026-11-14 修: 崩溃/异常退出会留下"句柄数=0 的僵尸 luna"(卡在终止中, 连
#   NtTerminateProcess 都返回 0xC000010A STATUS_PROCESS_IS_TERMINATING, 只能重启清除)。
#   Get-Process luna 会把它们也列出来, Select -First 1 一旦挑到僵尸, 就误判"assa 已在运行",
#   于是不再启动新的 luna, 后面等 btn77 必然超时 -> 表现为"拉不起游戏 / assa 不出现"。
#   对策: ①只认 HandleCount > 0 的活进程; ②自己拉起来的那个用 -PassThru 拿 PID, 不回按名字查;
#         ③发现僵尸只记日志提示, 不参与任何判断。
$zombies = @(Get-Process luna -ErrorAction SilentlyContinue | Where-Object { $_.HandleCount -eq 0 })
if ($zombies.Count -gt 0) {
    Note ('step1 发现 ' + $zombies.Count + ' 个僵尸 luna(句柄=0, 需重启清除), 已忽略: ' + (($zombies | ForEach-Object { $_.Id }) -join ','))
}
$alive = @(Get-Process luna -ErrorAction SilentlyContinue | Where-Object { $_.HandleCount -gt 0 })
$ap = $null
if ($alive.Count -gt 0) { $ap = $alive[0] }
if (-not $ap) {
    $sp = Start-Process (Join-Path $root 'luna.exe') -WorkingDirectory $root -PassThru
    Note ('step1 assa launched pid=' + $sp.Id)
    # 等它真正把窗口建出来, 同时确认它不是僵尸
    $n0 = 0
    while ($n0 -lt 40) {
        $ap = Get-Process -Id $sp.Id -ErrorAction SilentlyContinue
        if ($ap -and $ap.HandleCount -gt 0) { break }
        Start-Sleep -Milliseconds 250; $n0 = $n0 + 1
    }
} else {
    Note 'step1 assa already running'
}
if (-not $ap -or $ap.HandleCount -eq 0) { Die 'step1 assa failed to start' }
$assaPid = [uint32]$ap.Id
Note ('step1 assa pid=' + $assaPid)

$btn77 = [IntPtr]::Zero
$chk9 = [IntPtr]::Zero
$chk70 = [IntPtr]::Zero
$chk13 = [IntPtr]::Zero
$chk14 = [IntPtr]::Zero
$chk18 = [IntPtr]::Zero
$chk81 = [IntPtr]::Zero
$lb106 = [IntPtr]::Zero
$btnText = ''; $n = 0; $sw = Get-Date
while ($n -lt 750) {                       # 最长 90 秒, 120ms 一轮(原来 300ms, 白等最多 0.3 秒)
    if (-not (Get-Process -Id $assaPid -ErrorAction SilentlyContinue)) { Die 'step1 luna.exe 没起来' }
    $aTops = TopsOf $assaPid
    foreach ($t in $aTops) {
        $kids = ChildrenOf $t
        if ($btn77 -eq [IntPtr]::Zero) { $btn77 = FindCtrl $kids 77 'ThunderRT6CommandButton' }
        if ($chk9 -eq [IntPtr]::Zero) { $chk9 = FindCtrl $kids 9 'ThunderRT6CheckBox' }
        if ($chk70 -eq [IntPtr]::Zero) { $chk70 = FindCtrl $kids 70 'ThunderRT6CheckBox' }
        if ($chk13 -eq [IntPtr]::Zero) { $chk13 = FindCtrl $kids 13 'ThunderRT6CheckBox' }
        if ($chk14 -eq [IntPtr]::Zero) { $chk14 = FindCtrl $kids 14 'ThunderRT6CheckBox' }
        if ($chk18 -eq [IntPtr]::Zero) { $chk18 = FindCtrl $kids 18 'ThunderRT6CheckBox' }
        if ($chk81 -eq [IntPtr]::Zero) { $chk81 = FindCtrl $kids 81 'ThunderRT6CheckBox' }
        if ($lb106 -eq [IntPtr]::Zero) { $lb106 = FindCtrl $kids 106 'ThunderRT6ListBox' }
    }
    if ($btn77 -ne [IntPtr]::Zero) {
        $btnText = GetBtnText $btn77
        # 启动石器=初始化完; 隐藏窗口=游戏已拉起(assa 原本就在跑的场景)
        if ($btnText -like '*启动石器*' -or $btnText -like '*隐藏窗口*') { break }
    }
    Start-Sleep -Milliseconds 120; $n = $n + 1
}
if ($btn77 -eq [IntPtr]::Zero) { Die 'step1 btn77 not found' }
if ($chk9 -eq [IntPtr]::Zero) { Die 'step1 lua switch id9 not found' }
if ($chk70 -eq [IntPtr]::Zero) { Die 'step1 auto-script id70 not found' }
if ($lb106 -eq [IntPtr]::Zero) { Die 'step1 script list id106 not found' }
if ($btnText -notlike '*启动石器*' -and $btnText -notlike '*隐藏窗口*') {
    Die ('step1 btn77 没变成 启动石器 (当前="' + $btnText + '")')
}
Note ('step1 btn77 = "' + $btnText + '" (初始化完成, 用时 ' + [math]::Round(((Get-Date) - $sw).TotalSeconds, 1) + ' 秒)')
Note 'step1 controls found: btn77 id9 id70 id13 id14 id18 id81 lb106'

# id70: leave exactly as assa left it; loader owns it after login
Note ('step1 auto-script id70 = ' + (GetChk $chk70) + ' (left untouched)')

# id9 lua switch: this script ONLY launches the game and logs in.
#   -> never run any script here -> do NOT click id9 (no list population),
#      do NOT validate the list fingerprint (scripts are added/removed freely).
#   (old code clicked id9 and required the list item count + fingerprint to match,
#    so adding/removing one script made it FATAL-exit.)
Note 'step1: launch+login only -- no lua switch id9, no script list, no script run'
$items = @{}
$idxGo = -1; $idxTf = -1; $idxSh = -1
$itemH = 14

# ★ 2026-12-08: 不再对 assa 调 SetForegroundWindow —— 拉游戏这一刻 assa 主线程正忙,
#   这个调用会阻塞近 1 秒(实测 step1 那条 07→08 的空白就是它), 而账密是写内存,
#   完全不需要 assa 在前台。只在 assa 被最小化时 ShowWindow 恢复(不抢前台、不阻塞)。
$assaMain = BestTop $assaPid
$wasIconic = $false
if ($assaMain -ne [IntPtr]::Zero -and [W2]::IsIconic($assaMain)) {
    [void][W2]::ShowWindow($assaMain, 9)
    $wasIconic = $true
}
Note ('step1 assa 不抢前台(最小化恢复=' + $wasIconic + ')')

# step2: in-game check, else activate game
# ★ 同 runs: game pid 一律按**父子关系**认(本 luna 名下的 sa_8001 子进程),
#   不再 Get-Process sa_8001 摸第一个 —— 多开时那是别人家的游戏。
$skipLogin = $false
$gpChild = $null
foreach ($c in (ChildrenOfPid $assaPid)) {
    $cp = Get-Process -Id $c -ErrorAction SilentlyContinue
    if ($cp -and $cp.ProcessName -eq 'sa_8001') { $gpChild = $cp; break }
}
if ($gpChild) {
    # ★ 上线判定只认内存信号: 0x4630DF0=GAME(3) && 0x4630DD8=WORLD(9) (同 step6/runs),
    #   2026-11-14 用户要求: 不看人物名、不看窗口标题
    $g2 = RdMem ([uint32]$gpChild.Id) 0x4630DF0 1
    $w2 = RdMem ([uint32]$gpChild.Id) 0x4630DD8 1
    if ($g2 -ne $null -and $w2 -ne $null) {
        Note ('step2 exist game pid=' + $gpChild.Id + ' GAME=' + $g2[0] + ' WORLD=' + $w2[0])
        if ($g2[0] -eq 3 -and $w2[0] -eq 9) { $skipLogin = $true }
    } else {
        Note ('step2 exist game pid=' + $gpChild.Id + ' 内存读不到(可能还在加载), 按未上线处理')
    }
}
if ($skipLogin) {
    $gamePid = [uint32]$gpChild.Id
    Note ('step2 already in game, skip login segment, pid=' + $gamePid)
} else {
    # ★ 本家还没拉过游戏才点 btn77 —— 已有游戏(比如停在登录页)再点会双开
    if (-not $gpChild) {
        $pm = [W2]::PostMessage($btn77, 0x00F5, [IntPtr]::Zero, [IntPtr]::Zero)
        Note ('step2 btn77 BM_CLICK posted=' + $pm)
    } else {
        Note ('step2 本家游戏已在(pid=' + $gpChild.Id + '), 不重点 btn77, 直接走登录')
    }
    # ★ 2026-12-08 三次改(按用户要求简化): 这里只判一件事 —— **8001 的窗口初始化完成没有**。
    #   完成 = 进程在 + 主窗口句柄已出(MainWindowHandle != 0) + 窗口已可见。
    #   一完成就立刻往下走写账密, 中间不插任何"等按钮文字 / 对焦 / 等内存"的等待。
    #   btn77="隐藏窗口" 只留作最后兜底(正常永远用不到, 防某版客户端探不到主窗口时卡死)。
    $gamePid2 = $null; $btnText2 = ''; $n = 0; $sw = Get-Date
    $stone = [IntPtr]::Zero; $pidAt = $null; $winAt = $null; $btnAt = $null
    while ($n -lt 3000) {                   # 最长 180 秒, 60ms 一轮
        if ($gamePid2 -eq $null) {
            foreach ($c in (ChildrenOfPid $assaPid)) {
                $cp = Get-Process -Id $c -ErrorAction SilentlyContinue
                if ($cp -and $cp.ProcessName -eq 'sa_8001') { $gamePid2 = [uint32]$c; $pidAt = Get-Date; break }
            }
        }
        if ($gamePid2 -ne $null) {
            $gpNow = Get-Process -Id $gamePid2 -ErrorAction SilentlyContinue
            $hw = [IntPtr]::Zero
            if ($gpNow) { $hw = $gpNow.MainWindowHandle }
            # 极少数情况(窗口无标题/被 owner 挂住)MainWindowHandle 拿不到, 就退一步:
            # 直接把该进程的顶层窗口里第一个"已可见"的当作游戏窗口(同样不看类名)
            if ($hw -eq [IntPtr]::Zero) {
                foreach ($t in (TopsOf $gamePid2)) {
                    if ([W2]::IsWindowVisible($t)) { $hw = $t; break }
                }
            }
            if ($hw -ne [IntPtr]::Zero -and [W2]::IsWindowVisible($hw)) {
                $stone = $hw
                $winAt = Get-Date
                break
            }
        }
        $btnText2 = GetBtnText $btn77
        if ($btnText2 -like '*隐藏窗口*') { $btnAt = Get-Date; break }
        Start-Sleep -Milliseconds 60; $n = $n + 1
    }
    if ($gamePid2 -eq $null) { Die ('step2 luna(pid=' + $assaPid + ') 没拉起自己的 sa_8001') }
    $gamePid = $gamePid2
    if ($winAt) {
        Note ('step2 8001 窗口初始化完成 -> 立即写账密 (用时 ' + [math]::Round(((Get-Date) - $sw).TotalSeconds, 2) + ' 秒)')
    } else {
        if ($btnText2 -notlike '*隐藏窗口*') { Die ('step2 btn77 没变成 隐藏窗口 (当前="' + $btnText2 + '")') }
        Note ('step2 btn77 = "隐藏窗口" (兜底路径, 用时 ' + [math]::Round(((Get-Date) - $sw).TotalSeconds, 2) + ' 秒)')
    }
    $tp = -1; $tw = -1; $tb = -1
    if ($pidAt) { $tp = [math]::Round(($pidAt - $sw).TotalSeconds, 2) }
    if ($winAt) { $tw = [math]::Round(($winAt - $sw).TotalSeconds, 2) }
    if ($btnAt) { $tb = [math]::Round(($btnAt - $sw).TotalSeconds, 2) }
    Note ('step2 时序(秒): 8001进程=' + $tp + ' 窗口可见=' + $tw + ' btn77隐藏窗口=' + $tb)
    Note ('step2 按父子关系认出 game pid=' + $gamePid + '  (父 luna pid=' + $assaPid + ')')

    # ★ 2026-12-08 二次修: 删掉这里原来"最多再等 3 秒找游戏窗口"的兜底循环。
    #   账密是写内存, 不靠键盘输入, 对焦只是为了窗口前置好看, 不值得让输账密等它。
    #   句柄上面已抓到就直接前置; 抓不到就跳过, 一点不耽误后面的 step3。
    if ($stone -eq [IntPtr]::Zero) {
        $gpEnd = Get-Process -Id $gamePid -ErrorAction SilentlyContinue
        if ($gpEnd) { $stone = $gpEnd.MainWindowHandle }
    }

    # step3: creds
    $addrAcc = [int64]72675960
    $addrPwd = [int64]72723032
    $accB = AscZ $acct
    $pwB = AscZ $pw
    # ★ 2026-12-08: 窗口刚可见时账密缓冲区可能还没分配; 先探测可读(最多 2 秒),
    #   避免抢跑写成 wr_fail 直接 FATAL
    $n = 0
    while ($n -lt 20 -and (RdMem $gamePid $addrAcc 1) -eq $null) {
        Start-Sleep -Milliseconds 100; $n = $n + 1
    }
    if ($n -gt 0) { Note ('step3 等账密缓冲区就绪 ' + ($n * 100) + 'ms') }
    Note ('step3 addr_acc=' + $addrAcc + ' addr_pwd=' + $addrPwd)
    Note ('step3 w_acc ' + (WpMem $gamePid $addrAcc $accB))
    Note ('step3 w_pwd ' + (WpMem $gamePid $addrPwd $pwB))
    VerifyMem $gamePid $addrAcc $accB 'step3_acc'
    VerifyMem $gamePid $addrPwd $pwB 'step3_pwd'
    # ★ 2026-12-08: 窗口前置从"写账密前"挪到"上线后"(step6), 见那边注释。
    #   这里刚起客户端还在初始化, SetForegroundWindow 有可能被阻塞近 1 秒, 会白拖慢登录。

    # ---- step3b: 等 luna 主界面标题从 "luna辅助" 变成 "AS8B7" ----
    # ★ 2026-12-08 定案(实测): 判据见上面 TtlReady 注释。
    #   遍历 luna 全部顶层窗口, 找类名 ThunderRT6FormDC 的那个, 标题全等 AS8B7 才算就绪。
    #   (MainWindowHandle 指向恒为 Assa8.0B7 的 ThunderRT6Main, 不能再用)
    #   就绪后延迟 0.3 秒, 再置主副机/人物, 再勾自动登录。60ms 轮询, 15 秒兜底。
    $swBt = Get-Date; $ttl = ''; $first = ''; $ttlOk = $false
    while (((Get-Date) - $swBt).TotalMilliseconds -lt 15000) {
        foreach ($h in (TopsOf $assaPid)) {
            $cn = New-Object Text.StringBuilder 128
            [void][W2]::GetClassNameA($h, $cn, 128)
            if ($cn.ToString() -ne 'ThunderRT6FormDC') { continue }
            $x = GetBtnText $h
            if ($x -eq '') { continue }
            if ($first -eq '') { $first = $x }
            $ttl = $x
            if (TtlReady $x) { $ttlOk = $true; break }
        }
        if ($ttlOk) { break }
        Start-Sleep -Milliseconds 60
    }
    if ($ttlOk) { Start-Sleep -Milliseconds 300 }
    Note ('step3b luna 标题 "' + $first + '" -> "' + $ttl + '" 就绪=' + $ttlOk + ', 等待 ' + [math]::Round(((Get-Date) - $swBt).TotalSeconds, 2) + ' 秒, 就绪后延迟 0.3 秒')
    if (-not $ttlOk) { Note ('step3b [WARN] 15 秒内标题没变成 AS8B7(当前="' + $ttl + '"), 后面控件操作可能被 assa 还原') }

    # step4: combo84 选登录主机 (主机号来自 usrinfo.txt; 先按条目文字匹配, 匹配不到退回序号)
    $wantHost = 0
    if (-not [int]::TryParse($hostNum, [ref]$wantHost) -or $wantHost -le 0) {
        $wantHost = 15
        Note ('step4 usrinfo 主机号无效("' + $hostNum + '"), 用缺省 15')
    }
    $combo84 = [IntPtr]::Zero
    $aTops = TopsOf $assaPid
    foreach ($t in $aTops) {
        $kids = ChildrenOf $t
        $c = FindCtrl $kids 84 'ThunderRT6ComboBox'
        if ($c -ne [IntPtr]::Zero) { $combo84 = $c; break }
    }
    if ($combo84 -eq [IntPtr]::Zero) { Die 'step4 combo84 not found' }
    $target84 = $combo84
    $cnt84 = [W2]::SendMessage($target84, 0x0146, [IntPtr]::Zero, [IntPtr]::Zero).ToInt64()
    if ($cnt84 -lt 3) {
        $inners = ChildrenOf $combo84
        foreach ($ih2 in $inners) {
            $ic = [W2]::SendMessage($ih2, 0x0146, [IntPtr]::Zero, [IntPtr]::Zero).ToInt64()
            if ($ic -ge 3) { $target84 = $ih2; $cnt84 = $ic; break }
        }
    }
    if ($cnt84 -lt 3) { Die ('step4 combo84 count too small=' + $cnt84) }
    $sel = -1
    for ($i84 = 0; $i84 -lt $cnt84; $i84++) {
        $sb84 = New-Object Text.StringBuilder 256
        [void][W2]::SendMessageTxt($target84, 0x0148, $i84, $sb84)   # CB_GETLBTEXT
        $t84 = $sb84.ToString()
        Note ('step4 item[' + $i84 + ']=' + $t84)
        if ($t84 -match ('(^|\D)' + $wantHost + '(\D|$)')) { $sel = $i84 }
    }
    if ($sel -lt 0) {
        $sel = $wantHost - 1
        Note ('step4 条目里没有 ' + $wantHost + ', 退回序号 ' + $sel)
    }
    if ($sel -ge $cnt84) { $sel = $cnt84 - 1 }
    Note ('step4 select index=' + $sel + ' (host ' + $wantHost + ') of ' + $cnt84)
    $selR = [W2]::SendMessage($target84, 0x014E, [IntPtr]$sel, [IntPtr]::Zero).ToInt64()
    $par84 = [W2]::GetParent($combo84)
    $n1 = [W2]::PostMessage($par84, 0x0111, [IntPtr](84 + 65536), $combo84)
    $n2 = [W2]::PostMessage($par84, 0x0111, [IntPtr](84 + 524288), $combo84)
    Start-Sleep -Milliseconds 400
    $cur84 = [W2]::SendMessage($target84, 0x0147, [IntPtr]::Zero, [IntPtr]::Zero).ToInt64()
    Note ('step4 count=' + $cnt84 + ' set=' + $selR + ' notify_sel=' + $n1 + ' notify_close=' + $n2 + ' cur=' + $cur84)
    if ($selR -ne $sel) { Die 'step4 CB_SETCURSEL failed' }

    # step4b: 副机 (combo85, 随主机重填) —— usrinfo 里 副机>0 才指定; 找不到只记日志, 不中断
    $subHost = 0
    if (-not [int]::TryParse($subNum, [ref]$subHost)) { $subHost = 0 }
    if ($subHost -le 0) {
        Note 'step4b 副机 未指定(0/空), 用游戏默认线路'
    } else {
        # assa 改主机后会重填 85 列表, 首次找不到就等一下再找(最多 6 秒)
        $combo85 = [IntPtr]::Zero
        $n85 = 0
        while ($combo85 -eq [IntPtr]::Zero -and $n85 -lt 20) {
            foreach ($t in $aTops) {
                $kids = ChildrenOf $t
                $c = FindCtrl $kids 85 'ThunderRT6ComboBox'
                if ($c -ne [IntPtr]::Zero) { $combo85 = $c; break }
            }
            if ($combo85 -eq [IntPtr]::Zero) { Start-Sleep -Milliseconds 300; $n85 = $n85 + 1 }
        }
        if ($combo85 -eq [IntPtr]::Zero) {
            Note 'step4b 副机 combo85 没找到, 跳过(用游戏默认线路)'
        } else {
            $target85 = $combo85
            $cnt85 = [W2]::SendMessage($target85, 0x0146, [IntPtr]::Zero, [IntPtr]::Zero).ToInt64()
            if ($cnt85 -lt 1) {
                foreach ($ih3 in (ChildrenOf $combo85)) {
                    $ic3 = [W2]::SendMessage($ih3, 0x0146, [IntPtr]::Zero, [IntPtr]::Zero).ToInt64()
                    if ($ic3 -ge 1) { $target85 = $ih3; $cnt85 = $ic3; break }
                }
            }
            $sel85 = -1
            for ($i85 = 0; $i85 -lt $cnt85; $i85++) {
                $sb85 = New-Object Text.StringBuilder 256
                [void][W2]::SendMessageTxt($target85, 0x0148, $i85, $sb85)   # CB_GETLBTEXT
                $t85 = $sb85.ToString()
                Note ('step4b item[' + $i85 + ']=' + $t85)
                if ($t85 -match ('(^|\D)' + $subHost + '(\D|$)')) { $sel85 = $i85 }
            }
            if ($sel85 -lt 0 -and $subHost -le $cnt85) {
                $sel85 = $subHost - 1
                Note ('step4b 条目里没有 ' + $subHost + ', 退回序号 ' + $sel85)
            }
            if ($sel85 -ge 0) {
                $r85 = [W2]::SendMessage($target85, 0x014E, [IntPtr]$sel85, [IntPtr]::Zero).ToInt64()
                $par85 = [W2]::GetParent($combo85)
                [void][W2]::PostMessage($par85, 0x0111, [IntPtr](85 + 65536), $combo85)
                [void][W2]::PostMessage($par85, 0x0111, [IntPtr](85 + 524288), $combo85)
                Note ('step4b 副机=' + $subHost + ' -> index ' + $sel85 + ' set=' + $r85 + ' of ' + $cnt85)
            } else {
                Note ('step4b 副机=' + $subHost + ' 在列表里没匹配项(共 ' + $cnt85 + ' 条), 跳过')
            }
        }
    }

    # step5: refresh creds + check81 (auto-login)
    Note ('step5 w_acc2 ' + (WpMem $gamePid $addrAcc $accB))
    Note ('step5 w_pwd2 ' + (WpMem $gamePid $addrPwd $pwB))
    VerifyMem $gamePid $addrAcc $accB 'step5_acc'
    VerifyMem $gamePid $addrPwd $pwB 'step5_pwd'
    if ($chk81 -eq [IntPtr]::Zero) { Die 'step5 checkbox81 not found' }
    # 标题就绪已经在 step3b 等过了(一次等够, assa 界面所有操作都在它之后), 这里直接勾
    SetChk $chk81 1 'auto-login id81'
    # 兜底: 若 assa 在标题刚变那一下还有一次内部重置, 这里盯 1.5 秒, 被弹回就再勾一次
    for ($r = 1; $r -le 3; $r++) {
        Start-Sleep -Milliseconds 500
        if ((GetChk $chk81) -eq 1) { break }
        Note ('step5 复查发现 id81 被弹回 0 (第' + $r + '次), 重新勾')
        SetChk $chk81 1 'auto-login id81(补)'
    }
    Note ('step5 勾完复查 id81=' + (GetChk $chk81))
}

# step6: wait in-game —— 同 runs: 只认内存信号 GAME=3 & WORLD=9, 300ms 一轮(最快),
#   不再拿窗口标题当判据(标题会晚/会变, 内存是权威)。
#   0x4630DF0=GAME(3) && 0x4630DD8=WORLD(9) => 游戏平时 (来源 script\mod\utils.lua GAME()/WORLD())
Note ('step6 waiting in-game: mem GAME@0x4630DF0==3/WORLD@0x4630DD8==9 (300ms 一轮, 最长 240 秒)')
$n = 0
$entered = $false
$sw = Get-Date
while ($n -lt 800) {
    $g = RdMem $gamePid 0x4630DF0 1
    $w = RdMem $gamePid 0x4630DD8 1
    if ($g -ne $null -and $w -ne $null -and $g[0] -eq 3 -and $w[0] -eq 9) {
        $entered = $true
        Note ('step6 in-game by mem: GAME=3 WORLD=9 (用时 ' + [math]::Round(((Get-Date) - $sw).TotalSeconds, 1) + ' 秒)')
        break
    }
    Start-Sleep -Milliseconds 300
    $n = $n + 1
}
if (-not $entered) { Die 'step6 240 秒没进游戏(GAME/WORLD 一直不是 3/9)' }
Note 'step6 in game'

# ★ 2026-12-08: 窗口前置挪到这里 —— 登录全过程都不碰 SetForegroundWindow,
#   免得它在客户端初始化时阻塞、把写账密/选线路往后拖; 上线后再前置, 用户看到的终态不变。
$gpFin = Get-Process -Id $gamePid -ErrorAction SilentlyContinue
if ($gpFin -and $gpFin.MainWindowHandle -ne 0) {
    Note ('step6 game focus=' + (ShowFocus $gpFin.MainWindowHandle))
} else { Note 'step6 游戏窗口句柄没拿到, 跳过前置' }

# step6b: after in-game check battle trio (13 auto-fight / 14 fast-fight / 18 auto-KNPC)
# 2026-11-14 修: 进游戏后 assa 会重建游戏面板, 登录前抓的 13/14/18 句柄可能已失效
# (实测 PostMessage 到旧句柄不报错但 chk 永远 0 -> 误判 FATAL)。这里重新枚举取新句柄;
# 仍然勾不上只告警不中断 —— 游戏已经上线, 不能因为一个勾选框把整次拉起判失败。
# ★ 2026-12-08: 这里原来是固定 Start-Sleep -Seconds 2 等 assa 重建游戏面板。
#   实测多数情况下面板根本不重建(日志里没有"句柄重建"字样), 纯白等 2 秒。
#   改成轮询: 每 100ms 看 id13 的父窗口有没有换人, 换了立刻走; 最多等 800ms。
$oldPar13 = [IntPtr]::Zero
if ($chk13 -ne [IntPtr]::Zero) { $oldPar13 = [W2]::GetParent($chk13) }
$n6 = 0
while ($n6 -lt 8) {
    $nowPar = [IntPtr]::Zero
    if ($chk13 -ne [IntPtr]::Zero) { $nowPar = [W2]::GetParent($chk13) }
    if ($nowPar -ne [IntPtr]::Zero -and $nowPar -ne $oldPar13) {
        Note ('step6b assa 面板已重建 (' + ($n6 * 100) + 'ms 后), 重新取句柄')
        break
    }
    Start-Sleep -Milliseconds 100; $n6 = $n6 + 1
}
$fresh = @{}
foreach ($t in (TopsOf $assaPid)) {
    foreach ($h in (ChildrenOf $t)) {
        $cid = [W2]::GetDlgCtrlID($h)
        if ($cid -eq 13 -or $cid -eq 14 -or $cid -eq 18) {
            if (-not $fresh.ContainsKey($cid)) { $fresh[$cid] = $h }
        }
    }
}
if ($fresh.ContainsKey(13)) { if ($fresh[13] -ne $chk13) { Note ('step6b id13 句柄重建 ' + $chk13 + ' -> ' + $fresh[13]) }; $chk13 = $fresh[13] }
if ($fresh.ContainsKey(14)) { if ($fresh[14] -ne $chk14) { Note ('step6b id14 句柄重建 ' + $chk14 + ' -> ' + $fresh[14]) }; $chk14 = $fresh[14] }
if ($fresh.ContainsKey(18)) { if ($fresh[18] -ne $chk18) { Note ('step6b id18 句柄重建 ' + $chk18 + ' -> ' + $fresh[18]) }; $chk18 = $fresh[18] }
foreach ($pair in @(@(13, $chk13, 'auto-fight id13'), @(14, $chk14, 'fast-fight id14'), @(18, $chk18, 'auto-KNPC id18'))) {
    if ($pair[1] -eq [IntPtr]::Zero) { Note ('[WARN] step6b ' + $pair[2] + ' 控件没找到, 跳过'); continue }
    SetChk $pair[1] 1 $pair[2] $true
}

# step7 removed (2026-10-20 user request): this script only launches the game
#   and logs in. It no longer double-clicks the list to run go_out / test_find /
#   send_home. Run scripts from editer (luna_ctl run) or manually in game.

# step8: asserts + log
$fin70 = GetChk $chk70
$fin9 = GetChk $chk9
Note ('step8 asserts: auto-script id70=' + $fin70 + ' (ini-driven, no login gate), lua id9=' + $fin9 + ' (must be 0: not clicked, list not populated)')
Note 'step8 ini enabled left untouched whole run'
[void]$log.AppendLine('==== full_run v3 done ====')
Flush
