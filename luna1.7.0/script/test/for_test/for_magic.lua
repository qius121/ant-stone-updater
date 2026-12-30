for i = 0, 8 do
    local m = magic[i]
    if m then
        con(string.format("[magic %d] name=%s mp=%d field=%d target=%d dtf=%d memo=%s",
            i, m.name, m.mp, m.field, m.target, m.deadtargetflag, m.memo))
    end
end
con("学会魔法数:" .. magic.n)