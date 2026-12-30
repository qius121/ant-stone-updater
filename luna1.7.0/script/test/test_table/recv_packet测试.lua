-- recv_packet 自检
-- 全局字符串 = 最新一条已解码的收包, 格式 "funcid;field1;field2;...;checksum"
-- 用法: 任意时刻运行, 最好多跑几次看是否随收包变化
local s = tostring(recv_packet)
con('recv_packet = ' .. s)
con(string.format('-- 长度 %d 字节, 首段(funcid) = %s', #s, tostring(s:match('^([^;]*)'))))
