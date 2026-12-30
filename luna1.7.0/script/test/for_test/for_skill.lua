clear()
con('---=====遍历宠物技能=====---')
for pn = 0, 4 do
    local p = pet[pn]
    if p and p.skill then
        for s = 0, 6 do
            local sk = p.skill[s]
            if sk then
                con(string.format("[pet%d skill%d] id=%d name=%s",
                pn, s, sk.skillid, sk.name))
            end
        end
    end
end
con('---=====遍历人物技能=====---')
for i = 0, (skill.n or 0) - 1 do
    local s = skill[i]
    if s and s.name != '' then
        con(string.format("[skill %d] id=%d name=%s lv=%d mp=%d",
        i, s.skillid, s.name, s.level, s.costmp))
    end
end

