-- mod-version:3
-- ASSA 代码补全 + 提示 + 智能缩进/格式化
do -- 加载标记（排障用）：文件执行到此处会写 "top"
  local f = io.open(USERDIR .. PATHSEP .. "menu_debug.txt", "w")
  if f then f:write("top\n") f:close() end
end
local ASSA_STEP = 0
local function dbg(msg)
  ASSA_STEP = ASSA_STEP + 1
  local fp = io.open(USERDIR .. PATHSEP .. "menu_debug.txt", "a")
  if fp then fp:write(ASSA_STEP, ":", msg, "\n") fp:close() end
end
local core = require "core"
dbg("req core")
local command = require "core.command"
dbg("req 1")
local config = require "core.config"
dbg("req 2")
local keymap = require "core.keymap"
dbg("req 3")
local common = require "core.common"
dbg("req 4")
local DocView = require "core.docview"
dbg("req 5")
local Doc = require "core.doc"
dbg("req 6")
local RootView = require "core.rootview"
dbg("req 7")
local style = require "core.style"
dbg("req 8")
local ContextMenu = require "core.contextmenu"
dbg("req 10")
local autocomplete = require "plugins.autocomplete"
dbg("req 11")
dbg("req-ok")

config.plugins.autocomplete.min_len = 1
config.plugins.autocomplete.max_height = 8

