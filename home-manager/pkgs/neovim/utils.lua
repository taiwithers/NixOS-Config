local M = {}

----------------------------------------------------------------------
--                         Git Repositories                         --
----------------------------------------------------------------------

function M.is_git_repo()
  vim.fn.system("git rev-parse --is-inside-work-tree")
  return vim.v.shell_error == 0
end

function M.get_git_root()
  local dot_git_path = vim.fn.finddir(".git", ".;")
  return vim.fn.fnamemodify(dot_git_path, ":h")
end

function M.get_spellfile()
  local spellfile_name = ".nvim-spellfile.utf-8.add"

  local cwd_spellfile = vim.fs.joinpath(vim.uv.cwd(), spellfile_name)
  if vim.uv.fs_stat(cwd_spellfile) then
    return vim.fs.abspath(cwd_spellfile)
  elseif M.is_git_repo() then
    local git_spellfile = vim.fs.joinpath(M.get_git_root(), spellfile_name)
    local git_parent_spellfile = vim.fs.joinpath(vim.fs.dirname(M.get_git_root()), spellfile_name)
    if vim.uv.fs_stat(git_parent_spellfile) then
      return git_parent_spellfile
    elseif vim.uv.fs_stat(git_spellfile) then
      return git_spellfile
    end
  end
end

----------------------------------------------------------------------
--                         Complex keymaps                          --
----------------------------------------------------------------------

function M.duplicate_and_comment_visual_lines()
  -- Exit visual mode
  local esc = vim.api.nvim_replace_termcodes("<Esc>", true, false, true)
  vim.api.nvim_feedkeys(esc, "x", false)
  -- Get selection range
  local start_line = vim.fn.line("'<")
  local end_line = vim.fn.line("'>")
  -- Yank and paste below
  vim.cmd(start_line .. "," .. end_line .. "yank")
  vim.cmd((end_line + 1) .. "put")
  vim.api.nvim_feedkeys("gv", "n", false) -- Reselect pasted block
  vim.api.nvim_feedkeys("gc", "v", false) -- Comment the original selection
end

function M.toggle_qf_window()
  -- stolen from lazyvim (config/keymaps.lua)
  local success, err = pcall(vim.fn.getqflist({ winid = 0 }).winid ~= 0 and vim.cmd.cclose or vim.cmd.copen)
  if not success and err then
    vim.notify(err, vim.log.levels.ERROR)
  end
end

function M.toggle_loclist_window()
  -- stolen from lazyvim (config/keymaps.lua)
  local success, err = pcall(vim.fn.getloclist({ winid = 0 }).winid ~= 0 and vim.cmd.lclose or vim.cmd.lopen)
  if not success and err then
    vim.notify(err, vim.log.levels.ERROR)
  end
end

function M.diagnostic_jump(count_multiplier)
  vim.diagnostic.jump({
    wrap = true,
    count = count_multiplier * vim.v.count1,
  })
end

function M.fzf_files_from_git_or_cwd(opts)
  -- https://github.com/ibhagwan/fzf-lua/issues/140#issuecomment-920966786
  if not opts then
    opts = {}
  end
  opts.cwd = require("fzf-lua.path").git_root(vim.loop.cwd(), true) or vim.loop.cwd()
  opts.fzf_cli_args = ('--header="cwd = %s"'):format(vim.fn.shellescape(opts.cwd))
  require("fzf-lua").files(opts)
end

function M.fzf_live_grep_from_project_git_root()
  local opts = {}
  if M.is_git_repo() then
    opts = { cwd = M.get_git_root() }
  end
  require("fzf-lua").live_grep(opts)
end

local function fzf_exec_wrapper(lines, opts)
  local max_length = 0
  for _, line in ipairs(lines) do
    if string.len(line) > max_length then
      max_length = string.len(line)
    end
  end

  local default_opts = { winopts = { width = max_length + 11, height = #lines + 6 } }
  local all_opts = vim.tbl_deep_extend("force", default_opts, opts)
  return require("fzf-lua").fzf_exec(lines, all_opts)
end

function M.fzf_just_command()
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

  return fzf_exec_wrapper(valid_recipes, {
    winopts = { title = "just recipes" },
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
end

function M.fzf_markdown_plus_commands()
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
  local max_length = 0
  for _, v in pairs(commands) do
    local entry = format(v)
    if string.len(entry) > max_length then
      max_length = string.len(entry)
    end
    table.insert(entries, entry)
  end

  -- sort and add header
  table.sort(entries)
  table.insert(entries, 1, format({ desc = "Description", cmd = "Command" }))

  return fzf_exec_wrapper(entries, {
    fzf_opts = { ["--header-lines"] = 1 },
    winopts = { title = "Table Commands" },
    actions = {
      default = function(selection)
        for _, sel in ipairs(selection) do
          vim.cmd(vim.split(sel, separator)[2])
        end
      end,
    },
  })
end

----------------------------------------------------------------------
--                         Lualine helpers                          --
----------------------------------------------------------------------

function M.visually_selected_line_count()
  local starts = vim.fn.line("v")
  local ends = vim.fn.line(".")
  local count = starts <= ends and ends - starts + 1 or starts - ends + 1
  return count .. "V"
end
function M.in_visual_mode()
  return vim.fn.mode():find("[Vv]") ~= nil
end

----------------------------------------------------------------------
--                       Local snippet engine                       --
----------------------------------------------------------------------

-- https://www.reddit.com/r/neovim/comments/1cxfhom/builtin_snippets_so_good_i_removed_luasnip/
local function get_ft_snips(ft, ft_snippets)
  local ft_snips = {}
  for _, snippet in ipairs(ft_snippets) do
    if ft and vim.list_contains(snippet.ft, ft) then
      vim.list_extend(ft_snips, { snippet })
    end
  end
  return ft_snips
end
local function get_buf_snips(global_snippets, ft_snippets)
  local ft_parts = vim.split(vim.bo.filetype, ".", { plain = true })
  local snips = vim.list_slice(global_snippets)
  for _, ft in ipairs(ft_parts) do
    local ft_snips = get_ft_snips(ft, ft_snippets)
    vim.list_extend(snips, ft_snips)
  end
  vim.list.unique(snips)
  return snips
end
function M.custom_cmp_snippets(global_snippets, ft_snippets)
  local cmp_source = {}
  local cache = {}
  function cmp_source.complete(_, _, callback)
    local bufnr = vim.api.nvim_get_current_buf()
    if not cache[bufnr] then
      local completion_items = vim.tbl_map(function(s)
        local insertText = s.body
        if type(s.body) == "table" then
          insertText = vim.iter(s.body):join("\n")
        end
        local item = {
          word = s.trigger,
          label = s.trigger,
          kind = vim.lsp.protocol.CompletionItemKind.Snippet,
          insertText = insertText,
          insertTextFormat = vim.lsp.protocol.InsertTextFormat.Snippet,
        }
        return item
      end, get_buf_snips(global_snippets, ft_snippets))
      cache[bufnr] = completion_items
    end
    callback(cache[bufnr])
  end
  return cmp_source
end
return M
