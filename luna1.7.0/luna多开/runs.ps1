# -*- coding: utf-8 -*-
# runs.ps1 —— 多开: 就是把单开(full_run.ps1)那套流程跑 N 遍。
#
# 跟单开 full_run.ps1 完全一个路子(step0~step6 逐字对应), 唯二的区别:
#   1) 循环 N 次, 每次换一个号(账号表 accounts.txt, 一行一个号: 账号,密码[,主机84,副机85])
#   2) 进游戏后多勾那 7 个框(24,22,15,14,18,38,82), 然后停 1 秒再上下一个号
#
# ★ 全程不靠"睡几秒"猜时机, 三个信号灯(300ms 一轮, 到了就马上走下一步):
#     启动石器  btn77 文字   => assa 初始化完, 马上点它
#     隐藏窗口  btn77 文字   => 8001 初始化完, 马上输账密
#     GAME=3 & WORLD=9       => 人物进游戏, 马上勾那串多选
#   每步另外记"用时 x 秒", 一眼看出哪一步在等。
#
# 全程只做两件"写": 写账号密码内存(登录必需, 单开同款)+ 点控件。**不碰任何 ini**。
#
# 用法:
#   powershell -NoProfile -ExecutionPolicy Bypass -File runs.ps1
#     -> ★ 账号表里有几个号就开几个(默认, 不用记参数)
#   powershell -NoProfile -ExecutionPolicy Bypass -File runs.ps1 -Count 3
#     -> 只开前 3 个(显式给了 -Count 就以它为准)
#
# 账号表 accounts.txt(和本文件同目录), 一行一个号:
#     账号,密码[,主机84,副机85]     ← 后两列可省, 都是 0 基序号
param(
    # 要开几个号。0 = 跟着账号表走(表里有几个就开几个); 传正数则以此为准
    [int]$Count = 0,
    [int]$Delay = 1,
    # ★ 崩溃监控: 所有号开完后继续盯着, luna 或 sa_8001 挂了**自动重开**(整套流程重跑)
    #   不加 -Watch = 开完就退出(原行为)
    [switch]$Watch,        # 开完之后进入监控
    [int]$WatchSec  = 0,   # 几秒查一轮。0 = **自动**: 盯几个号就几秒(1 秒/号), 最多 50 秒
    [int]$WatchHits = 0,   # 连续判死几轮才真重开。0 = **自动**: 防抖窗口约 15 秒, 轮变长就减轮
    # ★ 公开版: 这两个不写死路径了
    #   $Root     = luna.exe 所在的文件夹;留空 -> 自动找(见下面"路径解析")
    #   $Accounts = 账号表路径;留空 -> 用本目录下的 accounts.txt
    [string]$Root     = '',
    [string]$Accounts = ''
)
$ErrorActionPreference = 'Stop'
# ★ 脚本所在目录。`powershell -File` 时 $PSScriptRoot 一定有值;
#   万一被别的调用方式加载导致它为空, 退回当前目录 —— 免得 Join-Path 收到空串直接炸。
$scriptDir = $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($scriptDir)) { $scriptDir = (Get-Location).Path }
Add-Type -Path (Join-Path $scriptDir 'win_ffi.cs')

# 登录完要勾的 7 个框(类名全是 ThunderRT6CheckBox)
$LOGIN_CHK = @(24, 22, 15, 14, 18, 38, 82)

$ADDR_ACC = [int64]72675960
$ADDR_PWD = [int64]72723032

$log = New-Object Text.StringBuilder
function Note([string]$m) {
    $s = '[{0:HH:mm:ss}] {1}' -f (Get-Date), $m
    Write-Host $s
    [void]$log.AppendLine($s)
}
function Die([string]$m) { Note ('FATAL ' + $m); throw $m }

# ---------------------------------------------- 路径解析(公开版)
# 原来这里把路径写死了, 换台机器就全断。现在全按"脚本自己在哪"来。
if ([string]::IsNullOrWhiteSpace($Accounts)) { $Accounts = Join-Path $scriptDir 'accounts.txt' }
if ([string]::IsNullOrWhiteSpace($Root)) {
    # 在 脚本目录 / 脚本目录下的 luna\ / 上一级 里找 luna.exe
    foreach ($cand in @($scriptDir, (Join-Path $scriptDir 'luna'), (Split-Path $scriptDir -Parent))) {
        if ($cand -and (Test-Path (Join-Path $cand 'luna.exe'))) { $Root = $cand; break }
    }
    if ([string]::IsNullOrWhiteSpace($Root)) {
        Die ('没找到 luna.exe —— 请显式指定 luna 所在目录(luna.exe 在的那个文件夹):' + "`r`n" +
             '    runs.ps1 -Root "D:\某处\luna"')
    }
}
Note ('luna 目录: ' + $Root)
Note ('账号表:   ' + $Accounts)

# ---------------------------------------------------------------- 内存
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
function AscZ([string]$s) { return ,([Text.Encoding]::ASCII.GetBytes($s + [char]0)) }
function VerifyMem([uint32]$procId, [int64]$addr, [byte[]]$expect, [string]$tag) {
    $back = RdMem $procId $addr ([uint32]$expect.Length)
    if ($back -eq $null) { throw ($tag + ' 回读为 null') }
    for ($i = 0; $i -lt $expect.Length; $i++) {
        if ($back[$i] -ne $expect[$i]) { throw ($tag + ' 回读不一致(第 ' + $i + ' 字节)') }
    }
    Note ('  ' + $tag + ' 校验通过')
}

