--mod-version:3 --priority:1
-- ---------------------------------------------------------------------------
-- utf8_windows：Windows 中文路径修复（内部打开/保存/外部打开）
--
-- 根因：Windows 上 Lua 的 io.open、os.execute 及 system.exec 底层走 ANSI(GBK)
-- 接口，直接喂 UTF-8 中文路径会被按 GBK 误解成乱码，导致中文文件名脚本
-- 打不开、保存不了，外部打开弹"Windows 找不到文件"。
--
-- 方案：最早期插件（priority 1）给这几个函数统一套转码壳——路径/命令含非
-- ASCII 字节时先 UTF-8→GBK 再交给底层；纯 ASCII 直通（零开销）。
-- 注意：encoding 库签名是 convert(目标编码, 源编码, 字符串)，目标在前！
-- ---------------------------------------------------------------------------
local core = require "core"

local ok_enc, enc = pcall(require, "libraries.encoding")
if not ok_enc then
  core.log.warn("utf8_windows: 编码库不可用，中文路径修复未生效")
  return
end

local function has_high(s)
  return s:find("[\128-\255]", 1) ~= nil
end

-- UTF-8 → GBK（签名目标在前）
local function to_gbk(s)
  if type(s) ~= "string" or not has_high(s) then return s end
  local ok, res = pcall(enc.convert, "GBK", "UTF-8", s, { strict = false })
  if ok and type(res) == "string" and #res > 0 then
    return res
  end
  return s
end

-- 1) io.open：编辑器内部打开(Doc:load)与保存(Doc:save)的唯一入口
local raw_io_open = io.open
io.open = function(path, mode)
  return raw_io_open(to_gbk(path), mode)
end

-- 2) os.remove：删除文件（含中文名）
local raw_os_remove = os.remove
os.remove = function(path)
  return raw_os_remove(to_gbk(path))
end

-- 3) os.execute：命令行整体转码（ASCII 部分不受影响）
local raw_os_execute = os.execute
os.execute = function(cmd)
  return raw_os_execute(to_gbk(cmd))
end

-- 4) system.exec：外部打开（start/ShellExecute），修"找不到文件"弹窗
local raw_system_exec = system.exec
system.exec = function(cmd)
  return raw_system_exec(to_gbk(cmd))
end
