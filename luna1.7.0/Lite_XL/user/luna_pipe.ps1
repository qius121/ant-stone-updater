# luna_pipe.ps1 — editer→luna 管道助手（对接第一阶段）
# 用法: powershell -NoProfile -ExecutionPolicy Bypass -File luna_pipe.ps1 -Action <list|run|stop|reload|status|debug|nodebug|pause|continue|step|stepin|stepout|vars|break> [-Result 输出文件] [-Path 变量路径]
# run 语义: 文件在 <工具根>\script\ 内 → 发 dofile([[全路径]]) 小包装(GBK 字节)，
#           luna 读盘整文件加载(不受 64K 限制, chunk 名=@路径, 行号对得上源文件);
#           不在 → 退回发文件全文(受 64K 管道上限, 仅兜底草稿文件)
# 输出协议(ASCII):
#   list   → "<pid> <pid> ..." 或 "none"
#   run    → "ok <pid>" | "err nogame|notarget|nofile|toobig|connect|busy_or_timeout"
#   stop   → "ok <pid>" | "err nogame|connect|timeout"
#   reload → 同 run/stop 合并结果
#   status → "st <pid> <found:0|1> <running> <seq>"
param(
  [string]$Action = "list",
  [string]$Result = "",
  [string]$Path = ""
)

$ErrorActionPreference = 'Stop'
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path

