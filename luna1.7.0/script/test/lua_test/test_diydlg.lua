cls()
con('即将弹出自定义对话框')
local ok, err = dlg('Lua传数据给asc\nLUNA dlg 测试第一行\n第二行数据ABC123\n第三行数据XYZ789', '确定|上一页|下一页|取消', 1, 500)
con(ok, err)