# ---------------------------------------------------------------- 窗口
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
# 一家归一家, 按父子关系认"本实例自己的游戏", 5 个号互不影响。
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
function BestTop([uint32]$procId) {
    $tops = TopsOf $procId
    $best = [IntPtr]::Zero; $ba = -1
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
# 读按钮/控件上的文字 —— btn77 的文字就是"初始化到哪一步了"的信号灯:
#   启动石器  = assa 初始化完成, 马上可以点
#   隐藏窗口  = 8001 初始化完成, 马上可以输账密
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
function GetChk([IntPtr]$h) { return [W2]::SendMessage($h, 0x00F0, [IntPtr]::Zero, [IntPtr]::Zero).ToInt64() }
# 勾/取消一个框。★ 必须回读校验: 只点不验 = 点了个寂寞也照样报 OK
#   (踩过: slot1 的 id22 点完读回 0, 脚本却报"上线成功")
function SetChk([IntPtr]$h, [int]$want, [string]$tag, [int]$waitMs = 1200) {
    # ★ 2026-12-08: 原来是"点一下 → 死等 800ms → 再看", 7 个框就是 5.6 秒纯等待。
    #   改成"点一下 → 60ms 一轮轮询, 到位立刻走", 通常 60~120ms 就拿到; 上限 $waitMs/次。
    # ★ 2026-12-08 二改: 单次窗口给足($waitMs 由调用方定, 自动登录传 2500)。
    #   原来 1200ms 太短 —— assa 主线程忙时点击会压在消息队列里, 上一轮还没处理就被判失败、
    #   又补一次 BM_CLICK, 队列里堆 N 次点击 = 勾→取消→勾 互相抵消, 最后状态随机。
    for ($try = 1; $try -le 3; $try++) {
        $now = GetChk $h
        if ($now -eq $want) { Note ('  ' + $tag + ' -> ' + $want); return $true }
        [void][W2]::PostMessage($h, 0x00F5, [IntPtr]::Zero, [IntPtr]::Zero)
        for ($k = 0; $k -lt [int]($waitMs / 60); $k++) {
            Start-Sleep -Milliseconds 60
            if ((GetChk $h) -eq $want) {
                # ★ 2026-12-08: 读到 want 后再稳 200ms 复查一次。
                #   assa(VB6) 点击处理里可能先 toggle、随后又按自己的配置"程序化弹回"
                #   (单开脚本 11-14 那次 FATAL 就是踩到这个), 只看瞬时值会误判成功。
                Start-Sleep -Milliseconds 200
                if ((GetChk $h) -eq $want) { Note ('  ' + $tag + ' -> ' + $want); return $true }
                break                                   # 被弹回 -> 重试
            }
        }
    }
    $got = GetChk $h
    Note ('  ⚠ ' + $tag + ' -> ' + $got + ' (想要 ' + $want + ', 重试 3 次仍未到位)')
    return ($got -eq $want)
}

# ---- 下拉框: 主机(id84) / 副机(id85) ----
#   0x0146=CB_GETCOUNT  0x0147=CB_GETCURSEL  0x0148=CB_GETLBTEXT  0x014E=CB_SETCURSEL
#   0x0111=WM_COMMAND   HIWORD 1=CB_SELCHANGE  8=CB_CLOSEUP
# 读第 idx 项的条目文字(GBK -> ANSI 读回来) —— 回读不只看序号, 还要看选中的到底是什么
function Get-ComboText([IntPtr]$tgt, [int]$idx) {
    if ($idx -lt 0) { return '' }
    $buf = [Runtime.InteropServices.Marshal]::AllocHGlobal(256)
    try {
        $r = [W2]::SendMessage($tgt, 0x0148, [IntPtr]$idx, $buf).ToInt64()
        if ($r -lt 0) { return '<读不到>' }
        return [Runtime.InteropServices.Marshal]::PtrToStringAnsi($buf).Trim()
    } finally { [Runtime.InteropServices.Marshal]::FreeHGlobal($buf) }
}

# 设下拉框到第 $idx 项(0 基)。★ 必须回读校验 —— 和 SetChk 同一个规矩:
#   只设不验 = 设了个寂寞也照样报 OK。回读不过就重试 3 次, 还不行就返回 $false。
function Set-ComboIdx([IntPtr]$combo, [int]$id, [int]$idx, [string]$tag) {
    $tgt = $combo
    $cnt = [W2]::SendMessage($tgt, 0x0146, [IntPtr]::Zero, [IntPtr]::Zero).ToInt64()
    if ($cnt -le $idx) {
        # VB6 combo 外框可能读不到真条目, 真数据在子控件里 —— 找一个装得下 idx 的
        foreach ($ih in (ChildrenOf $combo)) {
            $ic = [W2]::SendMessage($ih, 0x0146, [IntPtr]::Zero, [IntPtr]::Zero).ToInt64()
            if ($ic -gt $idx) { $tgt = $ih; $cnt = $ic; break }
        }
    }
    if ($cnt -le $idx) { Note ('  ⚠ ' + $tag + ' -> 越界 (条目数=' + $cnt + ')'); return $false }
    $par = [W2]::GetParent($combo)
    $selR = -1; $cur = -1
    for ($try = 1; $try -le 3; $try++) {
        $selR = [W2]::SendMessage($tgt, 0x014E, [IntPtr]$idx, [IntPtr]::Zero).ToInt64()
        # ★ 必须通知父窗, 否则 assa 根本不认这次改动
        [void][W2]::PostMessage($par, 0x0111, [IntPtr]($id + 65536),  $combo)
        [void][W2]::PostMessage($par, 0x0111, [IntPtr]($id + 524288), $combo)
        Start-Sleep -Milliseconds 120
        $cur = [W2]::SendMessage($tgt, 0x0147, [IntPtr]::Zero, [IntPtr]::Zero).ToInt64()
        if ($cur -eq $idx) {
            Note ('  ' + $tag + ' -> ' + $cur + ' = "' + (Get-ComboText $tgt $idx) + '" (回读通过)')
            return $true
        }
    }
    Note ('  ⚠ ' + $tag + ' -> set=' + $selR + ' 回读=' + $cur +
          ' (想要 ' + $idx + ', 重试 3 次仍未到位)')
    return $false
}

# ================================================================ 账号表
# 格式: 账号,密码[,主机84,副机85]
#   例:  myacc1,mypwd1,2,0
#   ★ 第3/4列 = assa「主机」(id84) /「副机」(id85) 的 **0 基序号**(第1项=0)。
#     末两列**都是纯数字**才算线路配置 —— 密码里带逗号也不会被吃掉。
#   ★ 不写这两列 -> 老行为: 主机84=2(第3项), 副机85 不碰(保持 assa 原样)。
if (-not (Test-Path $Accounts)) { Die ('账号表不存在: ' + $Accounts) }
$accList = @()
# ★ 显式按 UTF-8 读 —— 这样 accounts.txt **带不带 BOM 都行**。
#   (不指定编码时: 有 BOM 才认出 UTF-8, 没 BOM 就退化成系统 ANSI/GBK -> 中文注释全乱)
foreach ($line in [IO.File]::ReadAllLines($Accounts, [Text.Encoding]::UTF8)) {
    $t = $line.Trim()
    if ($t -eq '' -or $t.StartsWith(';') -or $t.StartsWith('#')) { continue }
    $p = @($t -split ',')            # ★ @() 包住: 单段时 -split 返回的是字符串不是数组
    if ($p.Count -lt 2 -or $p[0].Trim() -eq '') { continue }
    $a = $p[0].Trim(); $w = ''; $h84 = $null; $h85 = $null
    $last  = $p[$p.Count - 1].Trim()
    $last2 = $p[$p.Count - 2].Trim()
    if ($p.Count -ge 4 -and $last -match '^[0-9]+$' -and $last2 -match '^[0-9]+$') {
        $h85 = [int]$last
        $h84 = [int]$last2
        $w   = ($p[1..($p.Count - 3)] -join ',').Trim()
    } else {
        $w   = ($p[1..($p.Count - 1)] -join ',').Trim()
        if ($p.Count -ge 4) {
            Note ('  ⚠ 「' + $a + '」末两列不是纯数字("' + $last2 + '","' + $last +
                  '") -> 当成没有线路配置, 主机84/副机85 不按这行设')
        }
    }
    $accList += [pscustomobject]@{ acc = $a; pwd = $w; h84 = $h84; h85 = $h85 }
}
if ($accList.Count -lt 1) { Die '账号表里一个号都没有' }
# -Count 没传(=0) -> ★ 账号表读到几个就开几个
if ($Count -le 0) { $Count = $accList.Count }
if ($accList.Count -lt $Count) { Die ('账号表只有 ' + $accList.Count + ' 个号, 不够 -Count ' + $Count) }
Note ('账号表读到 ' + $accList.Count + ' 个号, 要开 ' + $Count + ' 个')

# ★ 本脚本完全不碰 ini —— 读也不读, 写也不写。ini 的读写是 loader / core 自己的事。

# 每个号一个状态对象(下标 = 账号表下标)。初次顺序开、汇总、崩溃监控**全认这一份**,
# 所以某个号重开之后, 汇总看到的 pid 也是最新的。
$slots = @()
for ($i = 0; $i -lt $Count; $i++) {
    $slots += [pscustomobject]@{
        idx       = $i           # 在账号表里的下标
        slot      = $i + 1
        acc       = $accList[$i].acc
        assa      = $null        # luna.exe pid
        game      = $null        # sa_8001.exe pid
        ok        = '-'
        everOk    = $false     # 至少成功上线过一次 —— 只有这种号才进监控(见下)
        restarts  = 0            # 已自动重开几次
        deadTicks = 0            # 连续判死的轮数(防抖计数)
    }
}

# ★ 把"开一个号"的整套流程(step1~step7)包成函数 ——
#   初次要按顺序开 N 个号; 进入监控后某个号崩了, 单独重跑它一个就行。
#   $st = 这个号的状态对象(外面 $slots 数组里的元素), 结果直接写它身上。
function Start-Slot([int]$idx, $st, [string]$why) {
    $slot = $idx + 1
    $acct = $accList[$idx].acc
    $pwd  = $accList[$idx].pwd
    # 本号的线路配置(账号表第3/4列, 0 基序号); 没写就用默认
    $want84 = $accList[$idx].h84
    $want85 = $accList[$idx].h85
    if ($null -eq $want84) { $want84 = 2 }        # 老行为 = 主机第3项
    if ($why -ne '') {
        $st.restarts++
        Note ('')
        Note ('######## 第 ' + $st.restarts + ' 次重开 slot' + $slot + ' ' + $acct + '  原因: ' + $why + ' ########')
    }
    Note ('==== slot' + $slot + '  ' + $acct +
          '  线路 主机84=' + $want84 +
          ' 副机85=' + $(if ($null -eq $want85) { '(不改)' } else { [string]$want85 }) + ' ====')
    try {
        # ---- step1: 起 luna.exe, 拿到 PID + 等初始化完成 ----
        # ★ 信号: btn77(类名 ThunderRT6CommandButton, ID 77)的文字变成
        #   "启动石器" => assa 初始化完成, 马上就能点。
        #   不再固定 Start-Sleep 6 —— 机器快就早点, 机器慢也不会点早。
        $lp = Start-Process (Join-Path $Root 'luna.exe') -WorkingDirectory $Root -PassThru
        $assaPid = [uint32]$lp.Id
        Note ('  step1 assa pid=' + $assaPid)

        $btn77 = [IntPtr]::Zero; $chk70 = [IntPtr]::Zero; $chk81 = [IntPtr]::Zero
        $combo84 = [IntPtr]::Zero
        $chkById = @{}
        foreach ($id in $LOGIN_CHK) { $chkById[$id] = [IntPtr]::Zero }

        $btnText = ''; $n = 0; $sw = Get-Date
        while ($n -lt 750) {                       # 最长 90 秒, 120ms 一轮
            if (-not (Get-Process -Id $lp.Id -ErrorAction SilentlyContinue)) { throw 'luna.exe 没起来' }
            foreach ($t in (TopsOf $assaPid)) {
                $kids = ChildrenOf $t
                if ($btn77  -eq [IntPtr]::Zero) { $btn77  = FindCtrl $kids 77 'ThunderRT6CommandButton' }
                if ($chk70  -eq [IntPtr]::Zero) { $chk70  = FindCtrl $kids 70 'ThunderRT6CheckBox' }
                if ($chk81  -eq [IntPtr]::Zero) { $chk81  = FindCtrl $kids 81 'ThunderRT6CheckBox' }
                if ($combo84 -eq [IntPtr]::Zero) { $combo84 = FindCtrl $kids 84 'ThunderRT6ComboBox' }
                foreach ($id in $LOGIN_CHK) {
                    if ($chkById[$id] -eq [IntPtr]::Zero) { $chkById[$id] = FindCtrl $kids $id 'ThunderRT6CheckBox' }
                }
            }
            if ($btn77 -ne [IntPtr]::Zero) {
                $btnText = GetBtnText $btn77
                if ($btnText -like '*启动石器*') { break }
            }
            Start-Sleep -Milliseconds 120; $n++
        }
        if ($btn77 -eq [IntPtr]::Zero) { throw 'step1 btn77 没找到' }
        if ($chk70 -eq [IntPtr]::Zero) { throw 'step1 id70 没找到' }
        if ($btnText -notlike '*启动石器*') { throw ('step1 btn77 没变成 启动石器 (当前="' + $btnText + '")') }
        Note ('step1 btn77 = "启动石器" (初始化完成, 用时 ' + [math]::Round(((Get-Date) - $sw).TotalSeconds, 1) + ' 秒)')

        if ((GetChk $chk70) -ne 0) { SetChk $chk70 0 'auto-script id70' }
        else { Note '  auto-script id70 = 0' }

        # ★ 2026-12-08: 不再对 assa 抢前台 —— assa 刚起时主线程正忙, SetForegroundWindow
        #   实测会阻塞近 1 秒; 多开连续抢前台也没意义(窗口互相顶)。只在最小化时恢复。
        $aMain = BestTop $assaPid
        if ($aMain -ne [IntPtr]::Zero -and [W2]::IsIconic($aMain)) { [void][W2]::ShowWindow($aMain, 9) }

        # ---- step2 ----
        # ★ 每个 luna.exe 拉起来的 8001 就是**它的子进程**, 一家归一家,
        #   按父子关系认"本实例自己的 game pid", 5 个号互不影响。
        # ★ 2026-12-08 同单开: 判据改成"8001 窗口初始化完成"(主窗口句柄已出 + 已可见),
        #   60ms 一轮, 完成立刻写账密。不再按窗口类名(本版客户端找不到 'StoneAge'),
        #   也不再死等 btn77 文字(那是 assa 主线程刷的, 比窗口晚); 文字只留作兜底。
        [void][W2]::PostMessage($btn77, 0x00F5, [IntPtr]::Zero, [IntPtr]::Zero)
        Note 'step2 btn77 BM_CLICK 已投递'

        $gamePid = $null; $btnText = ''; $n = 0; $sw = Get-Date
        $stone = [IntPtr]::Zero; $winAt = $false
        while ($n -lt 3000) {                       # 最长 180 秒, 60ms 一轮
            if ($gamePid -eq $null) {
                foreach ($c in (ChildrenOfPid $assaPid)) {
                    $cp = Get-Process -Id $c -ErrorAction SilentlyContinue
                    if ($cp -and $cp.ProcessName -eq 'sa_8001') { $gamePid = [uint32]$c; break }
                }
            }
            if ($gamePid -ne $null) {
                $gp = Get-Process -Id $gamePid -ErrorAction SilentlyContinue
                $hw = [IntPtr]::Zero
                if ($gp) { $hw = $gp.MainWindowHandle }
                if ($hw -eq [IntPtr]::Zero) {
                    foreach ($t2 in (TopsOf $gamePid)) {
                        if ([W2]::IsWindowVisible($t2)) { $hw = $t2; break }
                    }
                }
                if ($hw -ne [IntPtr]::Zero -and [W2]::IsWindowVisible($hw)) { $stone = $hw; $winAt = $true; break }
            }
            $btnText = GetBtnText $btn77
            if ($gamePid -ne $null -and $btnText -like '*隐藏窗口*') { break }
            Start-Sleep -Milliseconds 60; $n++
        }
        if ($gamePid -eq $null) { throw ('luna.exe(pid=' + $assaPid + ') 没拉起自己的 sa_8001') }
        if (-not $winAt -and $btnText -notlike '*隐藏窗口*') { throw ('btn77 没变成 隐藏窗口 (当前="' + $btnText + '")') }
        Note ('step2 8001 窗口初始化完成 (用时 ' + [math]::Round(((Get-Date) - $sw).TotalSeconds, 2) + ' 秒)')
        Note ('step2 按父子关系认出 game pid=' + $gamePid + '  (父 luna pid=' + $assaPid + ')')

        # 游戏窗口: 不再用类名找, 也不再阻塞对焦 —— 只在最小化时恢复一下
        if ($stone -eq [IntPtr]::Zero) {
            $gpS = Get-Process -Id $gamePid -ErrorAction SilentlyContinue
            if ($gpS) { $stone = $gpS.MainWindowHandle }
        }
        if ($stone -ne [IntPtr]::Zero -and [W2]::IsIconic($stone)) { [void][W2]::ShowWindow($stone, 9) }

        # step3 账号密码
        $ab = AscZ $acct; $pb = AscZ $pwd
        Note ('step3 写账号 ' + (WpMem $gamePid $ADDR_ACC $ab))
        Note ('step3 写密码 ' + (WpMem $gamePid $ADDR_PWD $pb))
        VerifyMem $gamePid $ADDR_ACC $ab 'step3_账号'
        VerifyMem $gamePid $ADDR_PWD $pb 'step3_密码'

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
        Note ('  step3b luna 标题 "' + $first + '" -> "' + $ttl + '" 就绪=' + $ttlOk + ', 等待 ' + [math]::Round(((Get-Date) - $swBt).TotalSeconds, 2) + ' 秒, 就绪后延迟 0.3 秒')
        if (-not $ttlOk) { Note ('  ⚠ 15 秒内标题没变成 AS8B7(当前="' + $ttl + '"), 后面控件操作可能被 assa 还原') }

        # step4 选线路: 主机84 -> 等 assa 联动重填副机85 -> 副机85
        #   ★ 84/85 的值来自**账号表里每号各自的第3/4列**(0 基序号), 不是写死的。
        #   ★ 顺序不能反、也不能两个一起设: assa 是拿「主机」那条的文字(逗号后那段)
        #     去填「副机」列表的 —— 主机没定下来, 副机的条目就是错的。
        #   ★ 两个都走 Set-ComboIdx(内含回读校验), 设不上就 throw, 不假装成功。
        $aTops = TopsOf $assaPid
        $combo84 = [IntPtr]::Zero; $combo85 = [IntPtr]::Zero
        foreach ($t in $aTops) {
            $kids = ChildrenOf $t
            if ($combo84 -eq [IntPtr]::Zero) { $combo84 = FindCtrl $kids 84 'ThunderRT6ComboBox' }
            if ($combo85 -eq [IntPtr]::Zero) { $combo85 = FindCtrl $kids 85 'ThunderRT6ComboBox' }
            if ($combo84 -ne [IntPtr]::Zero -and $combo85 -ne [IntPtr]::Zero) { break }
        }
        if ($combo84 -eq [IntPtr]::Zero) { throw 'step4 主机下拉(id84) 没找到' }
        # ★ 2026-12-08: 改主机之前先记下副机列表的"指纹"(条目数 + 第0条文字),
        #   改完主机后只等它**变了**就走, 不再死等 600ms
        $c85cnt0 = -1; $c85txt0 = ''
        if ($combo85 -ne [IntPtr]::Zero) {
            $c85cnt0 = [W2]::SendMessage($combo85, 0x0146, [IntPtr]::Zero, [IntPtr]::Zero).ToInt64()
            $c85txt0 = Get-ComboText $combo85 0
        }
        if (-not (Set-ComboIdx $combo84 84 $want84 ('step4 主机84=' + $want84))) {
            throw ('step4 主机84 设不到 ' + $want84)
        }
        # ★ 联动等待改成轮询: assa 收到主机改动后会重填副机条目, 指纹一变立刻继续(最多 600ms)
        if ($combo85 -ne [IntPtr]::Zero) {
            $sw85 = Get-Date
            while (((Get-Date) - $sw85).TotalMilliseconds -lt 600) {
                $cNow = [W2]::SendMessage($combo85, 0x0146, [IntPtr]::Zero, [IntPtr]::Zero).ToInt64()
                $tNow = Get-ComboText $combo85 0
                if ($cNow -ne $c85cnt0 -or $tNow -ne $c85txt0) { break }
                Start-Sleep -Milliseconds 40
            }
            Note ('  step4 副机列表已重填 (用时 ' + [math]::Round(((Get-Date) - $sw85).TotalSeconds, 2) + ' 秒)')
        } else {
            Start-Sleep -Milliseconds 200
        }

        if ($combo85 -eq [IntPtr]::Zero) { throw 'step4 副机下拉(id85) 没找到' }
        if ($null -ne $want85) {
            if (-not (Set-ComboIdx $combo85 85 $want85 ('step4 副机85=' + $want85))) {
                throw ('step4 副机85 设不到 ' + $want85)
            }
        } else {
            Note 'step4 副机85 账号表没写 -> 不碰(保持 assa 原样)'
        }

        # step5 重写账号密码 + 勾自动登录
        Note ('step5 重写账号 ' + (WpMem $gamePid $ADDR_ACC $ab))
        Note ('step5 重写密码 ' + (WpMem $gamePid $ADDR_PWD $pb))
        VerifyMem $gamePid $ADDR_ACC $ab 'step5_账号'
        VerifyMem $gamePid $ADDR_PWD $pb 'step5_密码'
        # ★ 2026-12-08: 句柄是 step1 早期抓的, 提速后 step2 一看到窗口就走, assa 主线程可能
        #   还没把面板定下来(重建过控件旧句柄就是死的, 点上去等于点了寂寞)。用之前先验一次,
        #   死了就按 id81 重新找, 找不到才报错。
        if ($chk81 -ne [IntPtr]::Zero -and -not [W2]::IsWindow($chk81)) { $chk81 = [IntPtr]::Zero }
        if ($chk81 -eq [IntPtr]::Zero) {
            foreach ($t in (TopsOf $assaPid)) {
                $chk81 = FindCtrl (ChildrenOf $t) 81 'ThunderRT6CheckBox'
                if ($chk81 -ne [IntPtr]::Zero) { break }
            }
        }
        if ($chk81 -eq [IntPtr]::Zero) { throw 'step5 id81 没找到' }
        # 标题就绪已经在 step3b 等过了(一次性等够), 这里直接勾
        if (-not (SetChk $chk81 1 'auto-login id81' 2500)) { throw 'step5 自动登录 id81 勾不上' }
        # 兜底: 若 assa 在标题刚变那一下还有一次内部重置, 这里盯 1.5 秒, 被弹回就再勾一次
        for ($r = 1; $r -le 3; $r++) {
            Start-Sleep -Milliseconds 500
            if ((GetChk $chk81) -eq 1) { break }
            Note ('  step5 复查发现 id81 被弹回 0 (第' + $r + '次), 重新勾')
            [void](SetChk $chk81 1 'auto-login id81(补)' 2500)
        }
        Note ('  step5 勾完复查 id81=' + (GetChk $chk81))

        # step6 等进游戏 —— 持续轮询 GAME / WORLD, 一变 3,9 立刻去勾多选
        #   150ms 一轮(原来 3 秒一轮), 最长 240 秒
        $n = 0; $entered = $false; $sw = Get-Date
        while ($n -lt 1600) {
            $g = RdMem $gamePid 0x4630DF0 1
            $w = RdMem $gamePid 0x4630DD8 1
            if ($g -ne $null -and $w -ne $null -and $g[0] -eq 3 -and $w[0] -eq 9) {
                $entered = $true
                Note ('step6 进游戏了 GAME=3 WORLD=9 (用时 ' + [math]::Round(((Get-Date) - $sw).TotalSeconds, 1) + ' 秒)')
                break
            }
            Start-Sleep -Milliseconds 150; $n++
        }
        if (-not $entered) { throw 'step6 240 秒没进游戏' }

        # ---- 5连开比单开多的这一步: 勾 7 个框 ----
        #   ★ 勾不上必须记账 —— 不能点完只打印就报 OK
        #   (踩过: slot1 的 id22 点完回读是 0, 却被判成"上线成功")
        $missing = @()
        $notTake = @()
        # ★ 2026-12-08: 这 7 个句柄同样是 step1 早期抓的, 先用 IsWindow 验一次死活,
        #   死的就地按 id 重找(老版本靠 300ms 粒度的慢节奏"撞"过去了, 提速后必须自己兜住)。
        $dead = @()
        foreach ($id in $LOGIN_CHK) {
            $h = $chkById[$id]
            if ($h -ne [IntPtr]::Zero -and -not [W2]::IsWindow($h)) { $chkById[$id] = [IntPtr]::Zero; $dead += $id }
        }
        if ($dead.Count -gt 0) {
            Note ('  (句柄已失效, 重新查找: ' + ($dead -join ',') + ')')
            foreach ($t in (TopsOf $assaPid)) {
                $kids2 = ChildrenOf $t
                foreach ($id in $dead) {
                    if ($chkById[$id] -eq [IntPtr]::Zero) { $chkById[$id] = FindCtrl $kids2 $id 'ThunderRT6CheckBox' }
                }
            }
        }
        foreach ($id in $LOGIN_CHK) {
            $h = $chkById[$id]
            if ($h -eq [IntPtr]::Zero) { $missing += $id; continue }
            if (-not (SetChk $h 1 ('id' + $id))) { $notTake += $id }
        }
        if ($missing.Count -gt 0) { Note ('  ⚠ 没找到的框: ' + ($missing -join ',')) }
        if ($notTake.Count -gt 0)  { Note ('  ⚠ 点了但没勾上的框: ' + ($notTake -join ',')) }

        # ★ 诊断(只读, 不参与判定): 进游戏这一刻 自动登录(id81) 还在不在。
        #   assa 有个已知设计 —— 进游戏后会自己把"自动登录"取消掉(说明.txt 第七节);
        #   这行就是为了事后能分清"脚本没勾上" 和 "assa 自己清了"。
        if ($chk81 -ne [IntPtr]::Zero) {
            if ([W2]::IsWindow($chk81)) { Note ('  [诊断] 进游戏后 id81(自动登录) = ' + (GetChk $chk81) + ' (1=还在, 0=已被 assa 清掉)') }
            else { Note '  [诊断] id81 句柄已失效(面板重建), 读不到自动登录状态' }
        }

        $verdict = 'OK'
        if     ($missing.Count -gt 0) { $verdict = '部分失败(缺 ' + ($missing -join ',') + ')' }
        elseif ($notTake.Count -gt 0) { $verdict = '部分失败(没勾上 ' + ($notTake -join ',') + ')' }
        # 写回状态对象 —— 监控要靠 assa/game 这两个 pid
        $st.assa  = [uint32]$assaPid
        $st.game  = $gamePid
        $st.ok    = $verdict
        $st.everOk = $true      # 走到这儿 = 人物确实进游戏了, 之后崩了就该自动重开
        Note ('  ==== slot' + $slot + ' ' + $acct + ' ' + $verdict +
              ' (assa pid=' + $assaPid + ', game pid=' + $gamePid + ') ====')
    } catch {
        # 即便失败, 只要 luna 已经起来了就记下 pid —— 监控照样盯得住它,
        # 而且不至于把一个活进程漏在外面没人管。
        $st.assa = $(if ($assaPid) { [uint32]$assaPid } else { $null })
        $st.game = $(if ($gamePid) { $gamePid } else { $null })
        $st.ok   = '失败: ' + $_.Exception.Message
        Note ('  ==== slot' + $slot + ' ' + $acct + ' 失败: ' + $_.Exception.Message + ' ====')
    }

    # 号与号之间那 1 秒只在**初次顺序开**时等; 崩溃重开只跑这一个号, 不需要等
    if ($why -eq '' -and $slot -lt $Count) {
        Note ('  7 个多选已勾完, 停 ' + $Delay + ' 秒再上下一个号...')
        Start-Sleep -Seconds $Delay
    }
}

# ============ 初次: 按账号表顺序挨个开 ============
for ($i = 0; $i -lt $Count; $i++) { Start-Slot $i $slots[$i] '' }

# ---------------------------------------------------------------- 崩溃处理
# ★ 杀进程前**核对进程名** —— pid 会被系统回收重用, 认错就会误杀别人的进程。
function Stop-Checked([uint32]$wantPid, [string]$wantName, [string]$why) {
    if (-not $wantPid) { return }
    $p = Get-Process -Id $wantPid -ErrorAction SilentlyContinue
    if (-not $p) { return }
    if ($p.ProcessName -ne $wantName) {
        Note ('  ⚠ pid=' + $wantPid + ' 现在是 "' + $p.ProcessName + '" 不是 ' + $wantName +
              ' —— pid 疑似被系统回收重用了, 不杀')
        return
    }
    try {
        Stop-Process -Id $wantPid -Force -ErrorAction Stop
        Note ('  已结束 ' + $wantName + ' pid=' + $wantPid + ' (' + $why + ')')
    } catch {
        Note ('  ⚠ 结束 ' + $wantName + ' pid=' + $wantPid + ' 失败: ' + $_.Exception.Message)
    }
}

# 重开前把这一家清干净: 先杀游戏(含 assa 名下漏出来的孤儿), 最后才杀 assa 本体。
#   ★ 为什么必须清: loader 的 DllMain **没有 DETACH 清理**, assa 死了游戏不会跟着死 ——
#     不清就重开, 新 assa 再点 btn77 会起第二个游戏, 同一个号两个客户端。
function Cleanup-Slot($st) {
    if ($st.assa -and (Get-Process -Id $st.assa -ErrorAction SilentlyContinue)) {
        foreach ($c in (ChildrenOfPid $st.assa)) {
            $cp = Get-Process -Id $c -ErrorAction SilentlyContinue
            if ($cp -and $cp.ProcessName -eq 'sa_8001') { Stop-Checked $c 'sa_8001' 'assa 名下的孤儿游戏' }
        }
    }
    Stop-Checked $st.game 'sa_8001' '崩溃清理'
    Stop-Checked $st.assa 'luna'    '崩溃清理'
    $st.assa = $null
    $st.game = $null
}

# ---------------------------------------------------------------- 汇总 / 落盘
$LOG_LAST = (Join-Path $scriptDir 'runs_last.txt')
$LOG_DIR  = $scriptDir

function Show-Summary {
    Note '================ 汇总 ================'
    foreach ($r in $slots) {
        Note ('  slot' + $r.slot + '  ' + $r.acc.PadRight(12) +
              ' assa=' + ([string]$r.assa).PadRight(7) +
              ' game=' + ([string]$r.game).PadRight(7) +
              ' 重开=' + $r.restarts + '  ' + $r.ok)
    }
    Note ('成功 ' + @($slots | Where-Object { $_.ok -eq 'OK' }).Count + ' / ' + $slots.Count)
}

# ★ 实时状态板: 每隔几秒给控制台刷一份所有号的当前状态。
#   **只 Write-Host, 不进 $log** —— Note 是控制台+日志双写, 而监控一跑几小时,
#   状态板每轮都进日志会让 runs_last.txt 无限膨胀(而 Save-Log 每轮整份重写)。
function Show-Status([object[]]$list) {
    $states = @()
    $okN = 0
    foreach ($st in $list) {
        $state = 'OK'
        if ($st.deadTicks -gt 0) { $state = '判死 ' + $st.deadTicks + '/' + $WatchHits }
        if ($state -eq 'OK') { $okN++ }
        $states += ('  slot' + $st.slot.ToString().PadRight(3) +
                    ' ' + $st.acc.PadRight(12) +
                    ' assa=' + ([string]$st.assa).PadRight(7) +
                    ' game=' + ([string]$st.game).PadRight(7) +
                    ' 重开=' + $st.restarts.ToString().PadRight(3) +
                    ' ' + $state)
    }
    Write-Host ''
    Write-Host ('-------- ' + (Get-Date -Format 'HH:mm:ss') +
                '  ' + $okN + '/' + $list.Count + ' 正常 --------')
    foreach ($l in $states) { Write-Host $l }
}
# ★ 落盘 —— 监控期间**每轮都写**, 万一 Ctrl+C / 断电也留得住底
function Save-Log {
    try { [IO.File]::WriteAllText($LOG_LAST, $log.ToString(), (New-Object Text.UTF8Encoding($true))) }
    catch { Write-Host ('日志写失败: ' + $LOG_LAST + ' -> ' + $_.Exception.Message) }
}
function Save-LogStamped {
    $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    try { [IO.File]::WriteAllText((Join-Path $LOG_DIR ('runs_' + $stamp + '.txt')),
                                  $log.ToString(), (New-Object Text.UTF8Encoding($true))) }
    catch { Write-Host ('留底写失败: ' + $_.Exception.Message) }
}

Show-Summary
Save-Log

if (-not $Watch) {
    Save-LogStamped
    Write-Host ''
    Write-Host ('日志: ' + $LOG_LAST + '  (每次还另存一份 runs_<时间>.txt)')
    return
}

# ============ 崩溃监控 ============
# 只盯**成功上线过的号**(everOk)。压根没起来的号(比如账号密码错)不自动重试 ——
# 那不是崩了, 是配置错了; 自动重试会拿错密码反复登录。
$watchList = @($slots | Where-Object { $_.everOk -and $_.assa })
$watchCount = $watchList.Count

Note ''
Note '================ 进入崩溃监控 ================'
if ($watchCount -eq 0) {
    Note '(没有任何号成功上线过 —— 没什么可盯的)'
    Save-Log; Save-LogStamped; return
}

# ★ 轮间隔自动算(用户 2026-10-23 定): 1 个号 1 秒, 100 个号 0.5 秒/号 = 50 秒, **封顶 50 秒**
#   也就是 interval = min(盯几个号, 50)。显式传 -WatchSec N 则按 N 走(0 才是自动)。
if ($WatchSec -le 0) { $WatchSec = [Math]::Min($watchCount, 50) }
if ($WatchSec -le 0) { $WatchSec = 1 }
# ★ 防抖轮数自动算: 目标窗口约 15 秒(= 原来的 5 秒 × 3 轮)。轮间隔越长需要的轮数越少, 最少 1 轮。
if ($WatchHits -le 0) { $WatchHits = [Math]::Max(1, [int][Math]::Round(15.0 / $WatchSec)) }

Note ('每 ' + $WatchSec + ' 秒查一轮(自动 = 盯 ' + $watchCount + ' 个号 × 1 秒, 封顶 50 秒)')
Note ('连续 ' + $WatchHits + ' 轮都判死才重开(防抖窗口约 ' + ($WatchSec * $WatchHits) + ' 秒, 给断线重登自己恢复留时间)')
Note ('盯 ' + $watchCount + '/' + $slots.Count + ' 个号;  停止: 双击 停止.bat, 或 Ctrl+C')

# ★ 停止信号文件: 双击 停止.bat 就写这个文件 -> 监控立刻干净退出(关游戏由 停止.bat 自己做)
$STOP_FILE = Join-Path $LOG_DIR 'watch_stop.txt'
if (Test-Path -LiteralPath $STOP_FILE) {
    Remove-Item -LiteralPath $STOP_FILE -Force -ErrorAction SilentlyContinue   # 清掉上回的残留
}

# 状态板节流: 轮间隔 >= BOARD_SEC 就每轮都刷; 间隔更短(1 个号 = 1 秒)则攒到 5 秒刷一次
$BOARD_SEC = 5
$lastBoard = Get-Date
Show-Status $watchList

while ($true) {
    # 分片睡: 每秒醒一次看停止信号 —— 不管轮间隔是 1 秒还是 50 秒, 停止都在 1 秒内响应
    $gotStop = $false
    for ($s = 0; $s -lt $WatchSec; $s++) {
        if (Test-Path -LiteralPath $STOP_FILE) { $gotStop = $true; break }
        Start-Sleep -Seconds 1
    }
    if ($gotStop) {
        Note '收到停止信号 —— 监控结束'
        try { Remove-Item -LiteralPath $STOP_FILE -Force -ErrorAction SilentlyContinue } catch { }
        Save-Log; Save-LogStamped
        return
    }
    foreach ($st in $watchList) {
        $assaAlive = [bool](Get-Process -Id $st.assa -ErrorAction SilentlyContinue)

        # ★ 去 assa 自己的内存里问"当前游戏是谁"(地址 0x50133C, loader 每 500ms 更新)。
        #   比记死 pid 靠谱得多: 断线重登换了 pid 也不会被误判成崩溃。
        $curGame = $null
        if ($assaAlive) {
            $gb = RdMem $st.assa ([int64]0x50133C) ([uint32]4)
            if ($gb -and $gb.Length -ge 4) {
                $v = [BitConverter]::ToUInt32($gb, 0)
                if ($v -ne 0 -and $v -ne [uint32]$st.assa) { $curGame = $v }   # loader 自己也挡这一条
            }
        }
        $gameAlive = $false
        if ($curGame) { $gameAlive = [bool](Get-Process -Id $curGame -ErrorAction SilentlyContinue) }

        if ($assaAlive -and $gameAlive) {
            if ($curGame -ne $st.game) {
                Note ('  slot' + $st.slot + ' 游戏 pid ' + $st.game + ' -> ' + $curGame +
                      ' (assa 自己重开的, 不算崩溃)')
                $st.game = $curGame
            }
            $st.deadTicks = 0
            continue
        }

        # ---- 判死: 先说清是哪一方没的 ----
        if (-not $assaAlive -and -not $gameAlive) { $why = 'luna 和游戏都没了' }
        elseif (-not $assaAlive)                  { $why = 'luna.exe 死了 (旧游戏 pid=' + $st.game + ')' }
        else                                      { $why = '游戏死了 (luna pid=' + $st.assa + ' 还活着)' }

        $st.deadTicks++
        if ($st.deadTicks -eq 1) {
            Note ('  ⚠ slot' + $st.slot + ' ' + $st.acc + ' ' + $why +
                  ' —— 防抖计数 ' + $st.deadTicks + '/' + $WatchHits)
        }
        if ($st.deadTicks -lt $WatchHits) { continue }

        # ---- 连续 N 轮都判死 = 确认崩了: 先清干净, 再整套重跑 step1~step7 ----
        $st.deadTicks = 0
        Note ('  >>> slot' + $st.slot + ' ' + $st.acc + ' 确认崩溃,自动重开...')
        Cleanup-Slot $st
        Start-Slot $st.idx $st $why
        Save-Log
    }
    if (((Get-Date) - $lastBoard).TotalSeconds -ge $BOARD_SEC) {
        Show-Status $watchList
        $lastBoard = Get-Date
    }
    Save-Log
}
