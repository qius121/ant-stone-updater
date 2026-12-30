-- 所有数据表字段自检: 每行 5 个 name=value
-- 用法: 进图后运行一次; 输出里 nil/空 表示该表当前还没有数据
-- 注: char 表请用 char表全字段测试.lua (它有 P 包字段的完整清单)

local function fmt(v)
  if type(v) ~= 'table' then return tostring(v) end
  local s, n = {}, 0
  for k, vv in pairs(v) do
    if type(vv) ~= 'table' then
      s[#s + 1] = tostring(k) .. '=' .. tostring(vv)
      n = n + 1
      if n >= 12 then s[#s + 1] = '...'; break end
    end
  end
  if #s == 0 then return '{table}' end
  return '{' .. table.concat(s, ', ') .. '}'
end

local function dump(name, t)
  if t == nil then
    con('==== ' .. name .. ' ==== (nil)')
    return
  end
  if type(t) ~= 'table' then
    con('==== ' .. name .. ' ==== (' .. type(t) .. ') ' .. tostring(t))
    return
  end

  con('==== ' .. name .. ' ====')
  local ok, err = pcall(function()
    local arr = {}
    for k in pairs(t) do arr[#arr + 1] = k end

    -- Lua 5.1 下 __pairs 不生效时, 退化成按 #t 的数字下标遍历
    if #arr == 0 then
      local n = #t
      if n and n > 0 then
        for i = 0, n do
          if t[i] ~= nil then arr[#arr + 1] = i end
        end
      end
    end

    table.sort(arr, function(a, b)
      local ta, tb = type(a), type(b)
      if ta == tb then
        if ta == 'number' then return a < b end
        return tostring(a) < tostring(b)
      end
      return ta < tb
    end)

    local buf = {}
    for i = 1, #arr do
      local k = arr[i]
      buf[#buf + 1] = tostring(k) .. '=' .. fmt(t[k])
      if #buf == 5 or i == #arr then
        con(table.concat(buf, '   '))
        buf = {}
      end
    end
    con(string.format('-- %s: %d 个', name, #arr))
  end)
  if not ok then con('!! ' .. name .. ' 读取失败: ' .. tostring(err)) end
end

-- bag 是根表, 里面两个子表分开看
local lists = {
  'pet', 'item', 'bag', 'unit', 'npc', 'team', 'skill', 'magic',
  'battle', 'map', 'game', 'dialog', 'chat', 'equip', 'daily',
  'recv_packet', 'log', 'path',
}

for _, g in ipairs(lists) do
  local v = _G[g]
  if g == 'bag' and type(v) == 'table' then
    dump('bag.item', v.item)
    dump('bag.pet', v.pet)
  else
    dump(g, v)
  end
end