-------------------------------------------------------------
dbg("s1 api")
-- 1) Lua API 词典（带用法/参数/简介提示）
-------------------------------------------------------------
local API = {
  ["print"] = { info = "打印", desc = "print(...)\n参数: 任意值\n简介: 输出到控制台" },
  -- Luna 内置（指令树速查表未收录的条目兜底；luna=true = 来源按 Luna API 标注）
  ["con"] = { info = "控制台", luna = true,
    desc = "con(...)\n参数: 任意值\n简介: 打到 Luna 控制台窗口（附调试输出），"
      .. "参数间两空格、末尾换行，不进游戏屏" },
  ["pairs"] = { info = "遍历", desc = "pairs(t)\n参数: table\n简介: 遍历表, 返回迭代器" },
  ["ipairs"] = { info = "遍历", desc = "ipairs(t)\n参数: table\n简介: 按下标1..n顺序遍历" },
  ["type"] = { info = "类型", desc = "type(v)\n简介: 返回值类型字符串" },
  ["tostring"] = { info = "转换", desc = "tostring(v)\n简介: 转为字符串" },
  ["tonumber"] = { info = "转换", desc = "tonumber(s[, base])\n简介: 转为数字" },
  ["require"] = { info = "模块", desc = "require(mod)\n简介: 加载模块(只加载一次)" },
  ["error"] = { info = "错误", desc = "error(msg[, level])\n简介: 抛出错误" },
  ["assert"] = { info = "断言", desc = "assert(v[, msg])\n简介: v为假则报错" },
  ["pcall"] = { info = "保护", desc = "pcall(f, ...)\n简介: 安全调用, 返回 ok, 结果" },
  ["xpcall"] = { info = "保护", desc = "xpcall(f, handler, ...)\n简介: 带错误处理的调用" },
  ["select"] = { info = "选择", desc = "select(n, ...)\n简介: 返回第n个起的参数" },
  ["setmetatable"] = { info = "元表", desc = "setmetatable(t, mt)\n简介: 设置表的元表" },
  ["getmetatable"] = { info = "元表", desc = "getmetatable(t)\n简介: 获取元表" },
  ["rawget"] = { info = "原生", desc = "rawget(t, k)\n简介: 不走元表直接取值" },
  ["rawset"] = { info = "原生", desc = "rawset(t, k, v)\n简介: 不走元表直接设值" },
  ["collectgarbage"] = { info = "GC", desc = "collectgarbage(opt)\n简介: 控制垃圾回收" },
  ["dofile"] = { info = "执行", desc = "dofile(path)\n简介: 执行Lua文件" },
  ["loadfile"] = { info = "加载", desc = "loadfile(path)\n简介: 编译Lua文件为函数" },
  ["load"] = { info = "加载", desc = "load(chunk)\n简介: 编译字符串为函数" },
  ["next"] = { info = "遍历", desc = "next(t[, k])\n简介: 取下一个键值对" },
  ["unpack"] = { info = "展开", desc = "unpack(t)\n简介: 表展开为多返回值" },
  ["os.time"] = { info = "时间", desc = "os.time()\n简介: 当前时间戳(秒)" },
  ["os.clock"] = { info = "时间", desc = "os.clock()\n简介: 程序运行秒数(高精度)" },
  ["os.date"] = { info = "时间", desc = "os.date(fmt[, t])\n简介: 格式化时间" },
  ["os.difftime"] = { info = "时间", desc = "os.difftime(t2, t1)\n简介: 两时间差(秒)" },
  ["os.execute"] = { info = "系统", desc = "os.execute(cmd)\n简介: 执行系统命令" },
  ["os.getenv"] = { info = "系统", desc = "os.getenv(name)\n简介: 获取环境变量" },
  ["os.remove"] = { info = "文件", desc = "os.remove(path)\n简介: 删除文件" },
  ["os.rename"] = { info = "文件", desc = "os.rename(old, new)\n简介: 重命名/移动" },
  ["os.exit"] = { info = "系统", desc = "os.exit([code])\n简介: 退出程序" },
  ["string.len"] = { info = "字符串", desc = "string.len(s)\n简介: 字节长度" },
  ["string.sub"] = { info = "字符串", desc = "string.sub(s, i[, j])\n简介: 截取子串" },
  ["string.find"] = { info = "字符串", desc = "string.find(s, pat[, init])\n简介: 查找模式位置" },
  ["string.match"] = { info = "字符串", desc = "string.match(s, pat)\n简介: 匹配并返回捕获" },
  ["string.gmatch"] = { info = "字符串", desc = "string.gmatch(s, pat)\n简介: 全局迭代匹配" },
  ["string.gsub"] = { info = "字符串", desc = "string.gsub(s, pat, repl[, n])\n简介: 替换, 返回新串和次数" },
  ["string.format"] = { info = "字符串", desc = "string.format(fmt, ...)\n简介: 格式化, 同C的sprintf" },
  ["string.rep"] = { info = "字符串", desc = "string.rep(s, n)\n简介: 重复n次" },
  ["string.reverse"] = { info = "字符串", desc = "string.reverse(s)\n简介: 反转" },
  ["string.lower"] = { info = "字符串", desc = "string.lower(s)\n简介: 转小写" },
  ["string.upper"] = { info = "字符串", desc = "string.upper(s)\n简介: 转大写" },
  ["string.byte"] = { info = "字符串", desc = "string.byte(s[, i])\n简介: 取字节码" },
  ["string.char"] = { info = "字符串", desc = "string.char(...)\n简介: 字节码转字符串" },
  ["table.insert"] = { info = "表", desc = "table.insert(t, [pos,] v)\n简介: 插入元素" },
  ["table.remove"] = { info = "表", desc = "table.remove(t[, pos])\n简介: 删除并返回元素" },
  ["table.concat"] = { info = "表", desc = "table.concat(t[, sep])\n简介: 拼接为字符串" },
  ["table.sort"] = { info = "表", desc = "table.sort(t[, cmp])\n简介: 原地排序" },
  ["table.unpack"] = { info = "表", desc = "table.unpack(t[, i[, j]])\n简介: 展开为多返回值" },
  ["math.floor"] = { info = "数学", desc = "math.floor(x)\n简介: 向下取整" },
  ["math.ceil"] = { info = "数学", desc = "math.ceil(x)\n简介: 向上取整" },
  ["math.abs"] = { info = "数学", desc = "math.abs(x)\n简介: 绝对值" },
  ["math.max"] = { info = "数学", desc = "math.max(...)\n简介: 最大值" },
  ["math.min"] = { info = "数学", desc = "math.min(...)\n简介: 最小值" },
  ["math.sqrt"] = { info = "数学", desc = "math.sqrt(x)\n简介: 平方根" },
  ["math.random"] = { info = "数学", desc = "math.random([m[, n]])\n简介: 随机数" },
  ["math.randomseed"] = { info = "数学", desc = "math.randomseed(n)\n简介: 设随机种子" },
  ["math.fmod"] = { info = "数学", desc = "math.fmod(x, y)\n简介: 取余" },
  ["math.huge"] = { info = "数学", desc = "简介: 无穷大常量" },
  ["math.pi"] = { info = "数学", desc = "简介: 圆周率常量" },
  ["coroutine.create"] = { info = "协程", desc = "coroutine.create(f)\n简介: 创建协程" },
  ["coroutine.resume"] = { info = "协程", desc = "coroutine.resume(co, ...)\n简介: 恢复协程" },
  ["coroutine.yield"] = { info = "协程", desc = "coroutine.yield(...)\n简介: 挂起协程" },
  ["io.open"] = { info = "IO", desc = "io.open(path[, mode])\n简介: 打开文件, 失败返回nil" },
  ["io.read"] = { info = "IO", desc = "io.read([fmt])\n简介: 从输入读取" },
  ["io.write"] = { info = "IO", desc = "io.write(...)\n简介: 写到输出" },
  ["io.close"] = { info = "IO", desc = "io.close([f])\n简介: 关闭文件" },
  ["io.lines"] = { info = "IO", desc = "io.lines([path])\n简介: 按行迭代" },
  ["module_base"] = { info = "Luna", luna = true, desc = "module_base(...)\n示例: base = module_base()\n获取模块基址" },
  ["peek"] = { info = "Luna", luna = true, desc = "peek(...)\n示例: hp = peek(base + 0x1234, 'i32')\n读取内存" },
  ["poke"] = { info = "Luna", luna = true, desc = "poke(...)\n示例: poke(base + 0x6789, 9999, 'i32')\n写入内存" },
  ["send"] = { info = "Luna", luna = true, desc = "send(...)\n示例: send(48, 33)\n发送封包" },
  ["redirect"] = { info = "Luna", luna = true, desc = "redirect(...)\n示例: redirect('H|12')\n下一条人物战斗指令改用 cmd（一次性，15秒过期，''=清空）" },
  ["redirect_pet"] = { info = "Luna", luna = true, desc = "redirect_pet(...)\n示例: redirect_pet('W|0|12')\n下一条宠物战斗指令改用 cmd（同上）" },
  ["redirected"] = { info = "Luna", luna = true, desc = "redirected(...)\n示例: if redirected() > 0\n已实际改道发出的回合数（回合计数器）" },
  ["sleep"] = { info = "Luna", luna = true, desc = "sleep(...)\n示例: sleep(1000)\n延迟毫秒" },
  ["cls"] = { info = "Luna", luna = true, desc = "cls(...)\n示例: cls()\n清除屏幕消息" },
  ["exit"] = { info = "Luna", luna = true, desc = "exit(...)\n示例: exit()\n无条件结束脚本线程（含寻路），控制台提示 [Luna] exit() 结束脚本" },
  ["cout"] = { info = "Luna", luna = true, desc = "cout(...)\n示例: cout('hp:', hp, unit)\n输出到游戏屏幕（随机色，支持表）" },
  ["unit"] = { info = "Luna", luna = true, desc = "unit(...)\n示例: unit[12045] / unit:find('医生')\n周围单位表（动态更新）" },
  ["unit:find"] = { info = "Luna", luna = true, desc = "unit:find(...)\n示例: local u = unit:find('卡卡西')\n按名称模糊 / ID 精确查找单位" },
  ["unit.n"] = { info = "Luna", luna = true, desc = "unit.n(...)\n示例: cout(unit.n) / cout(#unit)\n获取 unit 表单位总数（统一约定见 §9.3）" },
  ["npc"] = { info = "Luna", luna = true, desc = "npc(...)\n示例: npc[16056]\n固定 NPC 表（只读，持久化）" },
  ["item"] = { info = "Luna", luna = true, desc = "item(...)\n示例: item:find('弓')\n物品表（装备+背包，24格）" },
  ["bag"] = { info = "Luna", luna = true, desc = "bag(...)\n示例: bag.item:find('弓')\n随身仓表（bag.item 60 格 / bag.pet 50 格）" },
  ["map"] = { info = "Luna", luna = true, desc = "map(...)\n示例: cout(map.id, map.width, map.x)\n地图表（46C封包驱动）" },
  ["recv_packet"] = { info = "Luna", luna = true, desc = "recv_packet(...)\n示例: cout(recv_packet)\n最新解码的收包数据字符串" },
  ["readint"] = { info = "Luna", luna = true, desc = "readint(...)\n示例: val = readint(0x5676AC)\n读内存4字节整数" },
  ["readbyte"] = { info = "Luna", luna = true, desc = "readbyte(...)\n示例: v = readbyte(0x462E3D8)\n读内存2字节有符号整数（同 SaSH short）" },
  ["readstr"] = { info = "Luna", luna = true, desc = "readstr(...)\n示例: s = readstr(0x5676FD, 50)\n读内存字符串，指定长度，GBK→UTF-8" },
  ["writeint"] = { info = "Luna", luna = true, desc = "writeint(...)\n示例: writeint(0x1234, 999)\n写内存4字节整数" },
  ["writestr"] = { info = "Luna", luna = true, desc = "writestr(...)\n示例: writestr(0x5676FD, '你好')\n写内存字符串，UTF-8→GBK" },
  ["gbk2utf8"] = { info = "Luna", luna = true, desc = "gbk2utf8(...)\n示例: u8 = gbk2utf8(gbk_str)\nGBK 字符串转 UTF-8" },
  ["utf82gbk"] = { info = "Luna", luna = true, desc = "utf82gbk(...)\n示例: gbk = utf82gbk(u8_str)\nUTF-8 字符串转 GBK" },
  ["isdialog"] = { info = "Luna", luna = true, desc = "isdialog(...)\n示例: if isdialog() then\n判断是否有对话框打开" },
  ["hasdlg"] = { info = "Luna", luna = true, desc = "hasdlg(...)\n示例: if hasdlg() then\n判断是否有对话框打开（同 isdialog）" },
  ["isdlg"] = { info = "Luna", luna = true, desc = "isdlg(...)\n示例: if isdlg() then\n判断是否有对话框打开（同 isdialog）" },
  ["dialog"] = { info = "Luna", luna = true, desc = "dialog(...)\n示例: dialog.valid / dialog.id\n对话框表（66包驱动）" },
  ["dialog:contains"] = { info = "Luna", luna = true, desc = "dialog:contains(...)\n示例: dialog:contains('确定')\n对话框内容是否包含指定字符串（UTF-8）" },
  ["dialog:close"] = { info = "Luna", luna = true, desc = "dialog:close(...)\n示例: dialog:close()\n清空对话框表所有数据" },
  ["dialog[n]"] = { info = "Luna", luna = true, desc = "dialog[n]\n示例: print(dialog[1])\n访问对话框第 n 行文本（从1开始）" },
  ["move"] = { info = "Luna", luna = true, desc = "move(...)\n示例: move(100, 200)\n游戏内走路（写内存）" },
  ["path.team"] = { info = "Luna", luna = true, desc = "path.team(...)\n示例: if path.team('老四', 8) then con('组上了') end\n自动组队：找对方(名字模糊匹配,子串包含) -> 寻路站到紧贴对方(距离1,隔一格服务端不认) -> 面向 -> 发组队包 -> 等服务端确认。 第2参 time = 寻路超时秒数，默认 5 秒。返回 true/false。" },
  ["path.npc"] = { info = "Luna", luna = true, desc = "path.npc(...)\n示例: path.npc('渔村道具店')\n找 NPC(名字模糊匹配,先找NPC再找玩家) -> 寻路站到它正前方 -> 转向 + 查看(触发对话)。 站位按方向优先级试(服务器给的朝向可能不准): 优先用服务器的dir,其次用朝我这侧,再按离我近。每方向3层x每层3格(正前+左右各一格)。" },
  ["goto_npc"] = { info = "Luna", luna = true, desc = "goto_npc(...)\n示例: goto_npc('猛犸快递', 2011)\n全局函数（不在path下）：查 unit 表找到目标就走到它面前并转向+查看(触发对话)；不受 path.stop 影响" },
  ["path.say"] = { info = "Luna", luna = true, desc = "path.say(...)\n示例: path.say(15, 13, 4, '你好!')\n寻路到 (x,y) -> 可选转向到 dir(绝对方向0-7) -> 发35号包说话。 x,y 必填；dir 缺省则不转向；str 缺省说 'buy'。目标格站不了时自动站到它前面(同 path.npc 规则)。" },
  ["say"] = { info = "Luna", luna = true, desc = "say(...)\n示例: say('你好', 5, 3)   /   say('你好')\n游戏内说话（发包35）。text 不传默认 'buy'，color 不传随机0-9，area 不传默认0(附近)。 area: 0=附近 1=家族 2=队伍 3=世界。 ----------------------------------------------------------------- PATH=luna_api->系统->timer 示例: local t = timer(); print(t.str) 计时器，.hour/.min/.sec/.ms/.str" },
  ["clear"] = { info = "Luna", luna = true, desc = "clear(...)\n示例: clear()\n清空 Luna 控制台窗口屏幕" },
  ["print('/lua:文件名')"] = { info = "Luna", luna = true, desc = "print('/lua:文件名')\n示例: print('/lua:go_out')\nasc 端触发：启动 <工具根>\\script\\文件名.lua（同款管道语义，忙则提示，详见 §42）" },
  ["send(38,2)"] = { info = "Luna", luna = true, desc = "send(38,2)\n示例: send(38,2)\nasc 里直接写 Lua 语句（混编，详见 §42）" },
  ["log.error"] = { info = "Luna", luna = true, desc = "log.error(...)\n示例: log.error('找不到目标')\n彩色日志: 错误(亮红)。级别过滤 log.level = 数字, 只显示级别<=它的" },
  ["log.warn"] = { info = "Luna", luna = true, desc = "log.warn(...)\n示例: log.warn('血量偏低')\n彩色日志: 警告(亮黄)" },
  ["log.info"] = { info = "Luna", luna = true, desc = "log.info(...)\n示例: log.info('hp = ' .. hp)\n彩色日志: 普通信息(亮青)。格式和 con() 一致, 表格自动展开" },
  ["log.debug"] = { info = "Luna", luna = true, desc = "log.debug(...)\n示例: log.debug('调试信息')\n彩色日志: 调试信息(亮白)" },
  ["char"] = { info = "Luna", luna = true, desc = "char(...)\n示例: cout(char.name, char.lv, char.x)\n人物属性表（进图后建）" },
  ["pet"] = { info = "Luna", luna = true, desc = "pet(...)\n示例: cout(pet[0].name)\n宠物表（5 槽 0..4）" },
  ["equip"] = { info = "Luna", luna = true, desc = "equip(...)\n示例: cout(equip[0][2].name)\n宠物装备表（equip[宠0-4][格0-6]）" },
  ["pequip"] = { info = "Luna", luna = true, desc = "pequip(...)\n示例: pequip(0, '不错的爪子')\n给宠穿装备（按背包格9-23或模糊名找物，发协议127），可带第3参 memo" },
  ["puequip"] = { info = "Luna", luna = true, desc = "puequip(...)\n示例: puequip(0, 2)\n脱宠装（按宠装格0-6或模糊名，回空背包格，返回落到的背包格号）" },
  ["getdaily"] = { info = "Luna", luna = true, desc = "getdaily(...)\n示例: if getdaily() then\n向服务器要任务日志（发121等120），成功整表重建 daily；默认等1500ms，可传超时" },
  ["daily"] = { info = "Luna", luna = true, desc = "daily(...)\n示例: cout(daily[1].name)\n任务日志表（数组1..n，.n 同 #daily），条目 id/name/state/stateText" },
  ["daily:find"] = { info = "Luna", luna = true, desc = "daily:find(...)\n示例: local d = daily:find('水田')\n按名字模糊找任务，返回条目或 nil；同名多条时任一已完成即按已完成" },
  ["daily:state"] = { info = "Luna", luna = true, desc = "daily:state(...)\n示例: cout(daily:state('托马任务'))\n按名字模糊查状态，返回 '已完成'/'进行中'/'无'，没有该名 nil" },
  ["magic"] = { info = "Luna", luna = true, desc = "magic(...)\n示例: magic:find('治疗')\n已学会的魔法表" },
  ["skill"] = { info = "Luna", luna = true, desc = "skill(...)\n示例: skill:has(3)\n人物技能表" },
  ["team"] = { info = "Luna", luna = true, desc = "team(...)\n示例: cout(team[0].name)\n队伍表（5 槽 0..4）" },
  ["chat"] = { info = "Luna", luna = true, desc = "chat(...)\n示例: chat:contains('组队')\n聊天记录表（最近 50 条）" },
  ["game"] = { info = "Luna", luna = true, desc = "game(...)\n示例: if game.state == 'play' then\n会话状态表" },
  ["WORLD"] = { info = "Luna", luna = true, desc = "WORLD(...)\n示例: cout(WORLD(), GAME())\n读状态地址原始值（备用）" },
  ["GAME"] = { info = "Luna", luna = true, desc = "GAME(...)\n示例: cout(WORLD(), GAME())\n读状态地址原始值（备用）" },
  ["TIME"] = { info = "Luna", luna = true, desc = "TIME(...)\n示例: print(TIME())\n在线时长字符串 H:时_M:分_S:秒（退登归0重计）" },
  ["isbattle"] = { info = "Luna", luna = true, desc = "isbattle(...)\n示例: if isbattle() then\n是否战斗中（互为取反）" },
  ["isnormal"] = { info = "Luna", luna = true, desc = "isnormal(...)\n示例: if isbattle() then\n是否战斗中（互为取反）" },
  ["battle"] = { info = "Luna", luna = true, desc = "battle(...)\n示例: battle.enemies[1].hpp\n战场数据表（20位+敌我+回合，每个 BC 刷新）" },
  ["path.find"] = { info = "Luna", luna = true, desc = "path.find(...)\n示例: local p = path.find(80, 80)\nA* 寻路（当前坐标 -> 目标），返回路点表；失败 nil, err" },
  ["path.info"] = { info = "Luna", luna = true, desc = "path.info(...)\n示例: cout(path.info().road)\n当前图寻路信息（尺寸/路格/连通/缓存来源）" },
  ["path.gen"] = { info = "Luna", luna = true, desc = "path.gen(...)\n示例: path.gen()\n强制重生成该图 .luna 缓存（改配置不重启用）" },
  ["path.walk"] = { info = "Luna", luna = true, desc = "path.walk(...)\n示例: path.walk(80,80)\n走路执行器：自动节奏/等战斗/过传点跨图，跑完 cb(ok, why)，后三参可省；横跨多图的长途用 path.map" },
  ["path.map"] = { info = "Luna", luna = true, desc = "path.map(...)\n示例: path.map(1013, 14, 18, cb)\n跨图长途：按 cross_warp 边表最少过图规划，自动逐段过图到目标图（走到传点->等换图->核对落图->下一段）；屏显路线图链与失败原因+提示；state() 期间返回 'route'" },
  ["path.opt"] = { info = "Luna", luna = true, desc = "path.opt(...)\n示例: path.opt(8, 50)\n设全局默认步长/步延迟（path.map / path.walk 省略对应参数时使用）；详见 §40.4c" },
  ["path.state"] = { info = "Luna", luna = true, desc = "path.state(...)\n示例: cout(path.state())\n走路状态：'idle'/'walk'/'route'(跨图推进中)/'paused'" },
  ["path.down"] = { info = "Luna", luna = true, desc = "path.down(...)\n示例: path.down(-1, cb)\n预生成寻路缓存：单图同步；-1 全量异步 cb(ok, msg)" },
  ["path.stop"] = { info = "Luna", luna = true, desc = "path.stop(...)\n示例: path.stop()\n手动停止当前寻路：立即终态，cb 收 false,'手动停止'" },
  ["path.ispass"] = { info = "Luna", luna = true, desc = "path.ispass(...)\n示例: path.ispass(80, 80)\n当前图某格是否可通行：返回 'pass'/'fail' + 地表号 sG + 物件号 sO（排障用，§40.8）" },
  ["set"] = { info = "Luna", luna = true, desc = "set(...)\n示例: set('战斗物品补气', 30)\n直写 assa 战斗设置控件（全程不开窗），返回回读校验结果。详见 Set_API.html" },
  ["saveset"] = { info = "Luna", luna = true, desc = "saveset(...)\n示例: saveset('我的配置.SET')\n保存 assa 全部设置为 .SET 文件（默认 set\\ 目录）。详见 Set_API.html" },
  ["loadset"] = { info = "Luna", luna = true, desc = "loadset(...)\n示例: loadset('我的配置.SET')\n从 .SET 文件读回 assa 设置（整体覆盖）。详见 Set_API.html" },
  ["doasc"] = { info = "Luna", luna = true, desc = "doasc(...)\n示例: doasc('print 你好')\n让 assa 执行一段 asc 代码（多行，UTF-8 自动转 GBK），返回 true 或 false,原因（详见 §43）" },
  ["runasc"] = { info = "Luna", luna = true, desc = "runasc(...)\n示例: runasc('run_lua')\n让 assa 执行 <assa根>\\脚本\\名.asc（名字可带/不带 .asc），返回 true 或 false,原因（详见 §43）" },
  ["dlg"] = { info = "Luna", luna = true, desc = "dlg(...)\n示例: dlg('第一行', 'OK|CANCEL', 0)\n游戏内造对话框（数据自动进 @[对话.N]）；带第4参=阻塞等点击：点到返回表，超时 nil（详见 §44）" },
  ["close"] = { info = "Luna", luna = true, desc = "close(...)\n示例: close()\n销毁当前对话框，返回 true[,路径] 或 false,原因（详见 §44）" },
  ["btn"] = { info = "Luna", luna = true, desc = "btn(...)\n示例: btn('确定') / btn('#输入内容')\n点击对话框按钮并自动关窗（自定义窗只关不发包），返回 true[,路径] 或 false,原因（详见 §44）" },
  ["timer"] = { info = "Luna", luna = true, desc = "timer(...)\n示例: local t = timer(); print(t.str)\n计时器，.hour/.min/.sec/.ms/.str" },
}
-- 关键字补全（带一句功能说明，悬浮提示里显示）
-- 说明按"简单直观"写：一眼看出这个关键字干什么。
local KEYWORD_DESC = {
  ["function"] = "定义函数\n用法: function 名(参数) ... end",
  ["local"]    = "定义局部变量\n用法: local 名 = 值",
  ["if"]      = "条件判断\n用法: if 条件 then ... end",
  ["then"]    = "if / elseif 的分支开始",
  ["else"]    = "if 的 else 分支（条件不成立时走这里）",
  ["elseif"]  = "if 的 elseif 分支（可多个，按顺序判）",
  ["end"]     = "结束一个代码块（if / for / function ...）",
  ["for"]     = "循环\n用法: for i = 初值, 终值 [, 步长] do ... end\n      或 for k, v in pairs(表) do ... end",
  ["while"]   = "当条件成立时循环\n用法: while 条件 do ... end",
  ["do"]      = "开始一个循环体（for / while 后面跟它）",
  ["repeat"]  = "先执行再判断的循环（至少跑一次）\n用法: repeat ... until 条件",
  ["until"]   = "repeat 循环的结束条件（条件成立才停）",
  ["return"]  = "结束函数并返回值\n用法: return 值",
  ["break"]   = "立刻跳出当前循环",
  ["not"]     = "逻辑取反\n用法: not 条件",
  ["and"]     = "逻辑与（两边都成立才成立）",
  ["or"]      = "逻辑或（有一边成立就成立）",
  ["nil"]     = "空值（没有值）",
  ["true"]    = "真",
  ["false"]   = "假",
  ["in"]      = "for 循环里遍历表：for k, v in pairs(表) do",
  ["self"]    = "当前对象自己（方法里用）",
  ["goto"]    = "跳到标签处（配 label 用）",
}
for k, d in pairs(KEYWORD_DESC) do
  API[k] = API[k] or { info = "关键字", desc = d }
