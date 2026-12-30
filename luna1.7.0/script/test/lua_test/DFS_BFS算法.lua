---@diagnostic disable: redundant-parameter, different-requires
package.cpath = package.cpath .. ";lib/?.dll"
win = require("win")
cls()
-- 0 为水, 1 为陆
-- 计算有多少个岛屿
local rows = math.random(300, 500)
local cols = math.random(300, 500)
local lst = {}
-- local t = timer()
for i = 1, rows do
	lst[i] = {}
	for j = 1, cols do
		lst[i][j] = math.random(0, 1)
	end
end
cout('地图已经生成,大小: ' .. rows .. 'x' .. cols)
local function countIslands1(arr)
	local rows, cols = #arr, #arr[1]
	local visited = {}
	for i = 1, rows do visited[i] = {} end
	local dirs = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }
	local count = 0
	for i = 1, rows do
		for j = 1, cols do
			if arr[i][j] == 1 and not visited[i][j] then
				count = count + 1
				local stack = { { i, j } }
				visited[i][j] = true
				while #stack > 0 do
					local x, y = table.unpack(table.remove(stack))
					for _, d in ipairs(dirs) do
						local nx, ny = x + d[1], y + d[2]
						if nx >= 1 and nx <= rows and
							ny >= 1 and ny <= cols and
							arr[nx][ny] == 1 and
							not visited[nx][ny] then
							visited[nx][ny] = true
							table.insert(stack, { nx, ny })
						end
					end
				end
			end
		end
	end
	return count
end
local function countIslands2(arr)
	local rows, cols = #arr, #arr[1]
	local visited = {}
	for i = 1, rows do visited[i] = {} end
	local function dfs(x, y)
		if x < 1 or x > rows or y < 1 or y > cols then return end
		if arr[x][y] == 0 or visited[x][y] then return end
		visited[x][y] = true
		dfs(x - 1, y)
		dfs(x + 1, y)
		dfs(x, y - 1)
		dfs(x, y + 1)
	end
	local count = 0
	for i = 1, rows do
		for j = 1, cols do
			if arr[i][j] == 1 and not visited[i][j] then
				count = count + 1
				dfs(i, j)
			end
		end
	end
	return count
end
local function countIslandsFast(arr)
	local rows, cols = #arr, #arr[1]
	local count = 0
	local qx, qy = {}, {} -- 两个独立数组代替 {x,y} 对
	for i = 1, rows do
		local row = arr[i]
		for j = 1, cols do
			if row[j] == 1 then
				count = count + 1
				row[j] = 0
				local head, tail = 1, 1
				qx[head], qy[head] = i, j
				while head <= tail do
					local x, y = qx[head], qy[head]
					head = head + 1
					if x > 1 and arr[x - 1][y] == 1 then
						arr[x - 1][y] = 0
						tail = tail + 1
						qx[tail], qy[tail] = x - 1, y
					end
					if x < rows and arr[x + 1][y] == 1 then
						arr[x + 1][y] = 0
						tail = tail + 1
						qx[tail], qy[tail] = x + 1, y
					end
					if y > 1 and arr[x][y - 1] == 1 then
						arr[x][y - 1] = 0
						tail = tail + 1
						qx[tail], qy[tail] = x, y - 1
					end
					if y < cols and arr[x][y + 1] == 1 then
						arr[x][y + 1] = 0
						tail = tail + 1
						qx[tail], qy[tail] = x, y + 1
					end
				end
			end
		end
	end
	return count
end
cout('搜索到的岛屿数量: ' .. countIslands1(lst))
cout('搜索到的岛屿数量: ' .. countIslands2(lst))
cout('搜索到的岛屿数量: ' .. countIslandsFast(lst))
