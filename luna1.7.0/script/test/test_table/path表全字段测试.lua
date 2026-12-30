-- path 表自检: state() + 方法是否齐
-- path.state(): 'idle' / 'walk' / 'route' / 'paused'
-- 用法: 任意时刻运行
local fns = {'find', 'info', 'gen', 'walk', 'map', 'opt', 'state', 'down', 'stop', 'ispass'}

local buf = {}
for i = 1, #fns do
  local v = path[fns[i]]
  buf[#buf + 1] = fns[i] .. '=' .. (type(v) == 'function' and 'function' or tostring(v))
  if #buf == 5 or i == #fns then
    con(table.concat(buf, '   '))
    buf = {}
  end
end

local ok, st = pcall(path.state)
con(string.format('-- path: %d 项 | state() = %s', #fns, tostring(st)))
