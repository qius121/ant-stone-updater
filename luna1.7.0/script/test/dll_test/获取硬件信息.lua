
-- test09.lua
package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
cls()
clear()
cout('===== 获取: CPU 内存 主板 硬盘 网卡 信息 =====')
local cpu = win.get_system_info()
cout("\n============ CPU完整信息 ============")
cout("CPU逻辑核心数: "..cpu.dwNumberOfProcessors)
cout("处理器架构编号: "..cpu.wProcessorArchitecture)
cout("处理器类型: "..cpu.dwProcessorType)
cout("内存页大小: "..cpu.dwPageSize)
cout("CPU掩码: "..cpu.dwActiveProcessorMask)
cout("内存分配粒度: "..cpu.dwAllocationGranularity)
cout("处理器等级: "..cpu.wProcessorLevel)
cout("处理器修订号: "..cpu.wProcessorRevision)

cout("\n============ 内存信息 ============")
local mem = win.get_memory_status()
local totalRamGB = mem.ullTotalPhys / (1024*1024*1024)
local availRamGB = mem.ullAvailPhys / (1024*1024*1024)
cout(string.format("总物理内存: %.2f GB", totalRamGB))
cout(string.format("可用物理内存: %.2f GB", availRamGB))
cout("总虚拟内存: "..mem.ullTotalVirtual)

cout("\n============ 主板信息 ============")
local smb = win.get_smbios_info()
cout("BIOS序列号: "..(smb.bios_serial or "【无/未填写】"))
cout("主板序列号: "..(smb.board_serial or "【无/未填写】"))

local disks = win.get_physical_disk_sn()
cout("\n====硬盘物理序列号（必须管理员运行）====")
for k,sn in pairs(disks) do
    cout(k.." = "..sn)
end
cout("\n============ 网卡MAC地址 ============")
local macs = win.get_mac_address()
for desc,mac in pairs(macs) do
    cout('网卡品牌: '..desc)
    cout("MAC 地址: "..mac)
end
