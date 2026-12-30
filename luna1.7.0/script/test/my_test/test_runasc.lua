clear()
cls()
con(GAME(), WORLD())
package.loaded["test_newdlg"] = nil --先清模块缓存
require('test_newdlg') -- 导入模块
con('run_lua.asc')  -- 打印信息到控制台
runasc('run_lua.asc')  -- 运行asc脚本
