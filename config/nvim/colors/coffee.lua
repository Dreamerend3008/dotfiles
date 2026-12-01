-- Coffee colorscheme (dark: Bearded Coffee + Roasted Orange, light: Soft Coffee Cream)
vim.cmd("highlight clear")
if vim.fn.exists("syntax_on") == 1 then
  vim.cmd("syntax reset")
end
vim.g.colors_name = "coffee"

local palettes = {
  dark = {
    bg = "#19161a", bg1 = "#211d22", bg2 = "#2a252b", bg3 = "#342e35", sel = "#4a3a30",
    fg = "#f4efe9", fg_muted = "#b7a89a", dim = "#8b7c70",
    accent = "#d98a54", caramel = "#ddb892", coffee = "#c8a27a",
    red = "#d08770", green = "#a3be8c", yellow = "#ebcb8b", blue = "#8fbcbb", purple = "#b48ead",
  },
  light = {
    bg = "#e4dad0", bg1 = "#d9cdc0", bg2 = "#cdbfb0", bg3 = "#b8a694", sel = "#c7b6a3",
    fg = "#1e1610", fg_muted = "#4d3d32", dim = "#6b5a4e",
    accent = "#8c522c", caramel = "#7a4624", coffee = "#6e4a31",
    red = "#9e3b24", green = "#38663a", yellow = "#8a5f14", blue = "#2f577a", purple = "#6e477d",
  },
}

local p = palettes[vim.o.background == "light" and "light" or "dark"]
local hl = function(group, opts) vim.api.nvim_set_hl(0, group, opts) end

-- Core UI
hl("Normal", { fg = p.fg, bg = p.bg })
hl("NormalFloat", { fg = p.fg, bg = p.bg1 })
hl("FloatBorder", { fg = p.accent, bg = p.bg1 })
hl("CursorLine", { bg = p.bg1 })
hl("CursorLineNr", { fg = p.accent, bold = true })
hl("LineNr", { fg = p.dim })
hl("SignColumn", { bg = p.bg })
hl("Visual", { bg = p.sel })
hl("Search", { fg = p.bg, bg = p.yellow })
hl("IncSearch", { fg = p.bg, bg = p.accent, bold = true })
hl("MatchParen", { fg = p.accent, bg = p.bg2, bold = true })
hl("StatusLine", { fg = p.fg, bg = p.bg2 })
hl("StatusLineNC", { fg = p.dim, bg = p.bg1 })
hl("VertSplit", { fg = p.bg3 })
hl("WinSeparator", { fg = p.bg3 })
hl("Pmenu", { fg = p.fg, bg = p.bg1 })
hl("PmenuSel", { fg = p.fg, bg = p.sel, bold = true })
hl("PmenuSbar", { bg = p.bg2 })
hl("PmenuThumb", { bg = p.dim })
hl("TabLine", { fg = p.fg_muted, bg = p.bg1 })
hl("TabLineSel", { fg = p.accent, bg = p.bg2, bold = true })
hl("TabLineFill", { bg = p.bg1 })
hl("Folded", { fg = p.fg_muted, bg = p.bg1 })
hl("NonText", { fg = p.bg3 })
hl("EndOfBuffer", { fg = p.bg3 })
hl("Directory", { fg = p.blue, bold = true })
hl("Title", { fg = p.accent, bold = true })
hl("ErrorMsg", { fg = p.red, bold = true })
hl("WarningMsg", { fg = p.yellow, bold = true })

-- Syntax
hl("Comment", { fg = p.dim, italic = true })
hl("Constant", { fg = p.yellow })
hl("String", { fg = p.green })
hl("Character", { fg = p.green })
hl("Number", { fg = p.yellow })
hl("Boolean", { fg = p.accent })
hl("Identifier", { fg = p.fg })
hl("Function", { fg = p.blue })
hl("Statement", { fg = p.purple })
hl("Keyword", { fg = p.purple })
hl("Conditional", { fg = p.purple })
hl("Repeat", { fg = p.purple })
hl("Operator", { fg = p.caramel })
hl("PreProc", { fg = p.accent })
hl("Type", { fg = p.coffee })
hl("Special", { fg = p.accent })
hl("Delimiter", { fg = p.fg_muted })
hl("Todo", { fg = p.bg, bg = p.yellow, bold = true })

-- Treesitter links
hl("@variable", { fg = p.fg })
hl("@variable.builtin", { fg = p.accent })
hl("@parameter", { fg = p.fg_muted })
hl("@property", { fg = p.caramel })
hl("@field", { fg = p.caramel })
hl("@function", { link = "Function" })
hl("@function.builtin", { fg = p.blue, italic = true })
hl("@keyword", { link = "Keyword" })
hl("@type", { link = "Type" })
hl("@string", { link = "String" })
hl("@number", { link = "Number" })
hl("@comment", { link = "Comment" })
hl("@punctuation.bracket", { fg = p.fg_muted })
hl("@punctuation.delimiter", { fg = p.fg_muted })

-- Diagnostics & Git
hl("DiagnosticError", { fg = p.red })
hl("DiagnosticWarn", { fg = p.yellow })
hl("DiagnosticInfo", { fg = p.blue })
hl("DiagnosticHint", { fg = p.coffee })
hl("DiagnosticUnderlineError", { sp = p.red, undercurl = true })
hl("DiagnosticUnderlineWarn", { sp = p.yellow, undercurl = true })
hl("DiffAdd", { fg = p.green, bg = p.bg1 })
hl("DiffChange", { fg = p.yellow, bg = p.bg1 })
hl("DiffDelete", { fg = p.red, bg = p.bg1 })
hl("GitSignsAdd", { fg = p.green })
hl("GitSignsChange", { fg = p.yellow })
hl("GitSignsDelete", { fg = p.red })

-- Telescope
hl("TelescopeNormal", { fg = p.fg, bg = p.bg1 })
hl("TelescopeBorder", { fg = p.accent, bg = p.bg1 })
hl("TelescopeSelection", { fg = p.fg, bg = p.sel, bold = true })
hl("TelescopeMatching", { fg = p.accent, bold = true })
