-- pet 表测试
clear()
for i = 0, 4 do
    local p = pet[i]
    if p then
        con(string.format("[pet %d] name=%s fname=%s lv=%d hp=%d/%d atk=%d def=%d agi=%d",
            i, p.name or "?", p.fname, p.level or 0,
            p.hp or 0, p.maxhp or 0, p.atk or 0, p.def or 0, p.agi or 0))
        con(string.format("[pet %d] earth=%d water=%d fire=%d wind=%d maxskill=%d trn=%d rideflg=%d",
            i, p.earth or 0, p.water or 0, p.fire or 0, p.wind or 0,
            p.maxskill or 0, p.trn or 0, p.rideflg or 0))
    end
end
-- con(pet)  -- 完整原始 con