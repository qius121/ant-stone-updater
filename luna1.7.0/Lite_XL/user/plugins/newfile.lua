-- mod-version:3
-- 右键新建文件: ASC 侧默认 GBK, Lua 侧默认 UTF-8
-- 目录和文件上都能右键新建; 文件名可省略后缀, 自动补齐

local core = require "core"
local command = require "core.command"
local common = require "core.common"
local treeview = require "plugins.treeview"
-- 注意: 文件树用的是它自己 new 出来的 ContextMenu(不是 plugins.contextmenu)
local menu = treeview.contextmenu or require "plugins.contextmenu"

local PATHSEP = package.config:sub(1, 1)

core.log("[newfile] 插件已加载, 文件树实例: %s", tostring(treeview ~= nil))

local function tree_item()
  return treeview.hovered_item or treeview.selected_item
end

-- 新建到哪里: 目录项 -> 该目录; 文件项 -> 它所在的目录
local function target_dir(item)
  if item.type == "dir" then
    return item.abs_filename
  end
  return common.dirname(item.abs_filename)
end

-- 路径里含 \script\ 的算 Lua 侧, 其余(含中文"脚本")按 ASC 侧处理
local function is_lua_side(dir)
  local low = (dir or ""):lower()
  local sep = PATHSEP:lower()
  if low:find(sep .. "script" .. sep, 1, true) then return true end
  if low:sub(-(6 + #sep)) == sep .. "script" then return true end
  return false
end

-- 取一个不重名的候选名: name.asc / name_1.asc / name_2.asc ...
local function unique_path(dir, name, ext)
  local path = dir .. PATHSEP .. name .. "." .. ext
  if not system.get_file_info(path) then return path end
  for i = 1, 99 do
    path = dir .. PATHSEP .. name .. "_" .. i .. "." .. ext
    if not system.get_file_info(path) then return path end
  end
  return dir .. PATHSEP .. name .. "." .. ext
end

local function create(item, ext, enc)
  local dir = target_dir(item)
  core.command_view:enter("新建 ." .. ext .. " 文件 (" .. enc .. ")", {
    submit = function(text)
      text = text:match("^%s*(.-)%s*$")
      if text == "" then return end
      -- 用户自己带了后缀就原样用, 否则补默认后缀
      local name = text
      if not name:lower():match("%.[%w_]+$") then
        name = name .. "." .. ext
      end
      local path = unique_path(dir, name:gsub("%.[%w_]+$", ""), name:match("%.([%w_]+)$"))
      local fp = io.open(path, "a+")
      if not fp then
        core.error("无法创建文件: %s", path)
        return
      end
      fp:close()

      local doc = core.open_doc(path)
      if enc == "GBK" then
        doc.encoding = "GBK"
        doc.convert = true     -- 保存时 UTF-8 -> GBK
        doc.crlf = true        -- 与其它 .asc 保持一致
      else
        doc.encoding = "UTF-8"
        doc.convert = false    -- 原样按 UTF-8 保存
      end
      core.root_view:open_doc(doc)
      core.log("已创建 %s (%s)", path, enc)
    end,
  })
end

-- 右键是否落在文件树里: 右键不会把焦点切到树, 所以不能只判断 active_view
local function in_treeview(x, y)
  local tv = treeview
  if not tv or tv.visible == false then return false end
  if core.active_view == tv then return true end
  local p, s = tv.position, tv.size
  return p ~= nil and s ~= nil
    and x >= p.x and x < p.x + s.x
    and y >= p.y and y < p.y + s.y
end

-- 右键菜单: ASC 侧
menu:register(function(x, y)
  local item = tree_item()
  return item ~= nil and in_treeview(x, y) and not is_lua_side(target_dir(item))
end, {
  { text = "新建 ASC 文件",  command = "newfile:asc" },
  { text = "新建 文本文件",  command = "newfile:txt" },
})

-- 右键菜单: Lua 侧
menu:register(function(x, y)
  local item = tree_item()
  return item ~= nil and in_treeview(x, y) and is_lua_side(target_dir(item))
end, {
  { text = "新建 Lua 文件",  command = "newfile:lua" },
  { text = "新建 文本文件",  command = "newfile:txt" },
})

command.add(function()
  local item = tree_item()
  return item ~= nil and (core.active_view == treeview or menu.show_context_menu), item
end, {
  ["newfile:asc"] = function(item)
    create(item, "asc", "GBK")
  end,

  ["newfile:lua"] = function(item)
    create(item, "lua", "UTF-8")
  end,

  ["newfile:txt"] = function(item)
    if is_lua_side(target_dir(item)) then
      create(item, "txt", "UTF-8")
    else
      create(item, "txt", "GBK")
    end
  end,
})

-- 兜底: 空白文档(工具栏"新建"/Ctrl+N)另存为 .asc 时, 默认按 GBK 保存
local Doc = require "core.doc"
local raw_doc_save = Doc.save
function Doc:save(filename, abs_filename)
  local target = filename or self.filename
  if not self.convert and target and target:lower():sub(-4) == ".asc" then
    self.encoding = "GBK"
    self.convert = true
  end
  return raw_doc_save(self, filename, abs_filename)
end

