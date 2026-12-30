-- Lite XL user module (loaded at startup and on every user-module reload)
-- UTF-8, no BOM.

local style = require "core.style"
local renderer = require "renderer"
local config = require "core.config"

-- ---------------------------------------------------------------------------
-- 1) CJK fallback fonts.
--    Lite XL renders with a font group: primary font first, CJK font second.
--    Keep the original (pre-theme) fonts so re-running this file never nests
--    groups (nested font groups are not supported).
--    NOTE: core/strict.lua forbids reading/writing undeclared globals, so the
--    base fonts must be stored via rawget/rawset on _G.
-- ---------------------------------------------------------------------------
local base_fonts = rawget(_G, "ASSA_BASE_FONTS")
if not base_fonts then
  base_fonts = { font = style.font, code_font = style.code_font, big_font = style.big_font }
  rawset(_G, "ASSA_BASE_FONTS", base_fonts)
end

-- Primary: the font our old editer used (per-user install; family
-- "等距更纱黑体 SC SemiBold"). Lite XL's bundled FiraSans/JetBrainsMono and
-- Microsoft YaHei stay behind it only as glyph fallbacks.
-- 字体随包分发（user\fonts\），不依赖本机用户字体目录
local SARASA = USERDIR .. PATHSEP .. "fonts" .. PATHSEP .. "SarasaTermSC-Regular.ttf"
local CJK_FONT = "C:/Windows/Fonts/msyh.ttc" -- Microsoft YaHei (first face of collection)
local ok_s, sarasa = pcall(renderer.font.load, SARASA, 15 * SCALE)
if not ok_s or not sarasa then sarasa = base_fonts.font end
local ok_c, cjk = pcall(renderer.font.load, CJK_FONT, 15 * SCALE)
if not ok_c or not cjk then cjk = base_fonts.font end

style.font = renderer.font.group { sarasa, base_fonts.font, cjk }
style.code_font = renderer.font.group { sarasa, base_fonts.code_font, cjk }
if base_fonts.big_font then
  style.big_font = renderer.font.group { sarasa, base_fonts.big_font, cjk }
end

-- ---------------------------------------------------------------------------
-- 2) Indentation: 4 spaces (same convention as ScriptEditor).
--    Tab key inserts soft tabs, Shift+Tab removes up to one indent level.
-- ---------------------------------------------------------------------------
config.tab_type = "soft"
config.indent_size = 4

-- ---------------------------------------------------------------------------
-- 3) Small comfort tweaks (safe defaults, tweak freely).
-- ---------------------------------------------------------------------------
config.highlight_current_line = true
config.line_height = 1.25

-- ---------------------------------------------------------------------------
-- 4) Disable the workspace plugin so it does not overwrite the custom
--    layout built by user/plugins/assa_layout.lua on restart.
-- ---------------------------------------------------------------------------
config.plugins.workspace = false

-- ---------------------------------------------------------------------------
-- 5) Project root switching now lives in user/plugins/assa_layout.lua
--    (switch_mode): the file tree points at script\ (lua mode) / 脚本\
--    (asc mode) and shows nothing else.
-- ---------------------------------------------------------------------------
