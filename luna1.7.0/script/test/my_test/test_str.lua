require('str')
clear()
con('char.map = ' , char.map)
con('isbattle() = ' , isbattle())
con('battle.inbattle = ' , battle.inbattle)
local s = str:init(' Hi, 我18岁了, 我喜欢ＬＵＡ, 喜欢PY和cpp ')
con(s[9])      -- 下标访问字符串值
con(s['6:23:8']) -- 截取字符串
con(s.idx('我')) -- 获取索引值
con(s.self)   -- 访问字符串值
con(s.split(',')) -- 按逗号,分割
con(s.len()) -- 字符串长度
con(s.rev().self) -- 反转字符串
con(s.nums()) -- 获取数字组
con(s.find('我')) -- 查找单字符索引
con(s.trim().self) -- 去掉首尾空格
con(s.trims().self) -- 去掉所有空格
con(s.rplace('我', '他').self) -- 替换字符串
con(s.tohalf().self) -- 全角转半角
con(s.tofull().self) -- 半角转全角
con(s.count('我')) -- 统计字符出现次数
con(s.left(35, '*').self) -- 按数量左对齐字符串,不足用空格填充
con(s.right(35, '*').self) -- 按数量右对齐字符串,不足用空格填充
con(s.center(35, '*').self) -- 按数量居中字符串,不足用空格填充
con(s.swapc().self) -- 字符串中的所有字符大小写互换