con('---=====遍历队伍=====---')
for i = 0, 4 do
    local t = team[i]
    if t then
        cout(string.format("[team %d] name=%s lv=%d hp=%d/%d mp=%d",
            i, t.name, t.level, t.hp, t.maxhp, t.mp))
    end
end
con("队伍人数:" .. team.n)