end

autocomplete.add { name = "assa-lua", files = "%.lua$", items = API }

-- 编辑器自身的命令（theme-set/trim-whitespace 等）对写脚本没用，不再进补全表；
-- 如需恢复，取消下面 [[ ]] 注释即可
--[[
core.add_thread(function()
  coroutine.yield(0.5)
  local items = {}
  for name, cmd in pairs(command.map) do
    items[name] = { info = "命令", desc = command.prettify_name(name) }
  end
  autocomplete.add { name = "assa-cmds", files = ".*", items = items }
end)
]]

-------------------------------------------------------------
dbg("s2 tab")
-- 2) 补全确认只用 Tab（内置已绑定）；空格不参与确认
-------------------------------------------------------------

-------------------------------------------------------------
dbg("s3 mask")
-- 3) Lua 掩码扫描：把字符串/注释替换成等长空格，得到"纯代码"行
--    state: { long = "]]"或"]====="或nil, s = "--[["状态等 }
-------------------------------------------------------------
local function mask_line(line, st)
  st = st or {}
  local out, i, n = {}, 1, #line
  if st.block then -- 处于 --[[ ]] 或 [[ ]] 块内
    local close = line:find(st.block, 1, true)
    if close then
      for _ = close, n do out[#out + 1] = " " end
      st.block = nil
      -- 块结束后剩余部分继续正常扫描（简化：直接当代码返回）
      return table.concat(out), st
    else
      return string.rep(" ", n), st
    end
  end
  while i <= n do
    local c = line:sub(i, i)
    if st.str then -- 行内字符串
      if c == "\\" then
        out[#out + 1], out[#out + 1] = " ", " "
        i = i + 2
      elseif c == st.str then
        out[#out + 1] = " "
        st.str = nil
        i = i + 1
      else
        out[#out + 1] = " "
        i = i + 1
      end
    elseif c == "-" and line:sub(i + 1, i + 1) == "-" then
      -- 注释开头：判断是否长注释 --[[ / --[==[
      local eq = line:match("^%[(=*)%[", i + 2)
      if eq then
        st.block = "]" .. eq .. "]"
        for _ = i, n do out[#out + 1] = " " end
        i = n + 1
      else
        for _ = i, n do out[#out + 1] = " " end
        i = n + 1
      end
    elseif c == '"' or c == "'" then
      st.str = c
      out[#out + 1] = " "
      i = i + 1
    else
      local eq = line:match("^%[(=*)%[", i)
      if eq and (i == 1 or not line:sub(i - 1, i - 1):match("[%w_]")) then
        st.block = "]" .. eq .. "]"
        for _ = i, n do out[#out + 1] = " " end
        i = n + 1
      else
        out[#out + 1] = c
        i = i + 1
      end
    end
  end
  return table.concat(out), st
end

local function mask_doc(doc, l1, l2)
  local st, res = nil, {}
  local m
  -- 若从头扫描则重置状态
  for i = 1, (l1 or 1) - 1 do
    m, st = mask_line(doc.lines[i], st)
  end
  st = st or nil
  for i = l1 or 1, l2 or #doc.lines do
    local m
    m, st = mask_line(doc.lines[i], st)
    res[i] = m
  end
  return res, st
end

-------------------------------------------------------------
dbg("s4 newline")
-- 4) 智能换行缩进（Lua）：then/do/()/{} 后换行 +4格；
--    end/until/else/elseif 行换行回退；块结束不缩进
-------------------------------------------------------------
local function esc(s) return (s:gsub("[%(%)%.%%%+%-%*%?%[%]%^%$]", "%%%1")) end

command.add(function()
  local dv = core.active_view
  return dv:extends(DocView), dv
end, {
  ["doc:newline"] = function(dv)
    local doc = dv.doc
    local is_lua = doc.syntax and doc.syntax.name == "Lua"
    local unit = doc:get_indent_string()
    local function dedent(ind)
      if #ind >= #unit and ind:sub(-#unit) == unit then
        return ind:sub(1, #ind - #unit)
      end
      return ind:gsub("%s+$", "")
    end
    for idx, line, col in doc:get_selections(false, true) do
      local cur = doc.lines[line]
      local masked = mask_doc(doc, line, line)[line]
      local before = masked:sub(1, col - 1)
      local rest = masked:sub(col)
      local indent = cur:match("^[\t ]*") or ""
      local tail = before:gsub("%s+$", "")
      local add = 0
      if tail:match("[%(%)%{%}%[%]]$") then
        local last = tail:sub(-1)
        -- 只有未闭合的 ( { [ 后换行才缩进；) 不缩进
        if last == "(" or last == "{" or last == "[" then add = 1 end
      elseif tail:match("%f[%a]then$") or tail:match("%f[%a]do$")
        or tail:match("%f[%a]else$") or tail:match("%f[%a]repeat$")
        or tail:match("%f[%a]function%f[%A]*$") then
        add = 1
      elseif tail:match("%f[%a]end$") or tail:match("%f[%a]until$") then
        add = -1
      end
      local head = masked:match("^[\t ]*([%a]+)")
      if add == 0 and head and (head == "end" or head == "until"
        or head == "else" or head == "elseif") then
        add = -1
      end
      local base = indent
      if add == 1 then base = indent .. unit
      elseif add == -1 then base = dedent(indent) end
      -- 光标后同行跟着 end/until/else/elseif/} ：新行留块内，闭合词独立成行
      local restw = rest:match("^[\t ]*(%a*)")
      if restw == "end" or restw == "until" or restw == "else"
        or restw == "elseif" or rest:match("^[\t ]*%}") then
        if not config.keep_newline_whitespace and cur:match("^%s+$") then
          doc:remove(line, 1, line, math.huge)
        end
        doc:text_input("\n" .. base .. "\n" .. dedent(base), idx)
      else
        if not config.keep_newline_whitespace and cur:match("^%s+$") then
          doc:remove(line, 1, line, math.huge)
        end
        doc:text_input("\n" .. base, idx)
      end
    end
  end,
})

-------------------------------------------------------------
dbg("s5 space")
-- 5) 输入时空格规范：逗号后补1空格；二元运算符前后各1空格
--    （打完第2个操作数后回填）；字符串/注释内不动
-------------------------------------------------------------
local OPS = { ["+"] = true, ["-"] = true, ["*"] = true, ["/"] = true,
  ["<"] = true, [">"] = true, ["="] = true, ["%"] = true, ["^"] = true }

local raw_dvi = DocView.on_text_input
DocView.on_text_input = function(self, text, ...)
  local doc = self.doc
  local handled = false
  pcall(function()
    if doc.syntax and doc.syntax.name == "Lua" and text and #text == 1 then
      local line, col = doc:get_selection()
      local cur = doc.lines[line]
      local masked = mask_doc(doc, line, line)[line]
      local real_p, mask_p = cur:sub(col - 1, col - 1), masked:sub(col - 1, col - 1)
      local in_str = (mask_p == " " and real_p ~= " ")
      if not in_str then
        if text == "," then
          local nxt = cur:sub(col, col)
          if nxt == "" or nxt:match("%s") or nxt == ")" then
            doc:text_input(", ")
            handled = true
          end
        elseif OPS[text] then
          local comment = (mask_p == " " and real_p ~= " " and real_p ~= "")
          if not comment then
            local j = col - 2
            while j >= 1 and masked:sub(j, j):match("%s") do j = j - 1 end
            local pn = masked:sub(j, j)
            local after_op = real_p:match("[%+%-%*/%%<>=~^#]") ~= nil
            local unary = (text == "-" or text == "+")
              and (pn == "" or pn:match("[%(%[%{,=<>+%-%*/%%%%^#]"))
            if not after_op and not unary and real_p ~= "" and not real_p:match("%s") then
              doc:text_input(" " .. text .. " ")
              handled = true
            end
          end
        end
      end
    end
  end)
  if handled then return end
  raw_dvi(self, text, ...)
end

-------------------------------------------------------------
dbg("s6 format")
-- 6) 格式化命令 code:format（Shift+Alt+F）
--    整理缩进(块深度) + 运算符/逗号空格 + 去行尾空白
-------------------------------------------------------------
local function format_line_spacing(real, masked)
  local n = #masked
  local ins = {}
  local i = 1
  local VAL = "[%w%)%]%}\"\']"
  while i <= n do
    local m, c2, op, oplen = masked, masked:sub(i, i + 1), nil, 1
    if c2 == "==" or c2 == "~=" or c2 == "<=" or c2 == ">=" then
      op = c2; oplen = 2
    else
      local c = m:sub(i, i)
      if c == "+" or c == "-" or c == "*" or c == "/" or c == "<"
        or c == ">" or c == "^" or c == "%" or c == "=" then
        op = c
      end
    end
    if op then
      local j = i - 1
      while j >= 1 and m:sub(j, j):match("%s") do j = j - 1 end
      local before = m:sub(j, j)
      local k = i + oplen
      while k <= n and m:sub(k, k):match("%s") do k = k + 1 end
      local after = m:sub(k, k)
      if before:match(VAL) and after:match(VAL) then
        if i > 1 and not m:sub(i - 1, i - 1):match("%s") then
          ins[#ins + 1] = { i, " " } -- 运算符前补空格
        end
        if not m:sub(i + oplen, i + oplen):match("%s") then
          ins[#ins + 1] = { i + oplen, " " } -- 运算符后补空格
        end
      end
      i = i + oplen
    else
      i = i + 1
    end
  end
  for idx = 1, n do -- 逗号后补1空格
    if masked:sub(idx, idx) == "," then
      local nxt = masked:sub(idx + 1, idx + 1)
      if nxt ~= "" and not nxt:match("%s") and nxt ~= ")" then
        ins[#ins + 1] = { idx + 1, " " }
      end
    end
  end
  table.sort(ins, function(a, b) return a[1] > b[1] end)
  local s = real
  for _, v in ipairs(ins) do
    s = s:sub(1, v[1] - 1) .. v[2] .. s:sub(v[1])
  end
  return s
end

command.add(function()
  local dv = core.active_view
  return dv:extends(DocView) and dv.doc and dv.doc.syntax and dv.doc.syntax.name == "Lua", dv
end, {
  ["code:format"] = function(dv)
    local doc = dv.doc
    local unit = doc:get_indent_string()
    local st, out = nil, {}
    local depth = 0
    for i = 1, #doc.lines do
      local real = doc.lines[i]:gsub("[\r\n]+$", "")
      local masked
      masked, st = mask_line(real, st)
      -- 两边同时去掉行首空白，保持位置对齐
      local trimmed = masked:gsub("^%s+", "")
      local content = real:gsub("^%s+", "")
      if content == "" then
        out[i] = "\n"
      else
        local ind = depth
        -- 行首闭合词回退一层（) 不回退：未跟踪括号深度）
        if trimmed:match("^end%f[%W]") or trimmed == "end"
          or trimmed:match("^until%f[%W]") or trimmed:match("^else%f[%W]")
          or trimmed:match("^elseif%f[%W]") or trimmed:match("^%}") then
          ind = math.max(depth - 1, 0)
        end
        local line = format_line_spacing(content, trimmed)
        out[i] = string.rep(unit, ind) .. line:gsub("%s+$", "") .. "\n"
      end
      -- 块深度计算（只看代码区）；elseif 的 then 不另开一层
      local elseif_line = trimmed:match("^elseif%f[%W]") ~= nil
      for w in masked:gmatch("[%a_][%w_]*") do
        if w == "then" or w == "do" or w == "function" or w == "repeat" then
          depth = depth + 1
        elseif w == "end" or w == "until" then
          depth = depth - 1
          if depth < 0 then depth = 0 end
        end
      end
      for _ in masked:gmatch("%{") do depth = depth + 1 end
      for _ in masked:gmatch("%}") do
        depth = depth - 1
        if depth < 0 then depth = 0 end
      end
      if elseif_line then
        depth = math.max(depth - 1, 0)
      end
    end
    local l1, c1, l2, c2 = doc:get_selection()
    doc:remove(1, 1, #doc.lines, #doc.lines[#doc.lines])
    doc:insert(1, 1, table.concat(out))
    doc:set_selection(l1, c1, l2, c2)
    core.status_view:show_message("i", style.text, "格式化完成")
  end,
})
keymap.add { ["shift+alt+f"] = "code:format" }

-------------------------------------------------------------
dbg("s7 formatline")
-- 7) 格式化本行 code:format-line（只整理当前行，缩进按块深度重算）
-------------------------------------------------------------
command.add(function()
  local dv = core.active_view
  return dv:extends(DocView) and dv.doc and dv.doc.syntax and dv.doc.syntax.name == "Lua", dv
end, {
  ["code:format-line"] = function(dv)
    local doc = dv.doc
    local unit = doc:get_indent_string()
    local line = doc:get_selection()
    -- 重算该行块深度
    local st, depth = nil, 0
    for i = 1, line - 1 do
      local m
      m, st = mask_line(doc.lines[i]:gsub("[\r\n]+$", ""), st)
      for w in m:gmatch("[%a_][%w_]*") do
        if w == "then" or w == "do" or w == "function" or w == "repeat" then
          depth = depth + 1
        elseif w == "end" or w == "until" then
          depth = math.max(depth - 1, 0)
        end
      end
      for _ in m:gmatch("%{") do depth = depth + 1 end
      for _ in m:gmatch("%}") do depth = math.max(depth - 1, 0) end
    end
    local real = doc.lines[line]:gsub("[\r\n]+$", "")
    local content = real:gsub("^%s+", "")
    if content == "" then return end
    local masked = mask_line(content, st)
    local trimmed = masked:gsub("^%s+", "")
    local ind = depth
    if trimmed:match("^end%f[%W]") or trimmed == "end"
      or trimmed:match("^until%f[%W]") or trimmed:match("^else%f[%W]")
      or trimmed:match("^elseif%f[%W]") or trimmed:match("^%}")
      or trimmed:match("^%)") then
      ind = math.max(depth - 1, 0)
    end
    local newline = string.rep(unit, ind) .. format_line_spacing(content, masked):gsub("%s+$", "")
    if newline ~= real then
      doc:remove(line, 1, line, #doc.lines[line])
      doc:insert(line, 1, newline)
    end
    core.status_view:show_message("i", style.text, "本行已格式化")
  end,
})

-------------------------------------------------------------
dbg("s8 menu")
-- 8) 代码区右键菜单：汉化 + 扩展功能 + 二级子菜单（查找/替换、字体缩放、格式化）
-------------------------------------------------------------
do
  local okc, ctx = pcall(require, "plugins.contextmenu")
  dbg("s8 ctx=" .. tostring(okc) .. " " .. tostring(ctx))
  if okc and type(ctx) == "table" and ctx.register then
    ---------------------------------------------------------
    -- 二级子菜单：独立 ContextMenu 实例，点父项后在主菜单右侧同排展开
    ---------------------------------------------------------
    local sub_menu = ContextMenu()
    local sub_group = nil

    local SUBS = {
      find = {
        { text = "查找", command = "find-replace:find" },
        { text = "替换", command = "find-replace:replace" },
        { text = "重复查找", command = "find-replace:repeat-find" },
        { text = "上一个", command = "find-replace:previous-find" },
      },
      font = {
        { text = "字体 放大", command = "scale:increase" },
        { text = "字体 缩小", command = "scale:decrease" },
        { text = "字体 重置", command = "scale:reset" },
      },
      format = {
        { text = "格式化本行", command = "code:format-line" },
        { text = "格式化全文", command = "code:format" },
      },
    }
    for name, items in pairs(SUBS) do
      sub_menu:register(function() return sub_group == name end, items)
    end
    dbg("s8 sub_menu registered")

    -- 父项命令：菜单 show() 用 command.is_valid 过滤，function 命令会被隐藏，
    -- 所以父项必须注册为字符串命令。
    local function open_sub(name, rowy)
      sub_group = name
      local mx = ctx.position.x
      local w = (ctx.items and ctx.items.width)
        or (ctx.itemset[1] and ctx.itemset[1].items.width)
        or 200
      local my = rowy
      if not my then
        my = ctx.position.y
        if ctx.items and ctx.selected and ctx.selected > 0 then
          for i, _, _, iy in ctx:each_item() do
            if i == ctx.selected then my = iy break end
          end
        end
      end
      if sub_menu:show(mx + w, my) then
        dbg("s8 open_sub " .. name .. " y=" .. math.floor(my))
      end
    end

    -- 主菜单父项命中检测：返回组名、所在行 y
    local PARENT_GROUP = {
      ["assa:sub-find"] = "find",
      ["assa:sub-font"] = "font",
      ["assa:sub-format"] = "format",
    }
    local function hit_parent(px, py)
      if not ctx.show_context_menu or not ctx.items then return nil end
      for _, item, x, y, w, h in ctx:each_item() do
        if item ~= ContextMenu.DIVIDER
          and px > x and px <= x + w and py > y and py <= y + h then
          return PARENT_GROUP[item.command], y
        end
      end
      return nil
    end
    local function sub_hovered(px, py)
      if not sub_menu.show_context_menu or not sub_menu.items then return false end
      local sx, sy = sub_menu.position.x, sub_menu.position.y
      local sw = sub_menu.items.width or 0
      local sh = sub_menu.items.height or 0
      return px > sx and px <= sx + sw and py > sy and py <= sy + sh
    end
    -- 悬停逻辑：鼠标放到父项上立即展开；移开（且不在子菜单内）则收起
    local function hover(px, py)
      if not ctx.show_context_menu then
        if sub_menu.show_context_menu then sub_menu:hide() end
        return
      end
      local group, rowy = hit_parent(px, py)
      if group then
        if not sub_menu.show_context_menu or sub_group ~= group then
          open_sub(group, rowy)
        end
      elseif sub_menu.show_context_menu and not sub_hovered(px, py) then
        sub_menu:hide()
      end
    end
    command.add(function() return core.active_view:extends(DocView) end, {
      ["assa:sub-find"] = function() open_sub("find") end,
      ["assa:sub-font"] = function() open_sub("font") end,
      ["assa:sub-format"] = function() open_sub("format") end,
    })
    command.add(function() return sub_menu.show_context_menu end, {
      ["assa:sub-hide"] = function()
        sub_menu:hide()
        if ctx.show_context_menu then ctx:hide() end
        dbg("s8 menus hidden by esc")
      end,
    })
    -- Esc 绑定在插件全部加载完后重加一次（后加的排最前，优先于内置 context:hide）

    ---------------------------------------------------------
    -- 事件链在所有插件挂完钩子后装到最外层：
    --   悬停父项即展开子菜单 / 点击子菜单项执行 / 右键光标跟随鼠标
    ---------------------------------------------------------
    core.add_thread(function()
      coroutine.yield()

      local prev_ovmp = RootView.on_view_mouse_pressed
      function RootView.on_view_mouse_pressed(button, x, y, clicks)
        if button == "left" then
          if sub_menu.show_context_menu then
            local sel = sub_menu.selected > 0 and sub_menu:get_item_selected()
            if sel and sel ~= ContextMenu.DIVIDER then
              sub_menu:hide()
              if ctx.show_context_menu then ctx:hide() end
              sub_menu:on_selected(sel)
              dbg("s8 sub item selected")
              return true
            end
            sub_menu:hide()
          end
          if ctx.show_context_menu then
            local group, rowy = hit_parent(x, y)
            if group then
              -- 父项：悬停已展开，这里只保证展开，不关闭主菜单
              if not sub_menu.show_context_menu then open_sub(group, rowy) end
              return true
            end
          end
          return prev_ovmp(button, x, y, clicks)
        end

        if button == "right" then
          -- 光标跟随：右键落在文档视图内时，先把插入点移到鼠标位置
          -- （点在已选区内则保留选区，便于右键后直接剪切/复制）
          local dv = core.active_view
          if dv and dv:is(DocView)
            and x >= dv.position.x and x <= dv.position.x + dv.size.x
            and y >= dv.position.y and y <= dv.position.y + dv.size.y then
            local line, col = dv:resolve_screen_position(x, y)
            local l1, c1, l2, c2 = dv.doc:get_selection()
            local function le(a1, b1, a2, b2)
              return a1 < a2 or (a1 == a2 and b1 <= b2)
            end
            local inside = (le(l1, c1, line, col) and le(line, col, l2, c2))
              or (le(l2, c2, line, col) and le(line, col, l1, c1))
            if not inside then
              dv.doc:set_selection(line, col, line, col)
              dbg("s8 caret -> " .. line .. "," .. col)
            end
          end
          -- 收起现有菜单，交回原链在新位置重新弹出
          if sub_menu.show_context_menu then sub_menu:hide() end
          if ctx.show_context_menu then ctx:hide() end
        end
        return prev_ovmp(button, x, y, clicks)
      end

      local prev_mm = RootView.on_mouse_moved
      function RootView:on_mouse_moved(px, py, ...)
        hover(px, py)
        if sub_menu.show_context_menu then
          sub_menu:on_mouse_moved(px, py)
        end
        return prev_mm(self, px, py, ...)
      end

      local prev_update = RootView.update
      function RootView:update(...)
        prev_update(self, ...)
        -- 主菜单一旦关闭，自动收起子菜单（避免残留）
        if sub_menu.show_context_menu and not ctx.show_context_menu then
          sub_menu:hide()
        end
        sub_menu:update()
      end

      local prev_draw = RootView.draw
      function RootView:draw(...)
        prev_draw(self, ...)
        sub_menu:draw()
      end

      keymap.add { ["escape"] = "assa:sub-hide" }
      dbg("s8 outer hooks installed")
    end)

    ---------------------------------------------------------
    -- 改造主菜单：汉化剪切/复制/粘贴，移除查找/替换/字体项（并入二级菜单），
    -- 在粘贴之后插入三个二级父项；重建该 itemset 以正确重算宽高
    ---------------------------------------------------------
    local ZH = {
      ["doc:cut"] = "剪切",
      ["doc:copy"] = "复制",
      ["doc:paste"] = "粘贴",
    }
    local MOVE_TO_SUB = {
      ["scale:increase"] = true, ["scale:decrease"] = true, ["scale:reset"] = true,
      ["find-replace:find"] = true, ["find-replace:replace"] = true,
    }
    local bset = ctx.itemset[1]
    if bset then
      local newitems = {}
      for _, item in ipairs(bset.items) do
        if item ~= ContextMenu.DIVIDER then
          if ZH[item.command] then item.text = ZH[item.command] end
          if not MOVE_TO_SUB[item.command] then
            table.insert(newitems, item)
          end
        else
          table.insert(newitems, item)
        end
      end
      -- 在粘贴之后插入父项（原有分隔线保留在父项之后）
      local ins = nil
      for i, it in ipairs(newitems) do
        if it ~= ContextMenu.DIVIDER and it.command == "doc:paste" then ins = i + 1 break end
      end
      if ins then
        local parents = {
          { text = "查找/替换  ▸", command = "assa:sub-find" },
          { text = "字体缩放  ▸", command = "assa:sub-font" },
          { text = "格式化  ▸",   command = "assa:sub-format" },
        }
        for k = #parents, 1, -1 do table.insert(newitems, ins, parents[k]) end
      end
      table.remove(ctx.itemset, 1)
      ctx:register(bset.predicate, newitems)
      dbg("s8 main rebuilt, n=" .. tostring(#newitems))
    end

    ---------------------------------------------------------
    -- 扩展项（撤销/重做/全选/注释/行操作/缩进/大小写/文件）
    ---------------------------------------------------------
    ctx:register("core.docview", {
      { text = "撤销", command = "doc:undo" },
      { text = "重做", command = "doc:redo" },
      ContextMenu.DIVIDER,
      { text = "全选", command = "doc:select-all" },
      { text = "注释/取消注释", command = "doc:toggle-line-comments" },
      { text = "复制行", command = "doc:duplicate-lines" },
      { text = "删除行", command = "doc:delete-lines" },
      { text = "上移行", command = "doc:move-lines-up" },
      { text = "下移行", command = "doc:move-lines-down" },
      ContextMenu.DIVIDER,
      { text = "增加缩进", command = "doc:indent" },
      { text = "减少缩进", command = "doc:unindent" },
      { text = "合并到上一行", command = "doc:join-lines" },
      ContextMenu.DIVIDER,
      { text = "跳转到行...", command = "doc:go-to-line" },
      { text = "保存", command = "doc:save" },
      { text = "另存为...", command = "doc:save-as" },
      { text = "重新加载", command = "doc:reload" },
    })
    dbg("s8 extended registered")
  end
end

dbg("s8 menu done")
-- 缩进统一：软 tab、4 空格，状态栏恒显示 spaces: 4
config.tab_type = "soft"
config.indent_size = 4
config.plugins.detectindent = false
Doc.get_indent_info = function() return "soft", 4, true end

-------------------------------------------------------------
dbg("s9 hover")
-- 2) API 悬停提示：鼠标停在 API 词上 ~0.4s，浮出【分类】+签名/参数/简介小框
--    支持 a.b / a:b 词形（冒号归一点号查表）；点击即隐藏，移开自灭，越界自动翻边
-------------------------------------------------------------
do
  -- （原 0.4s 延迟弹出已按需求去除：指到即弹、离开即消，无需到期唤醒线程）
  local hov = nil -- { dv=, line=, token=, sx=, sy=, t=, show= }

  local function is_token_char(c)
    return c:match("[%w_%.:]") ~= nil
  end

  -- ===== 悬停资料查找（VSCode 风格）：本文件函数定义 → 补全集 API =====
  local function pat_escape(s)
    return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%1"))
  end

  -- token 转匹配形态：冒号位同时兼容点号（item:use 亦可命中 item.use 定义）
  local function token_pattern(token)
    local parts = {}
    for part in (token .. ":"):gmatch("([^:]+):") do
      parts[#parts + 1] = pat_escape(part)
    end
    return table.concat(parts, "[%.:]")
  end

  -- 在文档中找 token 的函数定义，返回 { line, name, params, kind }
  local function find_def(doc, token)
    local tp = token_pattern(token)
    local bare = not token:find("[%.:]")
    local pats = {
      { "^%s*local%s+function%s+" .. tp .. "%f[%W]", "local" },
      { "^%s*function%s+" .. tp .. "%f[%W]", "func" },
      { "^%s*local%s+" .. tp .. "%s*=%s*function%f[%W]", "local" },
      { "^%s*" .. tp .. "%s*=%s*function%f[%W]", "func" },
    }
    if bare then
      -- 裸名也匹配带主语的定义：function utils.asd( / M.foo = function(
      pats[#pats + 1] = { "^%s*function%s+([%w_]+[%.:])" .. tp .. "%f[%W]", "func", true }
      pats[#pats + 1] = { "^%s*[%w_]+[%.:]" .. tp .. "%s*=%s*function%f[%W]", "func", true }
    end
    for i = 1, #doc.lines do
      local ln = doc.lines[i]
      if not ln:find("^%s*%-%-") then -- 跳过注释行，避免假命中
        for _, p in ipairs(pats) do
          local cap = ln:match(p[1])
          if cap then
            local name = p[3] and (cap .. token) or token
            local pb = ln:match("function%s*[%w_%.:]*%s*(%b())")
            return { line = i, name = name, params = pb and pb:sub(2, -2) or "", kind = p[2] }
          end
        end
      end
    end
  end

  -- 取定义上方连续注释块，解析 ---@param / ---@return 与普通注释文字
  local function parse_doc(doc, defi)
    local block, summary, params, rets = {}, {}, {}, {}
    for i = defi - 1, 1, -1 do
      local t = doc.lines[i]:match("^%s*(.-)%s*$")
      if t:find("^%-%-") then block[#block + 1] = t else break end
    end
    for j = #block, 1, -1 do -- 自上而下解析
      local t = block[j]
      local pn, pt, pd = t:match("^%-%-%-%s*@param%s+(%S+)%s*(%S*)%s*:?(.*)$")
      if pn then
        params[#params + 1] = { name = pn, type = pt, desc = pd:gsub("^%s+", "") }
      else
        local rt, rd = t:match("^%-%-%-%s*@return%s+(%S+)%s*:?(.*)$")
        if rt then
          rets[#rets + 1] = { type = rt, desc = rd:gsub("^%s+", "") }
        elseif not t:find("^%-%-%-?%s*@") then
          local txt = t:match("^%-%-+%s*(.-)%s*$")
          if txt ~= "" then summary[#summary + 1] = txt end
        end
      end
    end
    return summary, params, rets
  end

  -- 本文件函数定义 → 悬停条目 { title, origin, desc }
  local function entry_from_def(doc, def)
    local summary, params, rets = parse_doc(doc, def.line)
    local nm = def.name
    local kind = (def.kind == "local") and "局部函数" or (nm:find(":") and "方法" or "函数")
    local argstr = def.params
    if #params > 0 then -- 有注解类型则把类型拼进签名（VSCode 风格 name: type）
      local sigp = {}
      for i, p in ipairs(params) do
        sigp[i] = p.name .. (p.type ~= "" and (": " .. p.type) or "")
      end
      argstr = table.concat(sigp, ", ")
    end
    local title = "(" .. kind .. ") " .. nm .. "(" .. argstr .. ")"
    if #rets > 0 then
      local tys = {}
      for i, r in ipairs(rets) do tys[i] = r.type end
      title = title .. "\n  -> " .. table.concat(tys, "|")
    end
    local body = {}
    for _, s in ipairs(summary) do body[#body + 1] = s end
    if #params > 0 then
      for _, p in ipairs(params) do
        body[#body + 1] = p.name .. ": " .. ((p.desc ~= "") and p.desc or p.type)
      end
      for _, r in ipairs(rets) do
        if r.desc ~= "" then body[#body + 1] = "返回 " .. r.type .. ": " .. r.desc end
      end
    elseif def.params ~= "" then
      body[#body + 1] = "参数: " .. def.params
    end
    local fn = (doc.filename or "未命名"):match("([^\\/]+)$") or "?"
    return { title = title, origin = "来源: " .. fn .. " 第 " .. def.line .. " 行",
             desc = table.concat(body, "\n") }
  end

  -- 补全集条目（Lua 标准库 / 指令树 API）→ 悬停条目
  local function entry_from_item(item, tok)
    local e = API[tok] or API[tok:gsub(":", ".")]
    if e and e.info == "关键字" then -- asc/指令树同名条目(return/end)不抢注：以关键字表为准
      item = { text = tok, info = e.info, desc = e.desc }
    end
    local desc = item.desc or ""
    local first, rest = desc:match("^(.-)\n(.*)$")
    if not first then first, rest = desc, "" end
    local src, kind
    if e and not e.luna and item.info == e.info and item.desc == e.desc then -- 未被指令树覆盖=原生条目
      src = (e.info == "关键字") and "Lua 关键字" or "Lua 标准库"
      kind = (e.info == "关键字") and "关键字" or "标准库"
    else
      src, kind = "Luna 脚本 API", "API"
    end
    local title
    if first:find("(", 1, true) then
      title = "(" .. kind .. ") " .. first
    else
      title = "(" .. kind .. ") " .. tok
      if first ~= "" then rest = (rest ~= "") and (first .. "\n" .. rest) or first end
    end
    local origin = "来源: " .. src
    if item.info and item.info ~= "" and kind ~= "关键字" then
      origin = origin .. " · " .. item.info
    end
    return { title = title, origin = origin, desc = rest }
  end

  -- token → 悬停条目：本文件定义优先，其次补全集（标准库+指令树 API）
  -- ===== require 导入模块（动态词典：本文件绑定按文档+行数记忆） =====
  local req_cache = { dv = nil, key = nil, binds = nil }
  local SCRIPT_DIR = ((USERDIR:match("^(.*)[/\\][^/\\]+$") or USERDIR)
    :match("^(.*)[/\\][^/\\]+$") or USERDIR) .. PATHSEP .. "script"

  local function get_requires(dv)
    local key = #dv.doc.lines
    if req_cache.dv == dv and req_cache.key == key then return req_cache.binds end
    local binds = {}
    for i = 1, #dv.doc.lines do
      local ln = dv.doc.lines[i]
      if not ln:find("^%s*%-%-") then
        local name, rel = ln:match(
            "^%s*local%s+([%w_]+)%s*=%s*require%s*[%(]?%s*[\"']([^\"']+)[\"']")
        if not name then -- 注意：不能用 or 连两个 match，or 会把左边多返回值截断成 1 个（rel 恒 nil）
          name, rel = ln:match(
            "^%s*([%w_]+)%s*=%s*require%s*[%(]?%s*[\"']([^\"']+)[\"']")
        end
        if name and rel and not rel:find("%.%.") then
          binds[name] = rel
        end
      end
    end
    -- 别名/构造解析：local a = b 或 local a = b:init(...)（b 已是绑定）→ a 指向同一模块
    for _ = 1, 2 do -- 两遍，容忍 a = b; c = a 小链
      for i = 1, #dv.doc.lines do
        local ln = dv.doc.lines[i]
        if not ln:find("^%s*%-%-") then
          local nm, src = ln:match("^%s*local%s+([%w_]+)%s*=%s*([%w_]+)%f[%W]")
          if nm and src and not binds[nm] and binds[src] then
            binds[nm] = binds[src]
          end
        end
      end
    end
    req_cache.dv, req_cache.key, req_cache.binds = dv, key, binds
    return binds
  end

  -- rel 模块名 → 模块文件文档（script\ 下按 require 语义解析 . → 路径分隔）
  local function load_module(rel)
    local sub = rel:gsub("%.", PATHSEP)
    for _, cand in ipairs { SCRIPT_DIR .. PATHSEP .. sub .. ".lua",
                            SCRIPT_DIR .. PATHSEP .. sub } do
      local f = io.open(cand, "rb")
      if f then
        local txt = f:read("*a") or ""
        f:close()
        local doc = { lines = {}, filename = cand }
        for ln in (txt:gsub("\r\n", "\n") .. "\n"):gmatch("(.-)\n") do
          doc.lines[#doc.lines + 1] = ln .. "\n"
        end
        if #doc.lines > 0 then return doc end
      end
    end
    return nil
  end

  -- 模块内非函数成员：__index 分支键（key == "xx"，str 模块风格）/ 模块表字段赋值
  local function find_field(doc, fname)
    local q = fname:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%1")
    for i = 1, #doc.lines do
      local ln = doc.lines[i]
      if not ln:find("^%s*%-%-") then
        local rest = ln:match("key%s*==%s*[\"']" .. q .. "[\"'](.*)$")
        if rest then -- 元表分支键：行尾注释当说明，下一行 return function(...) 当签名
          local comment = rest:match("%-%-%s*(.-)%s*$")
          local params = (doc.lines[i + 1] or ""):match("^%s*return%s+function%s*(%b())")
          return { line = i, kind = "key", comment = comment, params = params }
        end
        local val = ln:match("^%s*[%w_]+[%.:]" .. q .. "%s*=%s*(.-)%s*,?$")
        if val and not val:find("^%s*$") then -- 模块表字段：x.field = 值
          return { line = i, kind = "field", val = val }
        end
      end
    end
  end

  -- token → require 模块条目：裸名=模块概览；NAME:method / NAME.method=成员定义
  local function entry_from_require(dv, token)
    local name, meth = token:match("^([%w_]+)[%.:]([%w_]+)$")
    local bare = meth and name or token
    local rel = get_requires(dv)[bare]
    if not rel then return nil end
    local doc = load_module(rel)
    if not doc then return nil end
    if meth then
      local def = find_def(doc, token) or find_def(doc, meth)
      if def then return entry_from_def(doc, def) end
      -- 非函数成员：__index 分支键 / 模块表字段
      local fld = find_field(doc, meth)
      if not fld then return nil end -- 模块里没这个成员：不弹（与 VSCode 一致）
      local fn = (doc.filename or "未命名"):match("([^\\/]+)$") or "?"
      local origin = "来源: " .. fn .. " 第 " .. fld.line .. " 行"
      if fld.kind == "key" then
        local body = (fld.comment and fld.comment ~= "") and fld.comment
          or "元表 __index 分支键（对象属性/方法）"
        if fld.params and fld.params ~= "()" then
          body = body .. "\n参数: " .. fld.params:sub(2, -2)
        end
        return { title = "(键) " .. token .. (fld.params or ""),
                 origin = origin, desc = body }
      end
      return { title = "(字段) " .. token, origin = origin,
               desc = "值: " .. fld.val }
    end
    local exports = {}
    for i = 1, #doc.lines do
      local ln = doc.lines[i]
      if not ln:find("^%s*%-%-") then
        local fn = ln:match("^%s*function%s+[%w_]*[%.:]([%w_]+)%s*%(")
        if fn then exports[fn] = true end
      end
    end
    local list = {}
    for k in pairs(exports) do list[#list + 1] = k end
    table.sort(list)
    local desc = (#list > 0)
      and ("require \"" .. rel .. "\" · 导出 " .. #list .. " 个函数：\n"
           .. table.concat(list, ", "))
      or ("require \"" .. rel .. "\"（模块文件）")
    return { title = "(模块) " .. bare,
             origin = "来源: " .. rel .. "（require 导入）", desc = desc }
  end

  -- 本文件表字段：local stu = { ['name'] = ... }（跨行 { 亦可）/ 后置 stu.name = ...
  local function entry_from_local(dv, token)
    local base, meth = token:match("^([%w_]+)[%.:]([%w_]+)$")
    if not base then
      if token:find("[%.:]") then return nil end
      base, meth = token, nil
    end
    local lines = dv.doc.lines
    local qb = base:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%1")
    local qm = meth and meth:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%1")

    -- ① 定位表字面量声明（支持 local x = / x = 与下一行才出现的 '{'）
    local start, single
    for i = 1, #lines do
      local ln = lines[i]
      if not ln:find("^%s*%-%-") then
        local rest = ln:match("^%s*local%s+" .. qb .. "%s*=%s*(.*)$")
             or ln:match("^%s*" .. qb .. "%s*=%s*(.*)$")
        if rest then
          rest = rest:gsub("%-%-.*$", "")
          if rest:find("{", 1, true) then
            start = i
            if rest:find("}", 1, true) then single = rest end
            break
          end
          if rest:gsub("%s", "") == "" then
            for j = i + 1, math.min(i + 3, #lines) do
              local r2 = lines[j]:gsub("%-%-.*$", "")
              if r2:find("{", 1, true) then
                start = i
                if r2:find("}", 1, true) then single = r2 end
                break
              end
            end
            if start then break end
          end
        end
      end
    end

    local fn = (dv.doc.filename or "未命名"):match("([^\\/]+)$") or "?"

    if start then
      if single then -- 单行表：只按 meth 定向匹配（不做逗号切分，避免字符串内逗号误切）
        if not meth then return nil end
        local seg = single:match("{(.*)}") or single
        local val = seg:match("%[[\"']" .. qm .. "[\"']%]%s*=%s*([^,}]*)")
          or seg:match("%f[%w]" .. qm .. "%f[%W]%s*=%s*([^,}]*)")
        if val then
          val = val:gsub("^%s+", ""):gsub("[%s}]+$", "")
          return { title = "(字段) " .. token,
                   origin = "来源: " .. fn .. " 第 " .. start .. " 行",
                   desc = "值: " .. val }
        end
      else
        -- 多行表：按括号深度扫一层字段
        local fields, order = {}, {}
        local depth, opened = 0, false
        for i = start, #lines do
          local ln = lines[i]:gsub("%-%-.*$", "")
          if depth >= 1 then
            local fnm, fv = ln:match("^%s*%[[\"']([%w_]+)[\"']%]%s*=%s*(.*)$")
            if not fnm then fnm, fv = ln:match("^%s*([%w_]+)%s*=%s*(.*)$") end
            if fnm and not fields[fnm] then
              fv = fv:gsub("[%s,]+$", "")
              if #fv > 70 then fv = fv:sub(1, 67) .. "…" end
              fields[fnm] = { line = i, val = fv }
              order[#order + 1] = fnm
            end
          end
          local opens = select(2, ln:gsub("{", ""))
          local closes = select(2, ln:gsub("}", ""))
          depth = depth + opens - closes
          if depth >= 1 then opened = true end
          if opened and depth <= 0 then break end
        end
        if meth then
          local f = fields[meth]
          if f then
            return { title = "(字段) " .. token,
                     origin = "来源: " .. fn .. " 第 " .. f.line .. " 行",
                     desc = "值: " .. (f.val ~= "" and f.val or "nil") }
          end
        elseif next(fields) then -- 裸名 → 表概览
          return { title = "(表) " .. base,
                   origin = "来源: " .. fn .. " 第 " .. start .. " 行",
                   desc = #order .. " 个字段: " .. table.concat(order, ", ") }
        end
      end
    end

    -- ② 后置赋值兜底：stu.name = ... / stu['name'] = ...（取最后一处）
    if meth then
      local li, lv
      for i = 1, #lines do
        local ln = lines[i]
        local v = ln:match("^%s*" .. qb .. "%." .. qm .. "%s*=%s*(.*)$")
             or ln:match("^%s*" .. qb .. "%[[\"']" .. qm .. "[\"']%]%s*=%s*(.*)$")
        if v then li, lv = i, v end
      end
      if li then
        lv = lv:gsub("%-%-.*$", ""):gsub("[%s,;{}]+$", "")
        if #lv > 70 then lv = lv:sub(1, 67) .. "…" end
        return { title = "(字段) " .. token,
                 origin = "来源: " .. fn .. " 第 " .. li .. " 行",
                 desc = "值: " .. (lv ~= "" and lv or "nil") }
      end
    end
  end

  local memo = { dv = nil, key = nil, entry = false }
  local function lookup_token(token, dv)
    local key = token .. "#" .. #dv.doc.lines
    if memo.dv == dv and memo.key == key then return memo.entry or nil end
    local entry
    local def = find_def(dv.doc, token)
    if def then
      entry = entry_from_def(dv.doc, def)
    else
      local item
      local mp = autocomplete.map and autocomplete.map["assa-lua"]
      if mp then
        for _, it in ipairs(mp.items) do
          if it.text == token or it.text == token:gsub(":", ".") then item = it break end
        end
      end
      if not item then
        local e = API[token] or API[token:gsub(":", ".")]
        if e then item = { text = token, info = e.info, desc = e.desc } end
      end
      if item then entry = entry_from_item(item, token) end
      if not entry then entry = entry_from_require(dv, token) end -- require 导入的模块成员
      if not entry then entry = entry_from_local(dv, token) end -- 本文件表字段/构造对象键
    end
    memo.dv, memo.key, memo.entry = dv, key, entry or false
    return entry
  end

  -- 文本输入后使 memo 失效（叠在已有 on_text_input 钩子之上）
  local raw_dvi = DocView.on_text_input
  DocView.on_text_input = function(self, text, ...)
    memo.dv, memo.key, memo.entry = nil, nil, false
    req_cache.dv, req_cache.key, req_cache.binds = nil, nil, nil
    return raw_dvi(self, text, ...)
  end

  -- 悬浮总开关（assa_layout 工具栏"悬浮"按钮经 config 挂出；未加载时默认开）
  local function hover_enabled()
    if config.assa_hover_enabled then
      local ok, v = pcall(config.assa_hover_enabled)
      if ok then return not not v end
    end
    return true
  end

  local raw_dvm = DocView.on_mouse_moved
  function DocView:on_mouse_moved(px, py, ...)
    -- lite-xl 分发不按位置路由（Node:propagate 双子全发、leaf 发给 active_view）：
    -- 鼠标移出本视图（进树/日志/工具栏）后仍会转发到这里——
    -- 越界一律不查 token（否则会按投影位置误建/重建悬停），悬停立即清除
    local pos, size = self.position, self.size
    local inside = size.x > 0 and size.y > 0
      and px >= pos.x and px < pos.x + size.x
      and py >= pos.y and py < pos.y + size.y
    if inside then
      -- 悬停只对代码文本区有效：行号/折叠三角(gutter)上一律不查 token，有悬停即消
      local gw = self.get_gutter_width and self:get_gutter_width() or 0
      if px < pos.x + gw then inside = false end
    end
    if not inside or not hover_enabled() then -- 开关关=不查不建，已有悬停即清
      if hov and hov.dv == self then
        hov = nil
        core.redraw = true
      end
      return raw_dvm(self, px, py, ...)
    end
    if hov and hov.dv ~= self then
      -- 鼠标真在本视图内（底部命令栏等）：视为"鼠标移出编辑器"清除悬停
      hov = nil
      core.redraw = true
    end
    local line, col = self:resolve_screen_position(px, py)
    local text = self.doc.lines[line] or ""
    col = math.max(1, math.min(col or 1, #text + 1))
    local s, e = col, col - 1
    while s > 1 and is_token_char(text:sub(s - 1, s - 1)) do s = s - 1 end
    while e < #text and is_token_char(text:sub(e + 1, e + 1)) do e = e + 1 end
    local token = text:sub(s, e):gsub("^[%.:]+", ""):gsub("[%.:]+$", "")
    local entry = (token ~= "") and lookup_token(token, self) or nil
    if entry then
      if not hov or hov.token ~= token or hov.line ~= line then
        -- 指到即弹：命中即建悬停态并立即显示（与指令树悬停一致的即时响应）
        hov = { dv = self, line = line, token = token, sx = px, sy = py,
          t = system.get_time(), entry = entry }
      else
        hov.sx, hov.sy = px, py
      end
      core.redraw = true
    elseif hov and hov.dv == self then
      -- 只有悬停归属视图自己的"空 token"事件才清除；其它视图的事件不相干
      hov = nil
      core.redraw = true
    end
    return raw_dvm(self, px, py, ...)
  end

  local raw_dvp = DocView.on_mouse_pressed
  function DocView:on_mouse_pressed(button, x, y, clicks)
    if hov then hov = nil core.redraw = true end
    return raw_dvp(self, button, x, y, clicks)
  end

  -- 鼠标移出代码区视图范围（移入左右树/日志/工具栏/窗外）即撤销悬浮框：
  -- RootView 收到全部鼠标事件，在此统一判归属视图边界
  local raw_rmm = RootView.on_mouse_moved
  function RootView:on_mouse_moved(px, py, ...)
    if hov then
      local pos, size = hov.dv.position, hov.dv.size
      if px < pos.x or px >= pos.x + size.x or py < pos.y or py >= pos.y + size.y then
        hov = nil
        core.redraw = true
      end
    end
    return raw_rmm(self, px, py, ...)
  end

  -- 窗口失焦（鼠标移到别的程序上）：editer 收不到鼠标事件 → on_mouse_moved 的
  -- 清除分支不会跑，悬浮框就卡在屏幕上（用户反馈"鼠标离很远还显示 then"）。
  -- 失焦事件是立即的 → 这里直接撤销。
  local raw_ofl = RootView.on_focus_lost
  function RootView:on_focus_lost(...)
    if hov then
      hov = nil
      core.redraw = true
    end
    return raw_ofl(self, ...)
  end

  -- 整字符安全的语义换行：优先在 空格/逗号/冒号 后断，放不下才硬切
  local function wrap_row(s, maxw, f)
    local chars, brk = {}, {}
    for _, c in utf8.codes(s) do
      local ch = utf8.char(c)
      chars[#chars + 1] = ch
      if ch:match("[,;:%s，；：、]") then brk[#brk + 1] = #chars end
    end
    local out, i, n = {}, 1, #chars
    while i <= n do
      local acc, lastbr, j = "", nil, i
      while j <= n do
        local cand = acc .. chars[j]
        if acc ~= "" and f:get_width(cand) > maxw then break end
        acc = cand
        if chars[j]:match("[,;:%s，；：、]") then lastbr = j end
        j = j + 1
      end
      if j > n then out[#out + 1] = acc break end
      local cut = (lastbr and lastbr >= i) and lastbr or (j - 1)
      if cut < i then cut = i end
      out[#out + 1] = (table.concat(chars, "", i, cut)):gsub("%s+$", "")
      i = cut + 1
      while chars[i] == " " do i = i + 1 end
    end
    return out
  end

  local raw_overlay = DocView.draw_overlay
  function DocView:draw_overlay(...)
    if hov and hov.dv == self and hover_enabled() then -- 悬浮总开关：关=弹窗不画
      local font = style.font
      local sz0 = font:get_size()
      font:set_size(sz0 * 1.3) -- 悬浮说明加大一号
      local lh = font:get_height() + 4
      local pad = style.padding.x * 0.6
      local maxw = 380 * SCALE -- 超宽自动换行（语义断行）
      local rows = {}
      for l in (hov.entry.title or ""):gmatch("[^\n]+") do
        for _, seg in ipairs(wrap_row(l, maxw, font)) do
          rows[#rows + 1] = { seg, style.accent or style.text }
        end
      end
      if hov.entry.origin then
        rows[#rows + 1] = { hov.entry.origin, style.dim }
      end
      for l in (hov.entry.desc or ""):gmatch("[^\n]+") do
        if l == "" then
          rows[#rows + 1] = { "", style.text }
        else
          for _, seg in ipairs(wrap_row(l, maxw, font)) do
            rows[#rows + 1] = { seg, style.text }
          end
        end
      end
      if #rows > 0 then
        local w = 0
        for _, r in ipairs(rows) do w = math.max(w, font:get_width(r[1])) end
        w = w + pad * 2
        local h = #rows * lh + pad * 2
        -- 位置：跟鼠标（沿用原逻辑，行末 API 的提示会落在行尾空白处 ——
        -- 用户确认不影响使用，不动它，避免引入新的坐标系偏差）
        local x, y = hov.sx + 14, hov.sy + 20
        local sw, sh = renderer.get_size()
        if x + w > sw - 6 then x = hov.sx - 14 - w end
        if y + h > sh - 6 then y = hov.sy - 20 - h end
        x, y = math.max(6, x), math.max(6, y)
        renderer.draw_rect(x, y, w, h, style.background3)
        local bc = style.line_number
        renderer.draw_rect(x, y, w, 1, bc)
        renderer.draw_rect(x, y + h - 1, w, 1, bc)
        renderer.draw_rect(x, y, 1, h, bc)
        renderer.draw_rect(x + w - 1, y, 1, h, bc)
        local ty = y + pad
        for _, r in ipairs(rows) do
          renderer.draw_text(font, r[1], x + pad, ty, r[2])
          ty = ty + lh
        end
      end
      font:set_size(sz0)
    end
    return raw_overlay(self, ...)
  end
  dbg("s9 hover ok")
end

dbg("ALL DONE")
return true
