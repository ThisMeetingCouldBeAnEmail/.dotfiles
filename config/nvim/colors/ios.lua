-- ios: the same xcode-style syntax colours as the "iOS Dark" vs code theme,
-- on the apple system palette used by kitty, starship, bat and delta.
vim.cmd("hi clear")
if vim.fn.exists("syntax_on") == 1 then vim.cmd("syntax reset") end
vim.o.termguicolors = true
vim.o.background = "dark"
vim.g.colors_name = "ios"

local c = {
  bg = "#1f1f24", bg2 = "#26262b", bg3 = "#2c2c2e", line = "#23252b", sel = "#3f638b",
  fg = "#dfdfe0", dim = "#8e8e93", faint = "#636366", border = "#3a3a3c",
  comment = "#6c7986", keyword = "#fc5fa3", string = "#fc6a5d", number = "#d0bf69",
  type = "#5dd8ff", builtin = "#d0a8ff", func = "#41a1c0", bfunc = "#a167e6",
  preproc = "#fd8f3f", attr = "#bf8555", const = "#67b7a4", link = "#5482ff",
  red = "#ff453a", orange = "#ff9f0a", yellow = "#ffd60a", green = "#30d158", blue = "#0a84ff",
}

-- let kitty's translucent, blurred background show through, like the rest of the terminal
local transparent = vim.g.ios_transparent ~= false
if transparent then c.bg_main = "NONE" else c.bg_main = c.bg end

