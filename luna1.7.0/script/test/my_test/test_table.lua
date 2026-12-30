function tbl()
    sleep(10)
    local c = char or {}
    local p = pet[0]
    con('============ smoke ============')
    con('char   family='..c.family..'  ch='..c.channel..'  ride='..c.lowsride)
    con('pet0   '..((p and p.valid) and (p.name..' Lv'..p.level..' skill='..(p.skill and p.skill.n or 0)) or 'EMPTY'))
    con('magic  n='..(magic and magic.n or '?')..'     skill n='..(skill and skill.n or '?'))
    con('item9  '..((item[9] and item[9].name) or '-'))
    con('bag    item='..bag.item.n..'   pet='..bag.pet.n)
    con('chat   n='..(chat and chat.n or '?')..'  |  '..string.sub(((chat and chat[1]) or '-'), 1, 40))
    con('unit   单位成员数: '..unit.n)
    con('team   队伍成员数: '..team.n)
    con('battle '..tostring(isbattle()))
end

tbl()