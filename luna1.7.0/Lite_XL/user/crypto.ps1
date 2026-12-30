# crypto.ps1 - GSpro-compatible script DECRYPTION fallback for ASSA editor.
# Format: GSPRO-LUA-ENC-1\n + base64(salt32 | Seal(ck, pwdKey, "edit") |
#         Seal(ck, execKey, "run") | Seal(plain, ck))
# Seal = AES-256-CBC-PKCS7(iv16+cipher) + HMAC-SHA256(ctx+body)
# Key derivation: PBKDF2-HMAC-SHA256, 600000 iterations, 64-byte output.
# All inputs/outputs travel via files (UTF-8, no BOM) to avoid argv encoding.
#
# Encryption has moved to crypto.exe (compiled; holds the ExecutionKey).
# The ExecutionKey was removed from this file (plan A), so only Mode=dec
# works here; Mode=enc throws on purpose. Keep this file ASCII-only:
# PS 5.1 reads BOM-less .ps1 as ANSI/GBK, and UTF-8 Chinese bytes can
# swallow the line-ending 0x0A (0x82 lead byte eats it) and break parsing.
param(
  [Parameter(Mandatory = $true)][string]$Mode,
  [Parameter(Mandatory = $true)][string]$InFile,
  [Parameter(Mandatory = $true)][string]$OutFile,
  [Parameter(Mandatory = $true)][string]$PwdFile
)
$ErrorActionPreference = 'Stop'

$Prefix = "GSPRO-LUA-ENC-1`n"
$Iterations = 600000
# ExecutionKey: removed (exists only inside compiled crypto.exe)

$script:rng = [Security.Cryptography.RandomNumberGenerator]::Create()
$prefixBytes = [Text.Encoding]::ASCII.GetBytes($Prefix)

function Get-RandBytes([int]$n) {
  $b = New-Object byte[] $n
  $script:rng.GetBytes($b)
  return $b
}

function Derive-Key([string]$pwd, [byte[]]$salt) {
  if ([string]::IsNullOrEmpty($pwd) -or $pwd.Length -gt 256) { throw 'bad password' }
  $pb = New-Object Security.Cryptography.Rfc2898DeriveBytes(
    $pwd, $salt, $Iterations,
    [Security.Cryptography.HashAlgorithmName]::SHA256)
  return $pb.GetBytes(64)
}

function Seal-Bytes([byte[]]$plain, [byte[]]$key, [byte[]]$ctx) {
  $aesKey = [byte[]]$key[0..31]
  $macKey = [byte[]]$key[32..63]
  $iv = Get-RandBytes 16
  $aes = [Security.Cryptography.Aes]::Create()
  $aes.Key = $aesKey
  $aes.IV = $iv
  $aes.Mode = [Security.Cryptography.CipherMode]::CBC
  $aes.Padding = [Security.Cryptography.PaddingMode]::PKCS7
  $enc = $aes.CreateEncryptor()
  $cipher = $enc.TransformFinalBlock($plain, 0, $plain.Length)
  $body = [byte[]]($iv + $cipher)
  $hmac = New-Object Security.Cryptography.HMACSHA256 (,$macKey)
  $mac = $hmac.ComputeHash([byte[]]($ctx + $body))
  return [byte[]]($body + $mac)
}

function Test-Mac([byte[]]$expected, [byte[]]$actual) {
  if ($expected.Length -ne $actual.Length) { return $false }
  $diff = 0
  for ($i = 0; $i -lt $expected.Length; $i++) {
    $diff = $diff -bor ($expected[$i] -bxor $actual[$i])
  }
  return ($diff -eq 0)
}

function Open-Bytes([byte[]]$env, [byte[]]$key, [byte[]]$ctx) {
  if ($env.Length -lt 64 -or (($env.Length - 48) % 16) -ne 0) { throw 'bad envelope' }
  $aesKey = [byte[]]$key[0..31]
  $macKey = [byte[]]$key[32..63]
  $body = [byte[]]$env[0..($env.Length - 33)]
  $hmac = New-Object Security.Cryptography.HMACSHA256 (,$macKey)
  $expect = $hmac.ComputeHash([byte[]]($ctx + $body))
  $actual = [byte[]]$env[($env.Length - 32)..($env.Length - 1)]
  if (-not (Test-Mac $expect $actual)) { throw 'bad mac' }
  $aes = [Security.Cryptography.Aes]::Create()
  $aes.Key = $aesKey
  $aes.IV = [byte[]]$body[0..15]
  $aes.Mode = [Security.Cryptography.CipherMode]::CBC
  $aes.Padding = [Security.Cryptography.PaddingMode]::PKCS7
  $dec = $aes.CreateDecryptor()
  return $dec.TransformFinalBlock($body, 16, $body.Length - 16)
}

try {
  $pwdText = [IO.File]::ReadAllText($PwdFile, (New-Object Text.UTF8Encoding($false)))

  if ($Mode -eq 'enc') {
    throw 'encrypt moved to crypto.exe'
  }
  elseif ($Mode -eq 'dec') {
    $text = [IO.File]::ReadAllText($InFile, (New-Object Text.UTF8Encoding($true)))
    $text = $text.TrimStart([char]0xFEFF)
    # 容忍头行 CRLF（老文件/部分编辑器保存后头行会变 \r\n，否则 StartsWith 死匹配失败）
    if ($text.StartsWith("GSPRO-LUA-ENC-1`r`n")) {
        $text = "GSPRO-LUA-ENC-1`n" + $text.Substring("GSPRO-LUA-ENC-1`r`n".Length)
    }
    if (-not $text.StartsWith($Prefix, [StringComparison]::Ordinal)) { throw 'bad header' }
    $b64 = $text.Substring($Prefix.Length)
    $data = $null
    try { $data = [Convert]::FromBase64String($b64) } catch { throw 'bad base64' }
    if ($data.Length -lt 352 -or $data.Length -gt ((4 * 1024 * 1024) + 1024)) { throw 'bad size' }
    $salt = [byte[]]$data[0..31]
    $editSeal = [byte[]]$data[32..159]
    $passwordKey = Derive-Key $pwdText $salt
    $contentKey = Open-Bytes $editSeal $passwordKey `
      ([byte[]]($prefixBytes + [Text.Encoding]::ASCII.GetBytes('edit') + $salt))
    if ($contentKey.Length -ne 64) { throw 'bad key' }
    $bodyEnv = [byte[]]$data[288..($data.Length - 1)]
    $plain = Open-Bytes $bodyEnv $contentKey `
      ([byte[]]($prefixBytes + [byte[]]$data[0..287]))
    $strictUtf8 = New-Object Text.UTF8Encoding($false, $true)
    $result = $strictUtf8.GetString($plain)
    [IO.File]::WriteAllText($OutFile, $result, (New-Object Text.UTF8Encoding($false)))
    exit 0
  }
  else {
    throw 'unknown mode'
  }
}
catch {
  exit 1
}