# 现场日志（排查"结果文件不回"用；自身绝不抛错）
function DebugLog([string]$m) {
  try {
    Add-Content -LiteralPath (Join-Path $ScriptDir 'luna_ps_debug.txt') `
      -Value ("$(Get-Date -Format 'HH:mm:ss') [$Action] $m") -Encoding UTF8
  } catch { }
}
DebugLog "START result='$Result' cwd=$((Get-Location).Path) pid=$PID"

function Emit([string]$msg) {
  DebugLog "EMIT '$msg' -> $(if ($Result -ne '') { $Result } else { 'stdout' })"
  if ($Result -ne "") {
    [System.IO.File]::WriteAllText($Result, $msg, [System.Text.Encoding]::ASCII)
  } else {
    Write-Output $msg
  }
}

# 枚举所有 luna_pipe_* 返回游戏 PID 列表
function Get-LunaPids {
  $list = @()
  try {
    foreach ($f in [System.IO.Directory]::GetFiles('\\.\pipe\')) {
      if ($f -match 'luna_pipe_(\d+)$') { $list += [int]$Matches[1] }
    }
  } catch { }
  return ($list | Sort-Object)
}

# 读状态共享内存: Found / Running(槽0) / Seq(槽3) / Dbg(槽4 调试态 0/1/2) / Line(槽5 当前行) / FSeq(槽7 冻结序号)
function Get-ScriptStatus([int]$GamePid) {
  try {
    $mmf = [System.IO.MemoryMappedFiles.MemoryMappedFile]::OpenExisting(
      "luna_script_status_$GamePid",
      [System.IO.MemoryMappedFiles.MemoryMappedFileRights]::Read)
    $va = $mmf.CreateViewAccessor(0, 32, [System.IO.MemoryMappedFiles.MemoryMappedFileAccess]::Read)
    $running = $va.ReadInt32(0)
    $seq = $va.ReadInt32(12)
    $dbg = $va.ReadInt32(16)
    $line = $va.ReadInt32(20)
    $fseq = $va.ReadInt32(28)
    $va.Dispose(); $mmf.Dispose()
    return @{ Found = $true; Running = $running; Seq = $seq; Dbg = $dbg; Line = $line; FSeq = $fseq }
  } catch {
    return @{ Found = $false; Running = -1; Seq = -1; Dbg = -1; Line = -1; FSeq = -1 }
  }
}

# 字节级回包（2026-10-20）：变量正文含中文，ASCII 编码会打成 '?' —— 按原始字节写
function Emit-Raw([string]$Text, [byte[]]$Tail) {
  if ($Result -ne "") {
    $head = [System.Text.Encoding]::ASCII.GetBytes($Text)
    if ($Tail -and $Tail.Length -gt 0) {
      [System.IO.File]::WriteAllBytes($Result, ($head + $Tail))
    } else {
      [System.IO.File]::WriteAllBytes($Result, $head)
    }
  } else {
    Write-Output $Text
  }
}

# 一次 WriteFile 写入整段数据（= 一条管道消息）
# 注：用 InOut+4参构造——PowerShell 对 3参 Write 形式的重载解析失败；服务端是 DUPLEX，InOut 可连
function Write-Pipe([int]$GamePid, [byte[]]$Data) {
  try {
    $c = New-Object System.IO.Pipes.NamedPipeClientStream('.', "luna_pipe_$GamePid", [System.IO.Pipes.PipeDirection]::InOut, [System.IO.Pipes.PipeOptions]::None)
    $c.Connect(2000)
    $c.Write($Data, 0, $Data.Length)
    $c.Flush()
    $c.Dispose()
    DebugLog "Write-Pipe OK bytes=$($Data.Length)"
    return $true
  } catch {
    DebugLog ("Write-Pipe FAIL: " + $_.Exception.Message)
    return $false
  }
}

# 停止并确认。返回消息字符串
function Invoke-Stop([int]$GamePid) {
  $stopBytes = [System.Text.Encoding]::ASCII.GetBytes('__LUNA_STOP__')
  if (-not (Write-Pipe $GamePid $stopBytes)) { return "err connect" }
  $t0 = Get-Date
  while (((Get-Date) - $t0).TotalMilliseconds -lt 3000) {
    $st = Get-ScriptStatus $GamePid
    if (-not $st.Found -or $st.Running -eq 0) { return "ok $GamePid" }
    Start-Sleep -Milliseconds 100
  }
  return "err timeout"
}

# 发送脚本并确认启动。返回消息字符串
# 文件在 <工具根>\script\ 内 → 发 dofile([[全路径]]) 小包装（零 luna 改动，
# luna 自己读盘，永远是刚保存的最新版）；不在 → 退回发文件全文
# 注意：函数内勿用与 $ScriptDir 同名(不分大小写)的局部变量——会遮蔽致 DebugLog 写错目录
function Invoke-Run([int]$GamePid) {
  $targetFile = Join-Path $ScriptDir 'luna_target.txt'
  if (-not (Test-Path -LiteralPath $targetFile)) { DebugLog "run: notarget"; return "err notarget" }
  $path = [System.IO.File]::ReadAllText($targetFile, [System.Text.Encoding]::UTF8).Trim()
  DebugLog "run: target='$path'"
  if ($path -eq "" -or -not (Test-Path -LiteralPath $path)) { DebugLog "run: nofile"; return "err nofile" }
  # 脚本目录 = 工具根\script\（luna g_script_dir 同款：PS 在 Lite_XL\user\，上两级=工具根）
  $toolRoot = Split-Path (Split-Path $ScriptDir -Parent) -Parent
  $scriptRoot = Join-Path $toolRoot 'script'
  $full = (Get-Item -LiteralPath $path).FullName
  if ($full.StartsWith($scriptRoot, [StringComparison]::OrdinalIgnoreCase)) {
    # 按名启动：发 dofile 小包装(几十字节)，luna 从磁盘整文件加载，
    # 脚本大小不受 64K 管道限制；且 chunk 名=@文件全路径，行号对得上源文件。
    # 长括号字符串 [[..]] 免转义；路径按 GBK 字节进管道(luna 侧 ANSI 路径)。
    # 注：不用 print('/lua:名') 通道——包裹脚本自占运行态，worker 唤起时会撞"线程忙"竞态。
    $gbk = [System.Text.Encoding]::GetEncoding(936)
    $n = 0; $eq = ''
    while ($full -match ('\]' + [regex]::Escape($eq) + '\]')) { $n++; $eq = '=' * $n }
    $data = $gbk.GetBytes("dofile([${eq}[${full}]${eq}])")
    DebugLog "run: dofile mode, bytes=$($data.Length)"
  } else {
    $data = [System.IO.File]::ReadAllBytes($path)
    DebugLog "run: fullcode mode, bytes=$($data.Length)"
  }
  if ($data.Length -ge 65530) { return "err toobig" }
  $before = Get-ScriptStatus $GamePid
  if (-not (Write-Pipe $GamePid $data)) { return "err connect" }
  # 确认启动：2 秒内 seq 变化 / running=1 / 映射首次出现 视为成功
  $t0 = Get-Date
  while (((Get-Date) - $t0).TotalMilliseconds -lt 2000) {
    Start-Sleep -Milliseconds 30
    $st = Get-ScriptStatus $GamePid
    if ($st.Found) {
      if ($st.Seq -ne $before.Seq) { return "ok $GamePid" }
      if ($st.Running -eq 1) { return "ok $GamePid" }
    }
  }
  if ($before.Found -and $before.Running -eq 1) { return "err busy_or_timeout" }
  return "err busy_or_timeout"
}

# 调试魔串（步骤2 · 2026-10-19）：写魔串，可选轮询槽4 到目标态
function Invoke-DbgMagic([int]$GamePid, [string]$Magic, [int]$WantDbg) {
  $bytes = [System.Text.Encoding]::ASCII.GetBytes($Magic)
  if (-not (Write-Pipe $GamePid $bytes)) { return "err connect" }
  if ($WantDbg -lt 0) { return "ok $GamePid" }
  $t0 = Get-Date
  while (((Get-Date) - $t0).TotalMilliseconds -lt 2000) {
    Start-Sleep -Milliseconds 30
    $st = Get-ScriptStatus $GamePid
    if ($st.Found -and $st.Dbg -eq $WantDbg) { return "ok $GamePid" }
  }
  return "err timeout"
}

$pids = Get-LunaPids

switch ($Action) {
  'list' {
    if ($pids.Count -eq 0) { Emit "none" } else { Emit ($pids -join ' ') }
  }
  'status' {
    if ($pids.Count -eq 0) { Emit "st -1 0 -1 -1 -1 -1" }
    else {
      $gp = $pids[0]
      $st = Get-ScriptStatus $gp
      $found = if ($st.Found) { 1 } else { 0 }
      Emit "st $gp $found $($st.Running) $($st.Seq) $($st.Dbg) $($st.Line)"
    }
  }
  'run' {
    if ($pids.Count -eq 0) { Emit "err nogame"; exit }
    Emit (Invoke-Run $pids[0])
  }
  'stop' {
    if ($pids.Count -eq 0) { Emit "err nogame"; exit }
    Emit (Invoke-Stop $pids[0])
  }
  'reload' {
    if ($pids.Count -eq 0) { Emit "err nogame"; exit }
    $r = Invoke-Stop $pids[0]
    if ($r.StartsWith("err") -and -not $r.Contains("timeout")) { Emit $r; exit }
    Start-Sleep -Milliseconds 300
    Emit (Invoke-Run $pids[0])
  }
  'debug' {
    if ($pids.Count -eq 0) { Emit "err nogame"; exit }
    Emit (Invoke-DbgMagic $pids[0] '__LUNA_DEBUG__' -1)
  }
  'nodebug' {
    if ($pids.Count -eq 0) { Emit "err nogame"; exit }
    Emit (Invoke-DbgMagic $pids[0] '__LUNA_NODEBUG__' -1)
  }
  'pause' {
    if ($pids.Count -eq 0) { Emit "err nogame"; exit }
    Emit (Invoke-DbgMagic $pids[0] '__LUNA_PAUSE__' 2)
  }
  'continue' {
    if ($pids.Count -eq 0) { Emit "err nogame"; exit }
    $gp = $pids[0]
    $bytes = [System.Text.Encoding]::ASCII.GetBytes('__LUNA_CONTINUE__')
    if (-not (Write-Pipe $gp $bytes)) { Emit "err connect"; exit }
    # 2026-10-20：与 ctl 同款语义——守到"下一次停住"（槽7 冻结序号跳变 + 槽4 停住态），
    # 停住则顺手打包变量一起带回；槽4==0 = 脚本跑完；连续 15 拍运行态 = 近期无断点。
    $st0 = Get-ScriptStatus $gp
    $seq0 = $st0.FSeq
    $ds = 1; $line = 0; $run1 = 0
    $t0 = Get-Date
    while (((Get-Date) - $t0).TotalMilliseconds -lt 3000) {
      Start-Sleep -Milliseconds 20
      $st = Get-ScriptStatus $gp
      if (-not $st.Found) { break }
      $ds = $st.Dbg; $line = $st.Line
      if ($st.FSeq -ne $seq0 -and ($ds -eq 2 -or $ds -eq 3)) { break }
      if ($ds -eq 0) { break }
      if ($ds -eq 1) { $run1++; if ($run1 -ge 15) { break } } else { $run1 = 0 }
    }
    if ($ds -eq 2 -or $ds -eq 3) {
      $vfile = Join-Path $PSScriptRoot "luna_vars.txt"
      Remove-Item -LiteralPath $vfile -Force -ErrorAction SilentlyContinue
      $magic = if ($Path) { "__LUNA_VARSX__$Path" } else { "__LUNA_VARS__" }
      $vb = [System.Text.Encoding]::ASCII.GetBytes($magic)
      if (Write-Pipe $gp $vb) {
        for ($i = 0; $i -lt 50; $i++) {
          Start-Sleep -Milliseconds 20
          if (Test-Path -LiteralPath $vfile) {
            $raw = [System.IO.File]::ReadAllBytes($vfile)
            if ($raw.Length -gt 0) {
              Emit-Raw ("ok $ds $line`n") $raw
              exit
            }
          }
        }
      }
    }
    Emit "ok $ds $line"
  }
  'vars' {
    if ($pids.Count -eq 0) { Emit "err nogame"; exit }
    # 2026-10-20：Path 以 local:/global: 开头 = 展开路径；其他非空 = 打包清单
    $magic = if ($Path -and ($Path.StartsWith('local:') -or $Path.StartsWith('global:'))) { "__LUNA_VARS__$Path" }
              elseif ($Path) { "__LUNA_VARSX__$Path" }
              else { "__LUNA_VARS__" }
    $bytes = [System.Text.Encoding]::ASCII.GetBytes($magic)
    if (-not (Write-Pipe $pids[0] $bytes)) { Emit "err connect"; exit }
    Start-Sleep -Milliseconds 120
    $vfile = Join-Path $PSScriptRoot "luna_vars.txt"
    if (Test-Path $vfile) {
      # 2026-10-20：正文按原始字节进结果文件（旧版只写 "ok"、正文丢 stdout，
      # editer 读不到 → 降级路径下变量面板一直是空）
      $raw = [System.IO.File]::ReadAllBytes($vfile)
      if ($raw.Length -gt 0) { Emit-Raw "ok`n" $raw; exit }
    }
    Emit "err novars"
  }
  'step' {
    if ($pids.Count -eq 0) { Emit "err nogame"; exit }
    $bytes = [System.Text.Encoding]::ASCII.GetBytes("__LUNA_STEP__over")
    if (-not (Write-Pipe $pids[0] $bytes)) { Emit "err connect" } else { Emit "ok" }
  }
  'stepin' {
    if ($pids.Count -eq 0) { Emit "err nogame"; exit }
    $bytes = [System.Text.Encoding]::ASCII.GetBytes("__LUNA_STEP__in")
    if (-not (Write-Pipe $pids[0] $bytes)) { Emit "err connect" } else { Emit "ok" }
  }
  'stepout' {
    if ($pids.Count -eq 0) { Emit "err nogame"; exit }
    $bytes = [System.Text.Encoding]::ASCII.GetBytes("__LUNA_STEP__out")
    if (-not (Write-Pipe $pids[0] $bytes)) { Emit "err connect" } else { Emit "ok" }
  }
  'break' {
    if ($pids.Count -eq 0) { Emit "err nogame"; exit }
    # 断点文件路径：editer 经 -Path 传（旧版误用 $Result=输出文件，2026-10-20 修正）
    $bpPath = $Path
    if (-not $bpPath) { $bpPath = $Result }
    $bytes = [System.Text.Encoding]::ASCII.GetBytes("__LUNA_BREAK__$bpPath")
    if (-not (Write-Pipe $pids[0] $bytes)) { Emit "err connect" } else { Emit "ok" }
  }
  default { Emit "err baction" }
}
