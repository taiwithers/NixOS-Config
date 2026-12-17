local autocmd = vim.api.nvim_create_autocmd -- Create autocommand

-- <leader>/<localleader> keys
vim.g.mapleader = " "
vim.g.maplocalleader = " "

require("options")
require("nix-paths")
local u = require("utils")

----------------------------------------------------------------------
--                            Filetypes                             --
----------------------------------------------------------------------

vim.filetype.add({
  extension = { mdx = "mdx", jinja = "jinja" },
  pattern = {
    [".*%.sh"] = "bash", -- default to bash rather than sh
    [".*/%.github[%w/]+workflows[%w/]+.*%.ya?ml"] = "yaml.github",
    [".*%.html%.jinja"] = "jinja", -- doesn't add functionality but does fix the ft icon
  },
})

----------------------------------------------------------------------
--                             autocmds                             --
----------------------------------------------------------------------

-- restore cursor position when opening a file
autocmd("BufReadPost", {
  pattern = "*",
  callback = function()
    local skipFileTypes = { "commit", "help" }
    local line = vim.fn.line("'\"")
    if
      line > 1
      and line <= vim.fn.line("$")
      and not vim.list_contains({ skipFileTypes, vim.bo.filetype })
      and vim.fn.line("$") < 2000
    then
      vim.cmd('normal! g`"')
      vim.notify("Restored cursor to line " .. line)
    end
  end,
})

-- create directories when saving files (allow creating the file /nonexistent/parents/get/created.txt)
autocmd("BufWritePre", {
  pattern = "*",
  callback = function()
    local file_path = vim.fn.expand("<afile>:p:h")
    if vim.fn.isdirectory(file_path) == 0 then
      vim.fn.mkdir(file_path, "p")
    end
  end,
})

-- activate spellcheck in certain filetypes
-- maybe change this so I can also activate/deactivate with a command or keybind
autocmd("BufEnter", {
  pattern = { "*" },

  callback = function()
    local filetypesWithSpell = { "markdown", "mdx", "plaintex", "text", "gitcommit", "rst" }
    if not vim.list_contains(filetypesWithSpell, vim.bo.filetype) then
      return
    end

    vim.opt_local.spellfile = u.get_spellfile()
    vim.opt_local.spell = true
    -- I  don't care about these types of issues
    vim.cmd("highlight clear  SpellRare")
    vim.cmd("highlight clear  SpellLocal")
  end,
})

-- change tab width to 4 in markdown
-- doing this with filetype markdown didn't work
autocmd("BufEnter", {
  pattern = { "*.md" },
  callback = function()
    vim.opt_local.shiftwidth = 4
    vim.opt_local.tabstop = 4
    vim.opt_local.softtabstop = 4
  end,
})

