-- ASC <-> Lua 按名变量互通自测
-- 用法: 先跑 ascvar_test.asc 看 ASC 侧, 再跑本脚本看 Lua 侧

n1 = 123
con('lua num ->', n1)

s1 = 'abc'
con('lua str ->', s1)

s1 = nil
con('lua nil ->', s1)
