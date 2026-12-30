-- 新建lua脚本（UTF-8 编码，直接写中文就行）

i = 0
::start::
if i %2 == 0 then
    usr_id,usr_psw='002','000'
else
    usr_id,usr_psw='001','000'
end
host,sub,per=0,1,0
addr_game,addr_world=0x4630DF0,0x4630DD8
addr_acct,addr_psw=0x454F278,0x455AA58


set('自动登陆',0)
writeint(addr_world, 7)
writeint(addr_game, 0)
sleep(500)
writestr(addr_acct, usr_id)
writestr(addr_psw, usr_psw)
set('主机',host)
set('副机',sub)
set('人物',per)
sleep(500)
repeat
    sleep(300)
until  set('自动登陆',1)
repeat
ge = peek(addr_game, 'u8')
wd = peek(addr_world, 'u8')
ret = ge+wd
	sleep(100)
until ret ==12 or ret == 13
cout('登录游戏成功, 5秒后换号')
sleep(5000)
i = i + 1
goto start