local hl = function(group, spec) vim.api.nvim_set_hl(0, group, spec) end
local groups = {
  -- editor
  Normal = { fg = c.fg, bg = c.bg_main }, NormalFloat = { fg = c.fg, bg = c.bg2 },
  FloatBorder = { fg = c.border, bg = c.bg2 }, FloatTitle = { fg = c.fg, bg = c.bg2, bold = true },
  CursorLine = { bg = "#2c2c2e" }, CursorColumn = { bg = c.line }, ColorColumn = { bg = c.line },
  LineNr = { fg = c.faint }, CursorLineNr = { fg = c.fg, bold = true }, SignColumn = { bg = c.bg_main },
  Visual = { bg = c.sel }, Search = { bg = "#5c5121", fg = c.fg }, IncSearch = { bg = c.yellow, fg = "#000000" },
  CurSearch = { link = "IncSearch" }, MatchParen = { bg = "#2f4560", bold = true },
  VertSplit = { fg = c.border }, WinSeparator = { fg = c.border },
  StatusLine = { fg = c.fg, bg = c.bg2 }, StatusLineNC = { fg = c.dim, bg = c.bg2 },
  TabLine = { fg = c.dim, bg = c.bg2 }, TabLineSel = { fg = c.fg, bg = c.bg3, bold = true }, TabLineFill = { bg = c.bg2 },
  Pmenu = { fg = c.fg, bg = c.bg2 }, PmenuSel = { fg = "#ffffff", bg = c.blue }, PmenuSbar = { bg = c.bg3 }, PmenuThumb = { bg = c.faint },
  NonText = { fg = c.border }, Whitespace = { fg = c.border }, EndOfBuffer = { fg = c.faint },
  Folded = { fg = c.dim, bg = c.bg2 }, FoldColumn = { fg = c.faint, bg = c.bg_main },
  Directory = { fg = c.type }, Title = { fg = c.keyword, bold = true },
  ErrorMsg = { fg = c.red }, WarningMsg = { fg = c.orange }, MoreMsg = { fg = c.blue }, Question = { fg = c.blue },
  Cursor = { fg = c.bg, bg = c.blue }, SpecialKey = { fg = c.faint },
  -- syntax
  Comment = { fg = c.comment, italic = true },
  Keyword = { fg = c.keyword, bold = true }, Statement = { fg = c.keyword, bold = true },
  Conditional = { link = "Keyword" }, Repeat = { link = "Keyword" }, Exception = { link = "Keyword" },
  StorageClass = { link = "Keyword" }, Boolean = { fg = c.keyword, bold = true },
  String = { fg = c.string }, Character = { fg = c.number }, Number = { fg = c.number }, Float = { fg = c.number },
  Constant = { fg = c.const }, Identifier = { fg = c.fg }, Function = { fg = c.func },
  Type = { fg = c.type }, Structure = { fg = c.type }, Typedef = { fg = c.type },
  PreProc = { fg = c.preproc }, Include = { fg = c.preproc }, Define = { fg = c.preproc }, Macro = { fg = c.preproc },
  Special = { fg = c.number }, Operator = { fg = c.fg }, Delimiter = { fg = c.fg },
  Tag = { fg = c.type }, Underlined = { fg = c.link, underline = true }, Todo = { fg = c.yellow, bold = true },
  Error = { fg = c.red },
  -- treesitter
  ["@comment"] = { link = "Comment" }, ["@keyword"] = { link = "Keyword" },
  ["@string"] = { link = "String" }, ["@string.escape"] = { fg = c.number }, ["@string.regexp"] = { fg = c.number },
  ["@number"] = { link = "Number" }, ["@boolean"] = { link = "Boolean" },
  ["@constant"] = { fg = c.const }, ["@constant.builtin"] = { fg = c.keyword, bold = true },
  ["@type"] = { fg = c.type }, ["@type.builtin"] = { fg = c.builtin },
  ["@function"] = { fg = c.func }, ["@function.call"] = { fg = c.func }, ["@function.method"] = { fg = c.func },
  ["@function.builtin"] = { fg = c.bfunc }, ["@constructor"] = { fg = c.type },
  ["@variable"] = { fg = c.fg }, ["@variable.builtin"] = { fg = c.keyword, bold = true },
  ["@variable.member"] = { fg = c.const }, ["@property"] = { fg = c.const }, ["@variable.parameter"] = { fg = c.fg },
  ["@attribute"] = { fg = c.attr }, ["@module"] = { fg = c.type }, ["@keyword.directive"] = { fg = c.preproc },
  ["@tag"] = { fg = c.type }, ["@tag.attribute"] = { fg = c.attr }, ["@tag.delimiter"] = { fg = c.dim },
  ["@punctuation"] = { fg = c.fg }, ["@operator"] = { fg = c.fg },
  ["@markup.heading"] = { fg = c.keyword, bold = true }, ["@markup.strong"] = { bold = true },
  ["@markup.italic"] = { italic = true }, ["@markup.raw"] = { fg = c.string },
  ["@markup.link.url"] = { fg = c.link, underline = true }, ["@markup.link"] = { fg = c.link },
  -- diagnostics, diff, git
  DiagnosticError = { fg = c.red }, DiagnosticWarn = { fg = c.orange }, DiagnosticInfo = { fg = c.blue }, DiagnosticHint = { fg = c.dim },
  DiagnosticUnderlineError = { undercurl = true, sp = c.red }, DiagnosticUnderlineWarn = { undercurl = true, sp = c.orange },
  DiagnosticUnderlineInfo = { undercurl = true, sp = c.blue }, DiagnosticUnderlineHint = { undercurl = true, sp = c.dim },
  DiffAdd = { bg = "#183522" }, DiffDelete = { bg = "#3b1d1f", fg = c.red }, DiffChange = { bg = "#1a2f3d" }, DiffText = { bg = "#244b66" },
  Added = { fg = c.green }, Removed = { fg = c.red }, Changed = { fg = c.blue },
  GitSignsAdd = { fg = c.green }, GitSignsDelete = { fg = c.red }, GitSignsChange = { fg = c.blue },
  LspReferenceText = { bg = c.bg3 }, LspReferenceRead = { bg = c.bg3 }, LspReferenceWrite = { bg = c.bg3 },
  LspInlayHint = { fg = c.faint, italic = true },
}
for group, spec in pairs(groups) do hl(group, spec) end

local term = { c.bg3, c.red, c.green, c.yellow, c.blue, "#bf5af2", "#64d2ff", c.fg,
               c.dim, "#ff6961", "#4ae168", "#ffe066", "#409cff", "#da8fff", "#8ae0ff", "#ffffff" }
for i, col in ipairs(term) do vim.g["terminal_color_" .. (i - 1)] = col end