-- close neovim if the only open window is the quickfix list
autocmd("BufEnter", {
  pattern = { "*" },
  callback = function()
    if (vim.bo.filetype == "qf") and (#vim.api.nvim_list_wins() == 1) then
      vim.cmd("quit")
    end
  end,
})

-- set cwd from LSP root
-- this does mess with :restart if the current root is not the same as the initial root
-- but that might actually be an issue with :restart and relative file paths...
-- https://github.com/neovim/neovim/issues/39239
autocmd({ "BufWinEnter", "LspAttach" }, {
  pattern = "*",
  callback = function()
    local lsp_clients = vim.lsp.get_clients({ bufnr = vim.api.nvim_get_current_buf() })[1]
    if lsp_clients == nil then
      return
    end
    vim.cmd.lcd(lsp_clients["root_dir"])
    if vim.g.initial_directory == nil then
      vim.g.initial_directory = lsp_clients["root_dir"]
    end
  end,
})

----------------------------------------------------------------------
--                             Keymaps                              --
--                       (not plugin related)                       --
----------------------------------------------------------------------

-- remove some defaults (more removed elsewhere, in LSP and whichkey)
vim.keymap.del("n", "[A") -- first file
vim.keymap.del("n", "]A") -- last file
vim.keymap.del("n", "]a") -- next file
vim.keymap.del("n", "[a") -- previous file
vim.keymap.del("n", "[B") -- first buffer
vim.keymap.del("n", "]B") -- last buffer
vim.keymap.del("n", "]b") -- next buffer
vim.keymap.del("n", "[b") -- previous buffer
vim.keymap.del("n", "]<C-l>") -- first item in next file in location list
vim.keymap.del("n", "[<C-l>") -- first item in prev file in location list
vim.keymap.del("n", "]<C-q>") -- first item in next file in QF
vim.keymap.del("n", "[<C-q>") -- first item in prev file in QF
vim.keymap.del("n", "]<C-t>") -- next tag in new window
vim.keymap.del("n", "[<C-t>") -- previous tag in new window
vim.keymap.del("n", "[L") -- first item in location list
vim.keymap.del("n", "]L") -- last item in location list
vim.keymap.del("n", "[Q") -- first item in QF
vim.keymap.del("n", "]Q") -- last item in QF
vim.keymap.del("n", "]T") -- first tag
vim.keymap.del("n", "[T") -- last tag
vim.keymap.del("n", "]t") -- next tag
vim.keymap.del("n", "[t") -- previous tag
vim.keymap.del("n", "&") -- repeat last `:s`

-- save with ctrl s
vim.keymap.set({ "n", "i" }, "<C-s>", "<cmd>:w<cr>", { desc = ":w" })

-- duplicate line, comment out original
vim.keymap.set("n", "gcy", "yy<cmd>normal gcc<CR>p", { noremap = true, desc = "Duplicate line and comment original" })
vim.keymap.set(
  "v",
  "gy",
  u.duplicate_and_comment_visual_lines,
  { noremap = true, desc = "Duplicate selection and comment original" }
)

-- emacs binds on command line
vim.keymap.set("c", "<C-a>", "<Home>")
vim.keymap.set("c", "<C-e>", "<End>")

-- show/hide special windows
vim.keymap.set("n", "<leader>wq", u.toggle_qf_window, { desc = "Toggle QF" })
vim.keymap.set("n", "<leader>wl", u.toggle_loclist_window, { desc = "Toggle loclist" })
vim.keymap.set("n", "<leader>wh", "<cmd>:helpclose<cr>", { desc = "`:helpclose`" })

-- make direction of n/N absolute (not relative to whether /? was used)
vim.keymap.set("n", "n", "'Nn'[v:searchforward].'zv'", { expr = true, desc = "Next Search Result" })
vim.keymap.set({ "x", "o" }, "n", "'Nn'[v:searchforward]", { expr = true, desc = "Next Search Result" })
vim.keymap.set("n", "N", "'nN'[v:searchforward].'zv'", { expr = true, desc = "Prev Search Result" })
vim.keymap.set({ "x", "o" }, "N", "'nN'[v:searchforward]", { expr = true, desc = "Prev Search Result" })

-- don't un-select when >'ing lines
vim.keymap.set("x", "<", "<gv", { desc = "Dedent" })
vim.keymap.set("x", ">", ">gv", { desc = "Indent" })

-- text wrapping
vim.keymap.set("v", "<leader>r", ":!fmt -w80<cr>", { desc = "Wrap selection to 80 characters" })
vim.keymap.set("n", "<leader>R", "<C-v>:!fmt -w80<cr>", { desc = "Wrap line to 80 characters" })

-- jump through snippet regions like the completion list
vim.keymap.set({ "i", "s" }, "<c-n>", function()
  return vim.snippet.active({ direction = 1 }) and vim.snippet.jump(1)
end, { desc = "Jump to next snippet region" })
vim.keymap.set({ "i", "s" }, "<c-p>", function()
  return vim.snippet.active({ direction = -1 }) and vim.snippet.jump(-1)
end, { desc = "Jump to previous snippet region" })

-- skip rare words in spellcheck
vim.keymap.set("n", "]s", "]S", { desc = "Next misspelling" })
vim.keymap.set("n", "[s", "[S", { desc = "Previous misspelling" })

-- add descriptions
vim.keymap.set("n", "]q", "<cmd>cnext<cr>", { desc = "Next QF entry" })
vim.keymap.set("n", "[q", "<cmd>cnext<cr>", { desc = "Previous QF entry" })
vim.keymap.set("n", "]l", "<cmd>cnext<cr>", { desc = "Next loclist entry" })
vim.keymap.set("n", "[l", "<cmd>cnext<cr>", { desc = "Previous loclist entry" })

-- modify fold keybinds
vim.keymap.set("n", "zA", "zO", { desc = "Open all folds under cursor" }) -- default `zO`
vim.keymap.set("n", "z0", "zR", { desc = "Open all folds" }) -- default `zR`

-- join lines - but from previous
vim.keymap.set("n", "<leader>J", "kddpkJ", { desc = "Append previous line to this one" })

----------------------------------------------------------------------
--                         General Plugins                          --
----------------------------------------------------------------------
local mini_icons = require("mini.icons")
mini_icons.setup()
mini_icons.mock_nvim_web_devicons() -- required until lualine supports mini.icons

-- close buffers without changing window layout
require("mini.bufremove").setup()
vim.keymap.set({ "n" }, "<leader>dd", "<cmd>lua MiniBufremove.delete()<cr>", { desc = "Close buffer" })

-- jumps and yank history with mini.bracketed
require("mini.bracketed").setup({
  comment = { suffix = "" }, -- linewise comment
  diagnostic = { suffix = "" }, -- already exists
  file = { suffix = "" }, -- file on disk
  indent = { suffix = "" }, -- done by mini.indentscope
  location = { suffix = "" }, -- already exists
  oldfile = { suffix = "" },
  quickfix = { suffix = "" }, -- already exists
  treesitter = { suffix = "" },
  undo = { suffix = "" },
  yank = { suffix = "" }, -- not actually a jump, but replaces your last paste with the previous entry in paste history
  buffer = { suffix = "<leader>" }, -- replace <leader><tab>
  conflict = { suffix = "gc" }, -- git conflict
  jump = { suffix = "j" }, -- current buffer jumplist
  window = { suffix = "w" },
})
vim.keymap.set("n", "<leader>p[", function()
  MiniBracketed.yank("backward")
end, { desc = "Swap last [p]ut with older yank" })
vim.keymap.set("n", "<leader>p]", function()
  MiniBracketed.yank("forward")
end, { desc = "Swap last [p]ut with newer yank" })

-- statuscolumn git indicators
local gitsigns_symbols = {
  add = { text = "+" },
  change = { text = "~" },
  delete = { text = "-" },
  topdelete = { text = "^" }, -- first line(s) of file was deleted
  changedelete = { text = "&" }, -- first line(s) of file was deleted, AND this line was changed
  untracked = { text = "┆" },
}
local gitsigns = require("gitsigns")
gitsigns.setup({
  sign_priority = 1000, -- don't overlap marks
  preview_config = { title = "Git Blame" },
  signs = gitsigns_symbols,
  signs_staged = gitsigns_symbols,
})
vim.keymap.set({ "n" }, "<leader>gb", function()
  gitsigns.blame_line({ ignore_whitespace = true, full = true })
end, { desc = "View Git blame for current line" })
vim.keymap.set({ "n", "v" }, "]gh", function()
  gitsigns.nav_hunk("next")
end, { desc = "Next Git hunk" })
vim.keymap.set({ "n", "v" }, "[gh", function()
  gitsigns.nav_hunk("prev")
end, { desc = "Previous Git hunk" })

-- git conflicts to quickfix
require("headhunter").setup({ keys = false })
vim.keymap.set("n", "<leader>gc", "<cmd>HeadhunterQuickfix<cr>", { desc = "Send Git conflicts to QF" })

-- flash - fFtT motions and labelled search results
-- repeat fFtT motions with fFtT (as well as , ;)
-- fFtT travel across lines
require("flash").setup({
  labels = "aeichtsnuoybldwvkjxgrmfp", -- ordered by accessibility on based on keyboard layout
  search = { multi_window = false },
  label = { uppercase = false, min_pattern_length = 2 },
  modes = { search = { enabled = true } }, -- three-character jumps during /? searches
})

-- whichkey
require("which-key").setup({
  preset = "helix",
  expand = 2,
  plugins = { spelling = { suggestions = 8 } },
})
require("which-key").add({
  { "gr", group = "LSP" },
  { "<leader>f", group = "Find" },
  { "<leader>g", group = "Git" },
  { "<leader>w", group = "Special [W]indows" },
  { "zb", "<nop>", hidden = true },
  { "zc", "<nop>", hidden = true },
  { "zC", "<nop>", hidden = true },
  { "z<cr>", "<nop>", hidden = true },
  { "zd", "<nop>", hidden = true },
  { "zD", "<nop>", hidden = true },
  { "ze", "<nop>", hidden = true },
  { "zE", "<nop>", hidden = true },
  { "zf", "<nop>", hidden = true },
  { "zH", "<nop>", hidden = true },
  { "zL", "<nop>", hidden = true },
  { "zm", "<nop>", hidden = true },
  { "zM", "<nop>", hidden = true },
  { "zo", "<nop>", hidden = true },
  { "zO", "zO", hidden = true }, -- rebound to zA
  { "zr", "<nop>", hidden = true },
  { "zR", "zR", hidden = true }, -- rebound to z0
  { "zs", "<nop>", hidden = true },
  { "zt", "<nop>", hidden = true },
  { "zv", "<nop>", hidden = true },
  { "zx", "<nop>", hidden = true },
  { "<Plug>(fzf-normal)", "<nop>", hidden = true }, -- clogs whichkey
  { "[/", "<nop>", hidden = true }, -- jumping to C comments
  { "]/", "<nop>", hidden = true }, -- jumping to C comments
  { "]m", "<nop>", hidden = true }, -- next method start (intended for Java-like langs)
  { "]M", "<nop>", hidden = true }, -- next method end
  { "[m", "<nop>", hidden = true }, -- previous method start
  { "[M", "<nop>", hidden = true }, -- previous method end
  { "gh", "<nop>", hidden = true }, -- enter select mode (: h Select-mode)
  { "gH", "<nop>", hidden = true }, -- enter select mode (: h Select-mode)
  { "g<C-h>", "<nop>", hidden = true }, -- enter select mode (: h Select-mode)
  { "K", "<nop>", hidden = true }, -- nvim creates this on LspAttach
})
vim.keymap.set("n", "<leader>H", require("which-key").show, { desc = "Open which-key" })

-- fzf-lua as picker
local fzf_lua = require("fzf-lua")
fzf_lua.setup({
  file_icons = true,
  git_icons = true,
  winopts = {
    border = "rounded",
    height = 0.5,
    row = 0.5,
    col = 0.5,
    preview = { vertical = "up:60%", scrollbar = false },
  },
  oldfiles = { include_current_session = true },
  previewers = {
    builtin = {
      extensions = {
        ["png"] = { "chafa", "{file}" },
        ["jpg"] = { "chafa", "{file}" },
        ["svg"] = { "chafa", "{file}" },
        ["webp"] = { "chafa", "{file}" },
      },
    },
  },
  keymap = {
    builtin = {
      false,
      ["<C-j>"] = "preview-page-down",
      ["<C-k>"] = "preview-page-up",
      ["<C-/>"] = "toggle-help",
    },
    fzf = {
      false,
      ["ctrl-a"] = "beginning-of-line",
      ["ctrl-e"] = "end-of-line",
    },
  },
  actions = {
    files = {
      false,
      -- Pickers inheriting these actions:
      --   files, git_files, git_status, grep, lsp, oldfiles, quickfix, loclist,
      --   tags, btags, args, buffers, tabs, lines, blines
      ["enter"] = fzf_lua.actions.file_edit,
      ["ctrl-s"] = fzf_lua.actions.file_split,
      ["ctrl-v"] = fzf_lua.actions.file_vsplit,
      ["ctrl-i"] = fzf_lua.actions.toggle_ignore,
      ["ctrl-h"] = fzf_lua.actions.toggle_hidden,
    },
  },
  fzf_colors = true, -- generate colourscheme for picker area based on nvim colours
  -- picker-specific options
  files = { cwd_prompt = false },
  buffers = {
    actions = { ["ctrl-d"] = { fn = fzf_lua.actions.buf_del, reload = true } },
  },
  marks = {
    actions = { ["ctrl-d"] = { fn = fzf_lua.actions.mark_del, reload = true } },
  },
})
fzf_lua.register_ui_select(function(_, items)
  -- auto-calculate the height of the ui.select window based on number of entries
  local min_h, max_h = 0.15, 0.70
  local h = (#items + 4) / vim.o.lines
  if h < min_h then
    h = min_h
  elseif h > max_h then
    h = max_h
  end
  return { winopts = { height = h, width = 0.60, row = 0.40 } }
end)
local function find_files_from_git_or_cwd(opts)
  -- https://github.com/ibhagwan/fzf-lua/issues/140#issuecomment-920966786
  if not opts then
    opts = {}
  end
  opts.cwd = require("fzf-lua.path").git_root(vim.loop.cwd(), true) or vim.loop.cwd()
  opts.fzf_cli_args = ('--header="cwd = %s"'):format(vim.fn.shellescape(opts.cwd))
  fzf_lua.files(opts)
end
local function live_grep_from_project_git_root()
  local opts = {}
  if u.is_git_repo() then
    opts = { cwd = u.get_git_root() }
  end
  fzf_lua.live_grep(opts)
end
vim.keymap.set({ "n" }, "<leader>ff", find_files_from_git_or_cwd, { desc = "Files in project" })
vim.keymap.set({ "n" }, "<leader>fo", fzf_lua.oldfiles, { desc = "Oldfiles" })
vim.keymap.set({ "n" }, "<leader>fb", fzf_lua.buffers, { desc = "Buffers" })
vim.keymap.set({ "n" }, "<leader>fq", fzf_lua.quickfix, { desc = "Quickfix" })
vim.keymap.set({ "n" }, "<leader>fs", live_grep_from_project_git_root, { desc = "Grep in project" })
vim.keymap.set({ "n" }, "<leader>fm", fzf_lua.marks, { desc = "Marks" })
vim.keymap.set({ "n" }, "<leader>j", function()
  local recipes = vim.fn.systemlist("just --list --explain")

  if recipes[1] == "error: no justfile found" then
    vim.notify("No justfile found", vim.log.levels.ERROR)
    return
  end

  local window_width = string.len(recipes[1])

  -- remove any with arguments
  local valid_recipes = {}
  for _, entry in ipairs(recipes) do
    local recipe_name = vim.trim(vim.split(entry, "#")[1])
    if #vim.split(recipe_name, " ") == 1 then
      local entry_width = string.len(entry)
      table.insert(valid_recipes, entry)
      if entry_width > window_width then
        window_width = entry_width
      end
    end
  end
  table.insert(valid_recipes, 1, recipes[1]) -- add back the heading

  return require("fzf-lua").fzf_exec(valid_recipes, {
    winopts = {
      height = #valid_recipes + 6,
      width = window_width + 10,
      title = "just recipes",
    },
    fzf_opts = { ["--header-lines"] = 1 },
    actions = {
      default = function(selection)
        for _, sel in ipairs(selection) do
          local recipe_name = vim.trim(vim.split(sel, "#")[1])
          vim.system({ "just", recipe_name }, { text = true }, function(_)
            vim.notify(string.format("Finished `just %s`", recipe_name), vim.log.levels.INFO)
          end)
        end
      end,
    },
  })
end, { desc = "Run `just` command" })

-- yank ring (clipboard history)
-- also highlights yanked and put text with the YankyPut highlight group
require("yanky").setup({
  ring = {
    filter = function(entry, _)
      -- ignore whitespace-only yanks
      return vim.trim(entry.regcontents) ~= ""
    end,
  },
})
vim.keymap.set("n", "<leader>P", "<cmd>YankyRingHistory<cr>", { desc = "Yank history" })

-- terminals
require("toggleterm").setup()
local toggleterminal = require("toggleterm.terminal").Terminal
local shell = toggleterminal:new({ cmd = vim.o.shell })
local lazygit = toggleterminal:new({ cmd = "lazygit", dir = "git_dir", direction = "float", close_on_exit = true })
vim.keymap.set({ "t" }, "<Esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" }) -- causes problems w/ lazygit
vim.keymap.set({ "n" }, "<leader>tt", function()
  shell:toggle()
end, { desc = "Open terminal" })
vim.keymap.set({ "n" }, "<leader>gg", function()
  lazygit:toggle()
end, { desc = "Open lazygit" })

-- yazi integration
vim.keymap.set({ "n" }, "<leader>yy", "<cmd>Yazi<cr>", { desc = "Open yazi at current file" })
vim.keymap.set({ "n" }, "<leader>yY", "<cmd>Yazi cwd<cr>", { desc = "Open yazi at cwd" })
vim.g.loaded_netrwPlugin = 1 -- don't load native netrw
autocmd("UIEnter", {
  callback = function()
    require("yazi").setup({
      open_for_directories = true,
    })
  end,
})

----------------------------------------------------------------------
--                        Aesthetic Plugins                         --
----------------------------------------------------------------------

require("range-highlight").setup() -- highlight visual selection in cmdline
require("highlight-undo").setup() -- highlight text affected by "undo"
vim.cmd("packadd nohlsearch")

require("marks").setup() -- show marks on the left
-- not working w/ whichkey is known issue https://github.com/chentoast/marks.nvim/issues/113

require("mini.indentscope").setup({
  draw = { animation = require("mini.indentscope").gen_animation.none() },
})
vim.api.nvim_set_hl(0, "MiniIndentscopeSymbol", { fg = "#555555" })
vim.api.nvim_set_hl(0, "FoldColumn", { fg = "#CCCCCC" })

-- highlight git conflict markers
local mini_hipatterns = require("mini.hipatterns")
local function make_conflict_highlighter(text, hex)
  return { pattern = "^" .. text .. "$", group = mini_hipatterns.compute_hex_color_group(hex, "bg") }
end
mini_hipatterns.setup({
  highlighters = {
    git_conflict_start = make_conflict_highlighter("<<<<<<.*", "#f38ba8"),
    git_conflict_middle = make_conflict_highlighter("======*", "#555555"),
    git_conflict_end = make_conflict_highlighter(">>>>>>.*", "#f9e2af"),
  },
})

-- colourize hex, css, rgb colours
-- mini.hipatterns doesn't quite match this functionality
require("colorizer").setup({
  lazy_load = true,
  options = {
    parsers = {
      css = true,
      css_color = { enable = true },
      sass = { enable = true },
      xcolor = { enable = true },
    },
  },
})

-- style the command line and notifications
-- one day replace w/ stuff like mini.notify and ui2
-- issues: "buffer saved" messages, repeated notifs when moving through search results, cmdline/search completion window positioning
require("noice").setup({
  presets = {
    long_message_to_split = true,
    lsp_doc_border = true,
    command_palette = false,
  },
  -- cmdline and popupmenu together, lower than `command_palette = true` from noice wiki
  views = {
    cmdline_popup = {
      position = { row = 10, col = "50%" },
      size = { width = 60, height = "auto" },
    },
    popupmenu = { -- this is the cmd completion menu
      relative = "editor",
      position = { row = 13, col = "50%" }, -- row is cmdline_popup row + 3
      size = { width = 60, height = 5 },
      border = { style = "rounded", padding = { 0, 1 } },
      win_options = { winhighlight = { Normal = "Normal", FloatBorder = "DiagnosticInfo" } },
    },
  },
  lsp = {
    override = {
      ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
      ["vim.lsp.util.stylize_markdown"] = true,
      ["cmp.entry.get_documentation"] = true,
    },
  },
})
require("notify").setup({
  render = "wrapped-default",
  max_width = 60,
  minimum_width = 30,
})

local mode_colours = {
  normal = { primary = "#303030", contrast = "#eeeeee" },
  insert = { primary = "#9affff", contrast = "#303030" }, -- lualine auto uses this for visual mode
  visual = { primary = "#ae81ff", contrast = "#303030" },
  copy = { primary = "#fce094", contrast = "#303030" }, -- `IncSearch` highlight colour, used for TextYankPost
  delete = { primary = "#ff5189", contrast = "#303030" }, -- lualine moonfly replace colour
  command = { primary = "#245361", contrast = "#eeeeee" }, -- modes.nvim replace colour
}

-- colour line highlight based on current mode
require("modes").setup({
  colors = {
    copy = mode_colours.copy.primary,
    delete = mode_colours.delete.primary,
    format = mode_colours.visual.primary,
    insert = mode_colours.insert.primary,
    replace = mode_colours.delete.primary,
    visual = mode_colours.visual.primary,
  },
})

local function make_lualine_mode(colour_table, inactive)
  local gui = inactive and "nocombine" or "bold" -- slightly odd ternary assignment
  -- making "inactive" not bold gives differentiation in normal mode tabline buffers
  return {
    a = { bg = colour_table.primary, fg = colour_table.contrast, gui = gui },
    b = { bg = mode_colours.normal.primary, fg = "#aaaaaa" },
    c = { bg = mode_colours.normal.primary, fg = mode_colours.normal.contrast },
  }
end
require("nvim-navic").setup({ -- breadcrumbs provider
  lsp = {
    auto_attach = true,
    preference = { "basedpyright" }, -- use bpy over jinja
  },
})
local lualine_git_branch = require("lualine.components.branch.git_branch").get_branch
require("lualine").setup({
  options = {
    theme = {
      command = make_lualine_mode(mode_colours.command),
      inactive = make_lualine_mode(mode_colours.normal, true),
      insert = make_lualine_mode(mode_colours.insert),
      normal = make_lualine_mode(mode_colours.normal),
      replace = make_lualine_mode(mode_colours.delete),
      terminal = make_lualine_mode(mode_colours.command),
      visual = make_lualine_mode(mode_colours.visual),
    },
    component_separators = { left = "", right = "" },
    section_separators = { left = "", right = "" },
    global_status = true,
  },
  extensions = { "fzf", "quickfix", "toggleterm" }, -- understand additional filetypes
  sections = {
    lualine_a = { "mode" },
    lualine_b = {
      {
        "branch",
        color = function(_)
          return {
            fg = vim.list_contains({ "main", "master" }, lualine_git_branch()) and mode_colours.normal.contrast
              or mode_colours.visual.primary,
          }
        end,
        icon = "",
      },
      "diagnostics",
    },
    lualine_c = {
      {
        -- Add the macro recording status
        "macro",
        fmt = function()
          local reg = vim.fn.reg_recording()
          -- If a macro is being recorded, show "Recording @<register>"
          if reg ~= "" then
            return "Recording macro to register " .. reg
          else
            return ""
          end
        end,
        color = { fg = mode_colours.copy.primary },
        draw_empty = false,
      },
    },
    lualine_x = {},
    lualine_y = { { "filetype", icon_only = false }, "lsp_status" },
    lualine_z = { "location", { u.visually_selected_line_count, cond = u.in_visual_mode } },
  },
  tabline = {
    lualine_a = { { "buffers", use_mode_colors = true } },
    lualine_z = { { "tabs", use_mode_colors = true } },
  },
  winbar = {
    lualine_c = { { "navic", navic_opts = { click = true } } },
  },
  inactive_winbar = {
    lualine_c = { { "navic", navic_opts = { click = true } } },
  },
})

require("quicker").setup({
  opts = { number = true }, -- nvim options to set in the qf window
  keys = {
    { ">", require("quicker").toggle_expand, desc = "Toggle context lines" },
  }, -- keymaps for qf window only
  edit = { enabled = false },
  trim_leading_whitespace = "all",
})

----------------------------------------------------------------------
--                    Code/Text Editing Plugins                     --
----------------------------------------------------------------------

require("mini.surround").setup({
  mappings = {
    add = "ys",
    delete = "ds",
    find = "",
    find_left = "",
    highlight = "",
    replace = "cs",
    suffix_last = "",
    suffix_next = "",
  },
  search_method = "cover_or_next",
})
-- Remap adding surrounding to Visual mode selection
vim.keymap.del("x", "ys")
vim.keymap.set(
  "x",
  "S",
  [[:<C-u>lua MiniSurround.add('visual')<CR>]],
  { silent = true, desc = "Add surrounding pair around visual selection" }
)

-- comment with ctrl /
require("Comment.ft").set("mdx", { "{/*%s*/}", "{/**%s**/}" })
-- Comment.nvim uses the earlier part of the dotted filetype first, so  HTML-style commentstrings will always win out over Jinja style
-- Might be possible to make some buffer-local change where if the filetype ends with Jinja, use the Jinja commentstring
require("Comment.ft").set("jinja", "{#%s#}")
local toggle_comment = require("Comment.api").toggle.linewise.current
vim.keymap.set("n", "<C-_>", toggle_comment, { desc = "Toggle comment", remap = true })
vim.keymap.set("i", "<C-_>", toggle_comment, { desc = "Toggle comment" })

-- fix commenting in react files
require("ts_context_commentstring").setup({
  enable_autocmd = false,
})
require("Comment").setup({
  pre_hook = require("ts_context_commentstring.integrations.comment_nvim").create_pre_hook(),
})

-- create boxed comments
require("nvim-comment-frame").setup({
  disable_default_keymap = true,
  keymap = "",
  multiline_keymap = "",
})
vim.keymap.set("n", "<leader>c", require("nvim-comment-frame").add_multiline_comment, { desc = "Create boxed comment" })

-- markdown
require("markdown-plus").setup({
  features = {
    list_management = true,
    text_formatting = false,
    thematic_break = false,
    links = false,
    images = false,
    headers_toc = false,
    quotes = false,
    callouts = false,
    code_block = false,
    html_block_awareness = true,
    table = true,
    footnotes = false,
  },
  list = { checkbox_completion = { enabled = false } },
  keymaps = { enabled = false },
  filetypes = { "markdown", "mdx" },
})

autocmd({ "BufEnter", "BufWinEnter" }, {
  -- set keybindings for markdown plus
  pattern = { "*.md", "*.mdx" },
  callback = function()
    local function keyset(modes, lhs, rhs, desc)
      vim.keymap.set(modes, lhs, rhs, { desc = desc, buffer = true })
    end

    -- code blocks
    keyset("n", "<leader>C", "<Plug>(MarkdownPlusCodeBlockInsert)", "Insert code block")

    -- navigation
    keyset("n", "gn", "<Plug>(MarkdownPlusNextHeader)", "Go to next header")
    keyset({ "n" }, "gp", "<Plug>(MarkdownPlusPrevHeader)", "Go to previous header")

    -- tables

    -- open a picker for the more specific table functions
    vim.keymap.set({ "n" }, "<leader>mt", function()
      local commands = {
        { desc = "Create table", cmd = "lua require('markdown-plus.table.creator').create_table_interactive()" },
        { desc = "Format table", cmd = "lua require('markdown-plus.table.format').format_table()" },
        { desc = "Insert row below", cmd = "lua require('markdown-plus.table.manipulation').insert_row(false)" },
        { desc = "Insert column left", cmd = "lua require('markdown-plus.table.manipulation').insert_column(true)" },
        { desc = "Insert column right", cmd = "lua require('markdown-plus.table.manipulation').insert_column(false)" },
        { desc = "Delete column", cmd = "lua require('markdown-plus.table.manipulation').delete_column(false)" },
        { desc = "Duplicate column", cmd = "lua require('markdown-plus.table.manipulation').duplicate_column(false)" },
        { desc = "Move column left", cmd = "lua require('markdown-plus.table.manipulation').move_column_left()" },
        { desc = "Move column right", cmd = "lua require('markdown-plus.table.manipulation').move_column_right()" },
        { desc = "Clear cell", cmd = "lua require('markdown-plus.table.manipulation').clear_cell()" },
        { desc = "Sort by column", cmd = "lua require('markdown-plus.table.calculator').sort_by_column()" },
        {
          desc = "Sort by column (descending)",
          cmd = "lua require('markdown-plus.table.calculator').sort_by_column(false)",
        },
      }

      -- formatting function
      local separator = "|"
      local function format(item)
        return string.format("%-30s %s %s", item.desc, separator, item.cmd)
      end

      -- build command table
      local entries = {}
      for _, v in pairs(commands) do
        table.insert(entries, format(v))
      end

      -- sort and add header
      table.sort(entries)
      table.insert(entries, 1, format({ desc = "Description", cmd = "Command" }))

      return require("fzf-lua").fzf_exec(entries, {
        fzf_opts = { ["--header-lines"] = 1 },
        actions = {
          default = function(selection)
            for _, sel in ipairs(selection) do
              vim.cmd(vim.split(sel, separator)[2])
            end
          end,
        },
      })
    end, { desc = "Table commands" })

    keyset({ "n" }, "cic", "<Plug>(MarkdownPlusTableClearCell)i", "table [c]ell")
    keyset({ "n", "i" }, "<c-l>", "<Plug>(MarkdownPlusTableNavRight)", "Move to right cell")
    keyset({ "n", "i" }, "<c-h>", "<Plug>(MarkdownPlusTableNavLeft)", "Move to left cell")
    keyset({ "n", "i" }, "<c-j>", "<Plug>(MarkdownPlusTableNavDown)", "Move to below cell")
    keyset({ "n", "i" }, "<c-k>", "<Plug>(MarkdownPlusTableNavUp)", "Move to above cell")

    -- lists
    keyset({ "i" }, "<cr>", "<Plug>(MarkdownPlusListEnter)", "Add new list item")
    keyset({ "i" }, "<s-cr>", "<Plug>(MarkdownPlusListShiftEnter)", "Continue list item on next line")
    keyset({ "i" }, "<tab>", "<Plug>(MarkdownPlusListIndent)", "Indent list item")
    keyset({ "i" }, "<s-tab>", "<Plug>(MarkdownPlusListOutdent)", "Outdent list item")
    keyset({ "i" }, "<bs>", "<Plug>(MarkdownPlusListBackspace)", "Smart list backspace")
    keyset({ "n" }, "o", "<Plug>(MarkdownPlusNewListItemBelow)", "Add new list item below")
    keyset({ "n" }, "O", "<Plug>(MarkdownPlusNewListItemAbove)", "Add new list item above")
    keyset({ "n" }, "<leader>mc", "<Plug>(MarkdownPlusToggleCheckbox)", "Toggle checkbox")
  end,
})

-- vimtex
autocmd("FileType", {
  pattern = { "tex" },
  callback = function()
    require("which-key").add({
      { "<localleader>l", group = "VimTeX", icon = { icon = "" }, mode = "nxo" },
    })
    local function keyset(modes, lhs, rhs, desc)
      vim.keymap.set(modes, lhs, rhs, { desc = desc, buffer = true })
    end
    keyset("n", "<localleader>ll", "<plug>(vimtex-compile)", "Compile")
    keyset("n", "<localleader>lI", "<plug>(vimtex-info-full)", "Full information")
    keyset("n", "<localleader>lt", "<plug>(vimtex-toc-open)", "Table of Contents")
    keyset("n", "<localleader>lm", "<plug>(vimtex-imaps-list)", "Input mappings")
    keyset("n", "<localleader>la", "<plug>(vimtex-context-menu)", "Context menu")
    keyset("n", "dse", "<plug>(vimtex-env-delete)", "environment")
    keyset("n", "dsc", "<plug>(vimtex-cmd-delete)", "command")
    keyset("n", "ds$", "<plug>(vimtex-env-delete-math)", "math")
    keyset("n", "dsd", "<plug>(vimtex-delim-delete)", "delimiter")
    keyset("n", "cse", "<plug>(vimtex-env-change)", "environment")
    keyset("n", "csc", "<plug>(vimtex-cmd-change)", "command")
    keyset("n", "cs$", "<plug>(vimtex-env-change-math)", "math environment")
    keyset("n", "csd", "<plug>(vimtex-delim-change-math)", "delimiter")
    keyset("n", "tsf", "<plug>(vimtex-cmd-toggle-frac)", "fraction")
    keyset("n", "tsc", "<plug>(vimtex-cmd-toggle-star)", "command")
    keyset("n", "tse", "<plug>(vimtex-env-toggle-star)", "environment")
    keyset("n", "ts$", "<plug>(vimtex-env-toggle-math)", "math environment")
    keyset("n", "tsb", "<plug>(vimtex-env-toggle-break)", "break")
    keyset("n", "tsd", "<plug>(vimtex-delim-toggle-modifier)", "delimiter")
    keyset("n", "<leader>lad", "<plug>(vimtex-delim-add-modifiers)", "Add \\left and \\right")
    keyset("n", "K", "<plug>(vimtex-doc-package)", "See package documentation")

    keyset({ "x", "o" }, "ac", "<plug>(vimtex-ac)", "command")
    keyset({ "x", "o" }, "ic", "<plug>(vimtex-ic)", "command")
    keyset({ "x", "o" }, "ad", "<plug>(vimtex-ad)", "delimiter")
    keyset({ "x", "o" }, "id", "<plug>(vimtex-id)", "delimiter")
    keyset({ "x", "o" }, "ae", "<plug>(vimtex-ae)", "environment")
    keyset({ "x", "o" }, "ie", "<plug>(vimtex-ie)", "environment")
    keyset({ "x", "o" }, "a$", "<plug>(vimtex-a$)", "math")
    keyset({ "x", "o" }, "i$", "<plug>(vimtex-i$)", "math")
    keyset({ "x", "o" }, "aP", "<plug>(vimtex-aP)", "section")
    keyset({ "x", "o" }, "iP", "<plug>(vimtex-iP)", "section")
    keyset({ "x", "o" }, "am", "<plug>(vimtex-am)", "item")
    keyset({ "x", "o" }, "im", "<plug>(vimtex-im)", "item")

    keyset({ "n", "x", "o" }, "%", "<plug>(vimtex-%)", "Matching pair")
    keyset({ "n", "x", "o" }, "]]", "<plug>(vimtex-]])", "Next end of a section")
    keyset({ "n", "x", "o" }, "][", "<plug>(vimtex-][)", "Next beginning of a section")
    keyset({ "n", "x", "o" }, "[]", "<plug>(vimtex-[])", "Previous end of a section")
    keyset({ "n", "x", "o" }, "[[", "<plug>(vimtex-[[)", "Previous beginning of a section")
    keyset({ "n", "x", "o" }, "]m", "<plug>(vimtex-]m)", "Next start of an environment")
    keyset({ "n", "x", "o" }, "]M", "<plug>(vimtex-]M)", "Next end of an environment")
    keyset({ "n", "x", "o" }, "[m", "<plug>(vimtex-[m)", "Previous start of an environment")
    keyset({ "n", "x", "o" }, "[M", "<plug>(vimtex-[M)", "Previous end of an environment")
    keyset({ "n", "x", "o" }, "]n", "<plug>(vimtex-]n)", "Next start of math")
    keyset({ "n", "x", "o" }, "]N", "<plug>(vimtex-]N)", "Next end of math")
    keyset({ "n", "x", "o" }, "[n", "<plug>(vimtex-[n)", "Previous start of math")
    keyset({ "n", "x", "o" }, "[N", "<plug>(vimtex-[N)", "Previous end of math")
    keyset({ "n", "x", "o" }, "]r", "<plug>(vimtex-]r)", "Next start of frame environment")
    keyset({ "n", "x", "o" }, "]R", "<plug>(vimtex-]R)", "Next end of frame environment")
    keyset({ "n", "x", "o" }, "[r", "<plug>(vimtex-[r)", "Previous start of frame environment")
    keyset({ "n", "x", "o" }, "[R", "<plug>(vimtex-[R)", "Previous end of frame environment")
    keyset({ "n", "x", "o" }, "]/", "<plug>(vimtex-]/)", "Next start of a comment")
    keyset({ "n", "x", "o" }, "]*", "<plug>(vimtex-]star)", "Next end of a comment")
    keyset({ "n", "x", "o" }, "[/", "<plug>(vimtex-[/)", "Previous start of a comment")
    keyset({ "n", "x", "o" }, "[*", "<plug>(vimtex-[star)", "Previous end of a comment")

    keyset("i", "]]", "<plug>(vimtex-delim-close)", "Close environment/delimiter")
    keyset("x", "<leader>lse", "<plug>(vimtex-env-surround-visual)", "Surround selection with environment")
  end,
})

-- completion
local cmp = require("cmp")
local insert_completion_mapping = cmp.mapping.preset.insert({
  ["<C-Space>"] = cmp.mapping.complete(), -- open menu if not already there
  ["<CR>"] = cmp.mapping.confirm({ select = true }), -- accept first option/selected option
  ["<Down>"] = cmp.mapping.select_next_item(),
  ["<Up>"] = cmp.mapping.select_prev_item(),
  ["<C-n>"] = cmp.mapping.select_next_item(),
  ["<C-p>"] = cmp.mapping.select_prev_item(),
  -- <C-y>: accept selected option
  -- <C-e>: close menu
})
local cmdline_completion_mapping = cmp.mapping.preset.cmdline({
  ["<C-z>"] = cmp.config.disable,
  ["<S-Tab>"] = cmp.config.disable,
  -- keep the C-n and C-p mappings and C-e to close
  ["<Tab>"] = { c = cmp.mapping.confirm({ select = true }) }, -- same as insert mode <cr>
  ["<C-y>"] = { c = cmp.mapping.confirm({ select = true }) }, -- same as insert mode <cr>
  ["<C-e>"] = { c = cmp.mapping.disable }, -- conflicts w/ emacs-style <End>
  ["<cr>"] = { c = cmp.mapping.confirm({ select = false }) }, -- NOT same as insert mode
})
local global_snippets = {
  { trigger = "sheb", body = "#!/usr/bin/env $0" },
  {
    trigger = "lipsum",
    body = "Lorem ipsum dolor sit amet, officia excepteur ex fugiat reprehenderit enim labore culpa sint ad nisi Lorem pariatur mollit ex esse exercitation amet. Nisi anim cupidatat excepteur officia. Reprehenderit nostrud nostrud ipsum Lorem est aliquip amet voluptate voluptate dolor minim nulla est proident. Nostrud officia pariatur ut officia. Sit irure elit esse ea nulla sunt ex occaecat reprehenderit commodo officia dolor Lorem duis laboris cupidatat officia voluptate. Culpa proident adipisicing id nulla nisi laboris ex in Lorem sunt duis officia eiusmod. Aliqua reprehenderit commodo ex non excepteur duis sunt velit enim. Voluptate laboris sint cupidatat ullamco ut ea consectetur et est culpa et culpa duis.",
  },
}
local custom_snippets = {
  { ft = { "python" }, trigger = "def", body = "def ${1:name}(${2:args})->${3:None}:\n\t$0" },
  { ft = { "python" }, trigger = "main", body = "def main()->None:\n\t$0" },
  { ft = { "python" }, trigger = "ifmain", body = 'if __name__ == "__main__":\n\t${1:main()}' },
  { ft = { "python" }, trigger = "match", body = "match ${1:test}:\n\tcase ${2:result}:\n\t\t$0" },
  { ft = { "python" }, trigger = "multiline", body = '"""$0"""' },
  { ft = { "python" }, trigger = "from...import", body = "from ${1:pathlib} import ${2:Path}" },
  { ft = { "html", "jinja", "astro" }, trigger = "stylesheet", body = '<link rel="stylesheet" href="$0"/>' },
  {
    ft = { "html", "jinja", "astro" },
    trigger = "doctype",
    body = '<!doctype html>\n<html lang="en">\n\t<head>\n\t\t<meta charset="UTF-8">\n\t\t<meta name="viewport" content="width=device-width, initial-scale=1.0">\n\t\t<title>${1:Document}</title>\n\t</head>\n\t<body>\n\t\t$0\n\t</body>\n</html>',
  },
  {
    ft = { "html", "astro", "markdown" },
    trigger = "table",
    body = "<table>\n\t<caption>${1:Caption}</caption>\n\t<thead>\n\t\t<tr>\n\t\t\t<th>${2:Header Cell}</th>\n\t\t</tr>\n\t</thead>\n\t<tbody>\n\t\t<tr>\n\t\t\t<td>${3:Body Cell}</td>\n\t\t</tr>\n\t</tbody></table>",
  },
  {
    ft = { "css", "scss", "astro" },
    trigger = "media",
    body = "@media screen and (${1:max-width: 300px}) {\n\t$0\n}",
  },
  {
    ft = { "css", "scss", "astro" },
    trigger = "margin-padding-all-sides",
    body = "${1|padding,margin|}: ${2:top} ${3:right} ${4:bottom} ${5:left};",
  },
  {
    ft = { "lua" },
    trigger = "keymap",
    body = 'vim.keymap.set({"${1:n}"}, "${2:<leader>}", ${3:rhs}, { desc = "${4:description}" })',
  },
  { ft = { "jinja" }, trigger = "for", body = "{% for ${1:item} in ${2:iterable} %}\n\t$0\n{% endfor %}" },
  {
    ft = { "jinja" },
    trigger = "if",
    body = "{% if ${1:test} %}\n\t$0\n{% elif ${2:next_test} %}\n\t$3\n{% else %}\n\t$4\n{% endif %}",
  },
  { ft = { "jinja" }, trigger = "macro", body = "{% macro ${1:name}(${2:args}) -%}\n\t$0\n{%- endmacro %}" },
  { ft = { "jinja" }, trigger = "set-line", body = "{% set ${1:lhs} = $0 %}" },
  { ft = { "jinja" }, trigger = "set-block", body = "{% set ${1:lhs} %}\n\t$0\n{% endset %}" },
  { ft = { "jinja" }, trigger = "include", body = '{% include "$0" %}' },
  { ft = { "bash", "sh" }, trigger = "if", body = "if [[ ${1:condition} ]]; then\n\t${0}\nfi" },
  { ft = { "bash", "sh" }, trigger = "while", body = "while [[ ${1:condition} ]]; do\n\t${0}\ndone\n" },
  { ft = { "bash", "sh" }, trigger = "function", body = "${1:name} ()\n{\n\t${0}\n}" },
  { ft = { "bash", "sh" }, trigger = "set", body = "set -euo pipefail" },
  {
    ft = { "javascript", "typescript", "astro" },
    trigger = "event",
    body = "${1:document}.addEventListener('${2:event}', ${3:ev} => {\n\t${0}\n})",
  },
  {
    ft = { "javascript", "typescript", "astro" },
    trigger = "forEach",
    body = "${1:iterable}.forEach((${2:item}) => {\n\t${0}\n})",
  },
  {
    ft = { "javascript", "typescript", "astro" },
    trigger = "map",
    body = "${1:iterable}.map((${2:item}) => {\n\t${0}\n})",
  },
  {
    ft = { "javascript", "typescript", "astro" },
    trigger = "filter",
    body = "${1:iterable}.filter((${2:item}) => {\n\t${0}\n})",
  },
  {
    ft = { "javascript", "typescript", "astro" },
    trigger = "try/catch",
    body = "try {\n\t${0}\n} catch (${1:err}) {\n\t\n}",
  },
  {
    ft = { "javascript", "typescript", "astro" },
    trigger = "function",
    body = "function ${1:name} (${2:arguments}) {\n\t${0}\n}",
  },
  {
    ft = { "javascript", "typescript", "astro" },
    trigger = "ternary assignment",
    body = "const ${0} = ${1:cond} ? ${2:true} : ${3:false}",
  },
  {
    ft = { "javascript", "typescript", "astro" },
    trigger = "ifelse",
    body = { "if (${1:condition}) {", "\t$2", "}", "else if (${3:alternate}) {", "\t$4", "}", "else {", "\t$0", "}" },
  },
  {
    ft = { "javascript", "typescript", "astro" },
    trigger = "switch case",
    body = { "switch (${1:key}) {", "\tcase ${2:value}:", "\t\t$0", "\t\tbreak;", "", "\tdefault:", "\t\tbreak;", "}" },
  },
}

cmp.register_source("custom_snippets", u.custom_cmp_snippets(global_snippets, custom_snippets))
cmp.setup({
  snippet = {
    expand = function(args)
      vim.snippet.expand(args.body)
    end,
  },
  sources = cmp.config.sources({
    { name = "custom_snippets" },
    { name = "vimtex" },
    { name = "nvim_lsp" },
    { name = "nvim_lua" },
    { name = "buffer" },
    { name = "path" }, -- useful for markdown links etc
    { name = "scss", option = { folders = { "src/styles" } } },
  }),
  window = { completion = cmp.config.window.bordered() },
  mapping = insert_completion_mapping,
  formatting = {
    format = function(entry, vim_item)
      -- concatenate icon with type
      local icon, hl, _ = MiniIcons.get("lsp", vim_item.kind)
      vim_item.kind = string.format("%s %s", icon, vim_item.kind)
      vim_item.kind_hl_group = hl
      -- Source
      vim_item.menu = ({
        vimtex = "[VimTeX]" .. (vim_item.menu ~= nil and vim_item.menu or ""),
        buffer = "[Buffer]",
        nvim_lsp = "[LSP]",
        luasnip = "[LuaSnip]",
        nvim_lua = "[Lua]",
        latex_symbols = "[LaTeX]",
      })[entry.source.name]
      return vim_item
    end,
  },
  sorting = {
    comparators = {
      cmp.config.compare.offset, -- smaller offset -> higher ranking
      cmp.config.compare.exact, -- exact matches ?
      cmp.config.compare.scopes, -- locals above globals
      cmp.config.compare.score, -- higher score ??
      function(entry1, entry2)
        -- sort items starting w/ __ later in the list
        -- https://github.com/lukas-reineke/cmp-under-comparator/blob/master/lua/cmp-under-comparator/init.lua
        local _, entry1_under = entry1.completion_item.label:find("^_+")
        local _, entry2_under = entry2.completion_item.label:find("^_+")
        entry1_under = entry1_under or 0
        entry2_under = entry2_under or 0
        if entry1_under > entry2_under then
          return false
        elseif entry1_under < entry2_under then
          return true
        end
      end,
      cmp.config.compare.recently_used,
      cmp.config.compare.locality, -- used near cursor
      cmp.config.compare.kind, -- sort by LSP kind ?
      cmp.config.compare.sort_text, -- alphabetical
      cmp.config.compare.length, -- short items first
      cmp.config.compare.order, -- smaller id ??
    },
  },
})
cmp.setup.cmdline(":", {
  mapping = cmdline_completion_mapping,
  sources = { { name = "path" }, { name = "cmdline" }, { name = "cmdline_history" } },
  matching = { disallow_symbol_nonprefix_matching = false },
})
cmp.setup.cmdline({ "/", "?" }, {
  -- Use buffer source for '/' and '?' searches
  mapping = cmdline_completion_mapping,
  sources = { { name = "buffer" }, { name = "cmdline_history" } },
})

require("nvim-autopairs").setup()
cmp.event:on("confirm_done", require("nvim-autopairs.completion.cmp").on_confirm_done()) -- add brackets after fn names

-- formatting
local conform = require("conform")
vim.opt.formatexpr = "v:lua.require('conform').formatexpr()"
conform.setup({
  formatters = {
    black = {
      append_args = {
        "--target-version",
        "py311",
        "--target-version",
        "py312",
        "--target-version",
        "py313",
      },
    },
    isort = { append_args = { "--profile", "black" } },
    stylua = { append_args = { "--indent-type", "Spaces", "--indent-width", "2" } },
    prettier = {
      args = function(_, ctx)
        if vim.endswith(ctx.filename, ".astro") then
          return { "--stdin-filepath", "$FILENAME", "--plugin", vim.g.prettier_plugin_astro }
        elseif vim.endswith(ctx.filename, ".jinja") then
          return { "--stdin-filepath", "$FILENAME", "--plugin", vim.g.prettier_plugin_jinja, "--print-width", "100" }
        end
        return { "--stdin-filepath", "$FILENAME" }
      end,
    },
    rumdl = {
      append_args = {
        -- shared cache
        "--cache-dir",
        "/tmp/rumdl-cache",
        -- format tables
        "--config",
        "MD060.enabled=true",
        "--config",
        "MD060.style='aligned'",
        -- let the last column get long
        "--config",
        "MD060.loose-last-column=true",
        -- don't require blank lines before tables
        "--config",
        "MD058.minimum-before=0",
      },
    },
    yamlfmt = {
      prepend_args = { "-formatter", "retain_line_breaks=true" },
    },
  },
  formatters_by_ft = {
    lua = { "stylua" },
    just = { "just" },
    json = { "fixjson" },
    docker = { "dockerfmt" },
    sh = { "shfmt" },
    yaml = { "yamlfmt" },
    nix = { "nixfmt" },
    python = { "isort", "black" },
    markdown = { "rumdl", "injected" },
    mdx = { "rumdl" },
    astro = { "prettier" },
    jinja = { "prettier" },
    javascript = { "prettierd", "prettier", stop_after_first = true },
    typescript = { "prettierd", "prettier", stop_after_first = true },
    typescriptreact = { "prettierd", "prettier", stop_after_first = true },
    html = { "prettierd", "prettier", stop_after_first = true },
    rust = { "rustfmt" },
    scss = { "prettierd", "prettier", stop_after_first = true },
    css = { "prettierd", "prettier", stop_after_first = true },
    toml = { "taplo" },
  },
  format_on_save = function(bufnr)
    -- Disable with a buffer-local variable
    if vim.b[bufnr].disable_autoformat then
      vim.notify("Saving without formatting", vim.log.levels.INFO)
      return
    end
    return { timeout_ms = 1500, lsp_format = "fallback" }
  end,
})
vim.api.nvim_create_user_command("ConformBufferDisable", function()
  vim.b.disable_autoformat = true
end, { desc = "Disable autoformat for buffer" })
vim.api.nvim_create_user_command("ConformBufferEnable", function()
  vim.b.disable_autoformat = false
end, { desc = "Re-enable autoformat for buffer" })

----------------------------------------------------------------------
--                        LSP and Treesitter                        --
----------------------------------------------------------------------

-- show lsp diagnostics as virtual text at the end of the current line
vim.diagnostic.config({
  virtual_text = { current_line = true },
  underline = false,
  jump = {
    on_jump = function(_, bufnr)
      vim.diagnostic.open_float({
        bufnr = bufnr,
        scope = "cursor",
        focus = false,
      })
    end,
  },
})

-- show inlay hints (currently used by nixd for versions)
vim.lsp.inlay_hint.enable(true)

require("goto-preview").setup({
  width = 100,
  height = 12,
  border = { "↖", "─", "╮", "│", "╯", "─", "╰", "│" }, -- Border characters from lua/telescope/themes.lua
  focus_on_open = false,
  dismiss_on_move = true,
  vim_ui_input = true, -- pretty renaming window
  references = { provider = "fzf_lua" },
})
vim.keymap.set("n", "<F12>", require("goto-preview").goto_preview_definition, { desc = "Peek definition" })
vim.keymap.set("n", "<S-F12>", require("goto-preview").goto_preview_references, { desc = "Peek references" })
-- TODO: replace references peek with fzf_lua.lsp_references?

-- reference jumps
require("refjump").setup()

-- folds
require("ufo").setup()
vim.keymap.set("n", "z1", require("ufo").closeFoldsWith, { desc = "Fold level 1+" })
vim.keymap.set("n", "z2", function()
  require("ufo").closeFoldsWith(1)
end, { desc = "Fold level 2+" })

-- lsp
local capabilities = require("cmp_nvim_lsp").default_capabilities() -- from nvim-cmp
capabilities.textDocument.completion.completionItem.snippetSupport = true
capabilities.textDocument.foldingRange = {
  dynamicRegistration = false,
  lineFoldingOnly = true,
}
vim.lsp.config("*", {
  capabilities = capabilities,
  root_markers = { "flake.nix", ".git" },
})
local function lsp_root_markers(lsp_specific)
  return { lsp_specific, vim.lsp.config["*"].root_markers }
end

vim.lsp.config["astro-ls"] = {
  cmd = { "astro-ls", "--stdio" },
  filetypes = { "astro" },
  root_markers = lsp_root_markers({ "package.json", "tsconfig.json" }),
  init_options = { typescript = { tsdk = vim.g.tsdk } },
}
vim.lsp.config["lua-ls"] = {
  cmd = { "lua-language-server" },
  filetypes = { "lua" },
  root_markers = lsp_root_markers({ ".luarc.json", ".luarc.jsonc" }),
  settings = {
    Lua = {
      runtime = { version = "LuaJIT" },
      diagnostics = { globals = { "vim" } }, -- ignore undefined `vim`
    },
  },
}
vim.lsp.config["bash-ls"] = {
  cmd = { "bash-language-server", "start" },
  filetypes = { "sh", "bash" },
  settings = { bashIde = { globPattern = "*@(.sh|.inc|.bash|.command)" } },
}
vim.lsp.config["nixd"] = {
  cmd = { "nixd", "--inlay-hints=true" },
  filetypes = { "nix" },
  settings = { nixd = { nixpkgs = { expr = vim.g.nixpkgs_expr } } },
}
vim.lsp.config["ruff"] = {
  cmd = { "ruff", "server" },
  root_markers = lsp_root_markers({ "pyproject.toml" }),
  filetypes = { "python" },
  init_options = {
    settings = {
      configurationPreference = "filesystemFirst",
      lineLength = 88,
      organizeImports = false, -- use isort
      configuration = {
        lint = {
          pycodestyle = { ["ignore-overlong-task-comments"] = true },
          pydocstyle = { convention = "numpy" },
        },
      },
      lint = {
        --  https://docs.astral.sh/ruff/rules
        select = {
          "ANN",
          "BLE",
          "A",
          "C4",
          "DTZ",
          "EXE",
          "FA",
          "ISC",
          "ICN",
          "PT",
          "SIM",
          "ARG",
          "PTH",
          "NPY",
          "N",
          "E",
          "W",
          "D",
          "DOC",
          "F",
          "PL",
          "UP",
          "RUF",
          "FIX",
        }, -- select rulesets, like "E", "F"
        ignore = {
          "ANN401", -- explicit Any
          "BLE001", -- except Exception
          "D105", -- docstrings for dunder methods
          "D401", -- numpydoc "imperative mood"
          "E731", -- use of lambda functions
          "PLC0415", -- import not at top level
          "PLR2004", -- comparing against "magic" values
          "RUF012", -- typing.ClassVar
          "UP045", -- typing.Optional
          "W291", -- trailing whitespace
          "W293", -- blank line contains whitespace
        },
        future_annotations = true,
      },
      -- https://docs.astral.sh/ruff/editors/settings/#__tabbed_2_2
    },
  },
}

vim.lsp.config["ty"] = {
  cmd = { "ty", "server" },
  filetypes = { "python" },
  root_markers = vim.lsp.config["ruff"].root_markers,
  settings = {
    ty = {
      configuration = { rules = { ["unresolved-reference"] = "ignore" } },
      diagnosticMode = "off",
      inlayHints = { variableTypes = false, callArgumentNames = false },
    },
  },
}
vim.lsp.config["basedpyright"] = {
  cmd = { "basedpyright-langserver", "--stdio" },
  filetypes = { "python" },
  root_markers = vim.lsp.config["ruff"].root_markers,
  on_init = function(client, _)
    -- disable things that ruff is doing
    -- keep completion, definition, documentHighlight, documentLink, documentSymbol, hover,  inlayHint, references, rename
    if client.server_capabilities then
      client.server_capabilities.codeActionProvider = false
      client.server_capabilities.diagnosticProvider = false
    end
  end,
  settings = {
    basedpyright = {
      disableOrganizeImports = true, -- using isort
    },
    python = {
      pythonPath = vim.fn.exepath("python"), -- needed for basedpyright, even when starting nvim in a conda env
      analysis = {
        ignore = { "*" },
        diagnosticSeverityOverrides = {
          reportMissingTypeStubs = "none",
          reportUnusedCallResult = "none",
          reportUnusedImport = "none",
          reportUnusedVariable = "none",
          reportUnusedParameter = "none",
          reportUndefinedVariable = "none",
          reportAny = "none",
          reportExplicitAny = "none",
          reportUnknownMemberType = "none",
          reportUnknownParameterType = "none",
          reportUnknownArgumentType = "none",
          reportMissingParameterType = "none",
          reportUntypedFunctionDecorator = "none",
        },
        autoFormatStrings = true, -- template-string *should* do that
        inlayHints = { callArgumentNames = false, variableTypes = false },
      },
    },
  },
}
vim.lsp.config["css-ls"] = {
  filetypes = { "css", "scss" },
  cmd = { "vscode-css-language-server", "--stdio" },
  settings = { css = { validate = true }, scss = { validate = true } },
}
vim.lsp.config["ts-ls"] = {
  cmd = { "typescript-language-server", "--stdio" },
  filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
  init_options = { hostInfo = "neovim" },
  root_markers = lsp_root_markers({ "package.json", "tsconfig.json" }),
}
vim.lsp.config["mdx-ls"] = {
  cmd = { "mdx-language-server", "--stdio" },
  filetypes = { "mdx" },
  init_options = { typescript = { enabled = true, tsdk = vim.g.tsdk } },
}
vim.lsp.config["jinja-lsp"] = {
  root_markers = vim.lsp.config["ruff"].root_markers,
  filetypes = { "markdown.jinja", "html.jinja", "python" },
  cmd = { "jinja-lsp" },
  settings = {
    templates = { "./templates", "./includes", "./includes/templates" },
    backend = { "./src" },
    lang = "python",
    hide_undefined = true,
  },
}
vim.lsp.config["gh-actions-ls"] = {
  cmd = { "gh-actions-language-server", "--stdio" },
  capabilities = { workspace = { didChangeWorkspaceFolders = { dynamicRegistration = true } } },
  filetypes = { "yaml.github" },
  init_options = {}, -- needs to be present https://github.com/neovim/nvim-lspconfig/pull/3713#issuecomment-2857394868
}
vim.lsp.config["rust-analyzer"] = {
  cmd = { "rust-analyzer" },
  filetypes = { "rust" },
  root_dir = function(bufnr, on_dir)
    local fname = vim.api.nvim_buf_get_name(bufnr)
    local cargo_crate_dir = vim.fs.root(fname, { "Cargo.toml" })
    local cargo_workspace_root
    if cargo_crate_dir == nil then
      on_dir(
        vim.fs.root(fname, { "rust-project.json" })
          or vim.fs.dirname(vim.fs.find(".git", { path = fname, upward = true })[1])
      )
      return
    end

    local cmd = {
      "cargo",
      "metadata",
      "--no-deps",
      "--format-version",
      "1",
      "--manifest-path",
      cargo_crate_dir .. "/Cargo.toml",
    }
    vim.system(cmd, { text = true }, function(output)
      if output.code == 0 then
        if output.stdout then
          local result = vim.json.decode(output.stdout)
          if result["workspace_root"] then
            cargo_workspace_root = vim.fs.normalize(result["workspace_root"])
          end
        end
        on_dir(cargo_workspace_root or cargo_crate_dir)
      else
        vim.schedule(function()
          vim.notify(("[rust-analyzer] cmd failed with code %d: %s\n%s"):format(output.code, cmd, output.stderr))
        end)
      end
    end)
  end,
  settings = {
    ["rust-analyzer"] = {
      diagnostics = { enable = true },
      check = { command = "clippy" },
      lens = {
        debug = { enable = true },
        enable = true,
        implementations = { enable = true },
        references = {
          adt = { enable = true },
          enumVariant = { enable = true },
          method = { enable = true },
          trait = { enable = true },
        },
        run = { enable = true },
        updateTest = { enable = true },
      },
    },
  },
  before_init = function(init_params, config)
    -- See https://github.com/rust-lang/rust-analyzer/blob/eb5da56d839ae0a9e9f50774fa3eb78eb0964550/docs/dev/lsp-extensions.md?plain=1#L26
    if config.settings and config.settings["rust-analyzer"] then
      init_params.initializationOptions = config.settings["rust-analyzer"]
    end
    vim.lsp.commands["rust-analyzer.runSingle"] = function(command)
      local r = command.arguments[1]
      local cmd = { "cargo", unpack(r.args.cargoArgs) }
      if r.args.executableArgs and #r.args.executableArgs > 0 then
        vim.list_extend(cmd, { "--", unpack(r.args.executableArgs) })
      end

      local proc = vim.system(cmd, { cwd = r.args.cwd, env = r.args.environment })
      local result = proc:wait()

      if result.code == 0 then
        vim.notify(result.stdout, vim.log.levels.INFO)
      else
        vim.notify(result.stderr, vim.log.levels.ERROR)
      end
    end
  end,
}

local function start_lsp()
  vim.lsp.enable({
    "lua-ls",
    "nixd",
    "ty",
    -- "basedpyright",
    "css-ls",
    "astro-ls",
    "ts-ls",
    "mdx-ls",
    "bash-ls",
    "ruff",
    -- "jinja-lsp",
    "gh-actions-ls",
    "rust-analyzer",
  })
end
start_lsp()

vim.keymap.set({ "n" }, "grs", start_lsp, { desc = "Start LSP servers" })
vim.keymap.set({ "n" }, "gr", function()
  start_lsp()
  require("which-key").show({ keys = "gr" })
end, { desc = "Start LSP servers" })
vim.keymap.set("n", "grh", vim.lsp.buf.hover, { desc = "Show LSP hover information" })
vim.keymap.set("n", "grH", vim.diagnostic.open_float, { desc = "Show line diagnostic" })
vim.keymap.set("n", "grd", function()
  vim.diagnostic.setqflist({
    format = function(diagnostic)
      return diagnostic.message .. " [" .. diagnostic.code .. "]"
    end,
  })
end, { desc = "Send diagnostics to QF" })
vim.keymap.set("n", "grtd", function()
  fzf_lua.diagnostics_document({ winopts = { preview = { layout = "vertical", vertical = "up:30%" } } })
end, { desc = "Send diagnostics to fzf" })
vim.keymap.set("n", "<F2>", vim.lsp.buf.rename, { desc = "Rename symbol" })
vim.keymap.set({ "n", "i" }, "grD", fzf_lua.lsp_definitions, { desc = "Jump to definition" })
vim.keymap.set("n", "[d", function()
  u.diagnostic_jump(-1)
end, { desc = "Previous diagnostic" })
vim.keymap.set("n", "]d", function()
  u.diagnostic_jump(1)
end, { desc = "Next diagnostic" })
vim.keymap.set({ "n", "v" }, "gra", function()
  fzf_lua.lsp_code_actions({ winopts = { preview = { layout = "vertical", vertical = "up:30%" } } })
end, { desc = "Preview available code actions" })

-- Descriptions for defaults
vim.keymap.set("n", "gri", vim.lsp.buf.implementation, { desc = "Send implementations to QF" })
vim.keymap.set("n", "grr", vim.lsp.buf.references, { desc = "Send references to QF" })
vim.keymap.set("n", "grx", vim.lsp.codelens.run, { desc = "Run codelens" })
vim.keymap.del("n", "grt") -- jump to definition of type of current object
vim.keymap.del("n", "grn") -- rename
vim.keymap.del("n", "gO") -- list all symbols in document in the loc list
vim.keymap.del("n", "<C-w>d") -- open diagnostic in float
vim.keymap.del("n", "<C-w><C-d>") -- open diagnostic in float

-- if in certain buffer types, activate otter
autocmd("FileType", {
  pattern = { "markdown", "mdx", "just", "plaintex", "nix" },
  callback = require("otter").activate,
})

-- treesitter stuff
autocmd({ "BufEnter", "BufWinEnter" }, {
  callback = function()
    local ok, parsers = pcall(require, "nvim-treesitter.parsers")
    local ft_parts = vim.split(vim.bo.filetype, ".", { plain = true })
    local ts_filetype = ft_parts[#ft_parts] -- ft: html.jinja has ts parser 'jinja'
    if ok and parsers[ts_filetype] then
      -- vim.cmd("colorscheme miniautumn") -- for some reason the easiest way to tell if this works

      -- syntax highlighting
      vim.treesitter.start(vim.api.nvim_get_current_buf(), ts_filetype)
      -- needed to add arguments to treesitter.start because jinja filetype changed?
      if ts_filetype == "jinja" then
        vim.bo.syntax = "on" -- get both HTML (or other) AND jinja
      end

      -- folds are done with LSP and nvim-ufo

      -- indentation (from nvim-treesitter plugin)
      -- vim.bo.indentexpr = "v:lua.require('nvim-treesitter').indentexpr()"
      -- using `vim.o.smartindent = true` instead

      -- treesitter related plugins
      require("nvim-ts-autotag").setup({ aliases = { ["mdx"] = "html", ["jinja"] = "html" } })

      -- template/f-string conversion
      require("template-string").setup({
        filetypes = {
          "html",
          "typescript",
          "javascript",
          "typescriptreact",
          "javascriptreact",
          "python",
          "astro",
        },
        remove_template_string = true,
        restore_quotes = { normal = [["]] },
      })
      local ts_select = require("nvim-treesitter-textobjects.select").select_textobject
      local ts_jump = require("nvim-treesitter-textobjects.move")

      -- functions
      vim.keymap.set({ "x", "o" }, "if", function()
        ts_select("@function.inner", "textobjects")
      end, { desc = "Function definition" })
      vim.keymap.set({ "x", "o" }, "af", function()
        ts_select("@function.outer", "textobjects")
      end, { desc = "Function definition" })
      vim.keymap.set({ "n", "x", "o" }, "[f", function()
        ts_jump.goto_previous_start("@function.outer", "textobjects")
      end, { desc = "Jump to start of previous function" })
      vim.keymap.set({ "n", "x", "o" }, "[F", function()
        ts_jump.goto_previous_end("@function.outer", "textobjects")
      end, { desc = "Jump to end of previous function" })
      vim.keymap.set({ "n", "x", "o" }, "]f", function()
        ts_jump.goto_next_start("@function.outer", "textobjects")
      end, { desc = "Jump to start of next function" })
      vim.keymap.set({ "n", "x", "o" }, "]F", function()
        ts_jump.goto_next_end("@function.outer", "textobjects")
      end, { desc = "Jump to end of next function" })

      vim.keymap.set({ "n", "x", "o" }, "[a", function()
        ts_jump.goto_previous_start("@assignment.lhs", "textobjects")
      end, { desc = "Jump to lhs of previous assignment" })
      vim.keymap.set({ "n", "x", "o" }, "]a", function()
        ts_jump.goto_next_start("@assignment.rhs", "textobjects")
      end, { desc = "Jump to rhs of next assignment" })
      vim.keymap.set({ "n" }, "<leader>sp", function()
        require("nvim-treesitter-textobjects.swap").swap_next("@parameter.inner")
      end, { desc = "Swap current and next parameter" })
    end
  end,
})

-- https://github.com/danymat/neogen#default-cycling-support
require("neogen").setup({
  snippet_engine = "nvim",
  languages = { python = { template = { annotation_convention = "numpydoc" } } },
})
vim.keymap.set("n", "<leader>C", require("neogen").generate, { desc = "Generate docstring" })
