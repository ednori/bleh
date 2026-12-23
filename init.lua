-- Personal (non-Google) Neovim config. Same setup as the work init.lua, minus
-- CiderLSP, CitC/Code Search pickers, sso:// plugins and /google path logic.
-- Install: copy to ~/.config/nvim/init.lua (needs Neovim 0.12+ for vim.pack).

vim.opt.expandtab = true
vim.opt.hlsearch = true
vim.opt.tabstop = 2
vim.opt.cursorcolumn = false
vim.opt.ignorecase = true
vim.opt.shiftwidth = 2
vim.opt.smartindent = true
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.termguicolors = true
vim.opt.undofile = true
vim.opt.signcolumn = "yes"
vim.opt.showtabline = 2
vim.opt.conceallevel = 1
vim.opt.winborder = "rounded"
vim.opt.cursorline = true
vim.opt.updatetime = 300 -- faster CursorHold (symbol highlight)
vim.opt.guicursor = {
  "n-c:block", -- Normal and Command-line = block
  "i:block",   -- Insert = block
  "v:block",   -- Visual = block
}

local map = vim.keymap.set
vim.g.mapleader = " "
vim.g.maplocalleader = " "
map('n', '<leader>w', ':write<CR>')
map('n', '<leader>q', ':quit<CR>')
map('n', '<leader>v', ':e $MYVIMRC<CR>')
map('n', '<leader>z', ':e ~/.config/zsh/.zshrc<CR>')
map('n', '<leader>s', ':e #<CR>')
map('n', '<leader>S', ':sf #<CR>')
map({ 'n', 'v' }, '<leader>y', '"+y')
map({ 'n', 'v' }, '<leader>c', '1z=')
map("n", "mm", "m", { desc = "Set mark" })
map("n", "mj", "`", { desc = "Jump to mark" })

map("n", "<Esc>", "<cmd>nohlsearch<CR><Esc>")

-- Highlight other uses of the symbol under the cursor. Requests are sent
-- per-client and errors are ignored, because some servers advertise
-- documentHighlight but reject it for certain filetypes.
vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
  callback = function(args)
    local bufnr = args.buf
    for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr, method = "textDocument/documentHighlight" })) do
      local params = vim.lsp.util.make_position_params(0, client.offset_encoding)
      client:request("textDocument/documentHighlight", params, function(err, result)
        if err or not result or not vim.api.nvim_buf_is_valid(bufnr) then return end
        vim.lsp.util.buf_highlight_references(bufnr, result, client.offset_encoding)
      end, bufnr)
      return
    end
  end
})

vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
  callback = function()
    vim.lsp.buf.clear_references()
  end
})

-- Automatically reload files changed on disk by other tools / agents.
vim.o.autoread = true
vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold" }, {
  command = "checktime",
})

vim.pack.add({
  { src = "https://github.com/chentoast/marks.nvim" },
  { src = "https://github.com/saghen/blink.lib" },
  { src = "https://github.com/saghen/blink.cmp" },

  { src = "https://github.com/tpope/vim-fugitive" },
  { src = "https://github.com/tjdevries/colorbuddy.nvim" },
  { src = "https://github.com/blazkowolf/gruber-darker.nvim" },
  { src = "https://github.com/iamcco/markdown-preview.nvim" },
  { src = "https://github.com/lewis6991/gitsigns.nvim" },
  { src = "https://github.com/ibhagwan/fzf-lua" },
  { src = "https://github.com/SmiteshP/nvim-navic" },
  { src = "https://github.com/utilyre/barbecue.nvim" },
  { src = "https://github.com/crispgm/nvim-tabline" },
  { src = "https://github.com/ednori/vivid" },
  { src = "https://github.com/ednori/chroma" },
  { src = "https://github.com/mbbill/undotree" },
  { src = "https://github.com/rose-pine/neovim" },
  { src = "https://github.com/xiyaowong/transparent.nvim" },
  { src = "https://github.com/stevearc/oil.nvim" },
  { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
  { src = "https://github.com/chomosuke/typst-preview.nvim" },
  { src = 'https://github.com/neovim/nvim-lspconfig' },
  { src = "https://github.com/mason-org/mason.nvim" },
  { src = "https://github.com/L3MON4D3/LuaSnip" },
  { src = "https://github.com/nvim-lua/plenary.nvim" },
  { src = "https://github.com/echasnovski/mini.diff" },
})

require "mason".setup()

-- gitsigns for git repos (jj workspaces are handled by mini.diff below).
require("gitsigns").setup({
  signs = {
    add = { text = "+" }, change = { text = "~" }, delete = { text = "-" },
    topdelete = { text = "-" }, changedelete = { text = "~" }, untracked = { text = "+" },
  },
})

-- mini.diff with a jj source: gutter marks show what the checked-out commit
-- (@) changes, compared with its parent (@-). Only attaches in jj workspaces,
-- so gitsigns keeps handling git repos. After `jj edit <rev>`, run :e to refresh.
local function jj_diff_attach(buf_id)
  if vim.fn.executable("jj") == 0 then return false end
  local path = vim.api.nvim_buf_get_name(buf_id)
  if path == "" then return false end
  local dir, name = vim.fs.dirname(path), vim.fs.basename(path)
  if vim.fn.isdirectory(dir) == 0 then return false end
  local root = vim.system({ "jj", "--no-pager", "root" }, { cwd = dir, text = true }):wait()
  if root.code ~= 0 then return false end -- not a jj workspace
  local show = vim.system({ "jj", "--no-pager", "--ignore-working-copy", "file", "show", "-r", "@-", name },
    { cwd = dir, text = true }):wait()
  -- A file that doesn't exist in the parent is new in this commit: empty reference.
  require("mini.diff").set_ref_text(buf_id, show.code == 0 and show.stdout or "")
end
require("mini.diff").setup({
  view = { style = "sign", signs = { add = "+", change = "~", delete = "-" } },
  source = { name = "jj", attach = jj_diff_attach },
  -- Defaults kept: ]h / [h next/prev hunk, ]H / [H last/first, gh apply, gH reset (operators).
})
map('n', '<leader>hp', function() require("mini.diff").toggle_overlay(0) end, { desc = "jj diff: toggle overlay" })

-- fzf-lua: files uses fd if installed, else rg; both respect .gitignore/.ignore.
-- In the picker: alt-i = toggle ignore files, alt-h = toggle hidden.
local fzf = require("fzf-lua")
fzf.setup({
  winopts = { height = 0.85, width = 0.85, preview = { layout = "flex" } },
  files = { cwd_prompt = false },
})
fzf.register_ui_select() -- use fzf-lua for vim.ui.select (code actions etc.)

local here = function() return vim.fn.expand("%:p:h") end
map('n', '<leader>sf', fzf.files, { desc = "Find files (cwd)" })
map('n', '<leader>sd', function() fzf.files({ cwd = here() }) end, { desc = "Find files in this dir" })
map('n', '<leader><leader>', fzf.buffers, { desc = "Buffers" })
map('n', '<leader>sg', fzf.live_grep, { desc = "Live grep (cwd)" })
map('n', '<leader>sG', function() fzf.live_grep({ cwd = here() }) end, { desc = "Live grep in this dir" })
map('n', '<leader>sw', fzf.grep_cword, { desc = "Grep word under cursor" })
map('v', '<leader>sw', fzf.grep_visual, { desc = "Grep selection" })
map('n', '<leader>so', fzf.oldfiles, { desc = "Recent files" })
map('n', '<leader>sh', fzf.helptags, { desc = "Help tags" })
map('n', '<leader>sk', fzf.keymaps, { desc = "Keymaps" })
map('n', '<leader>s.', fzf.resume, { desc = "Resume last picker" })
-- git pickers (replace the CitC ones from the work config)
map('n', '<leader>sm', fzf.git_status, { desc = "git: modified files" })
map('n', '<leader>sc', fzf.git_commits, { desc = "git: commits" })
-- LSP pickers
map('n', '<leader>sr', fzf.lsp_references, { desc = "LSP references" })
map('n', '<leader>si', fzf.lsp_implementations, { desc = "LSP implementations" })
map('n', '<leader>ss', fzf.lsp_document_symbols, { desc = "LSP document symbols" })
map('n', '<leader>sS', fzf.lsp_live_workspace_symbols, { desc = "LSP workspace symbols" })
map('n', '<leader>sx', fzf.diagnostics_document, { desc = "Diagnostics (buffer)" })

-- jj: pick from the files changed in a commit (default: the checked-out one, @).
local function jj_changed_files(rev)
  rev = rev or "@"
  local root = vim.fn.systemlist("jj --no-pager root")[1]
  if vim.v.shell_error ~= 0 or not root then
    vim.notify("Not in a jj workspace", vim.log.levels.WARN)
    return
  end
  fzf.fzf_exec("jj --no-pager --color=never diff -r " .. rev .. " --name-only", {
    cwd = root,
    prompt = "jj " .. rev .. "> ",
    previewer = "builtin",
    actions = fzf.defaults.actions.files, -- <CR> opens, <C-v> vsplit, etc.
  })
end
map('n', '<leader>sj', function() jj_changed_files() end, { desc = "jj: files changed in @" })
map('n', '<leader>sJ', function()
  vim.ui.input({ prompt = "jj rev: " }, function(rev)
    if rev and rev ~= "" then jj_changed_files(rev) end
  end)
end, { desc = "jj: files changed in a revision" })

-- LSP: servers come from mason (:Mason) or your PATH; nvim-lspconfig provides
-- the default cmd/filetypes/root markers for each.
vim.lsp.enable({ "vtsls", "jsonls", "pyright", "gopls", "solargraph", "jdtls", "lua_ls", "ocamllsp", "clangd",
  "rust_analyzer", "zls", "asm_lsp" })

-- yank highlight
vim.api.nvim_create_autocmd("TextYankPost", {
  desc = "Highlight when yanking (copying) text",
  group = vim.api.nvim_create_augroup("kickstart-highlight-yank", { clear = true }),
  callback = function()
    vim.highlight.on_yank()
  end,
})

map({ "n", "v", "i" }, '<DEL>', "<ESC>")
map('n', '<leader>fe', ":Oil<CR>")
map("n", "<leader>e", vim.diagnostic.open_float)
map("n", "<leader>q", vim.diagnostic.setloclist)
map("n", "<leader>rn", vim.lsp.buf.rename)
map("n", "<leader>ca", vim.lsp.buf.code_action)
map("n", "H", vim.lsp.buf.hover)
map("n", "<C-w>i", vim.lsp.buf.hover)
map("n", "gD", vim.lsp.buf.declaration)
map("n", "gd", vim.lsp.buf.definition)
map('n', '<leader>f', vim.lsp.buf.format)
map("i", "jk", "<Esc>")
map("i", "kj", "<Esc>")
map("n", "<leader>u", ":UndotreeToggle<CR>")
map("n", "<Up>", ":resize -2<CR>")
map("n", "<Down>", ":resize +2<CR>")
map("n", "<Left>", ":vertical resize -2<CR>")
map("n", "<Right>", ":vertical resize +2<CR>")
map("n", "<leader>tt", ":tabnew <CR>", { desc = "new tab" })
map("n", "<leader>td", ":tabclose <CR>", { desc = "close tab" })
map("n", "J", ":tabprevious <CR>", { desc = "prev tab" })
map("n", "K", ":tabnext <CR>", { desc = "next tab" })
map("v", "yy", '"+y')
map("n", "<leader>de", function()
  vim.diagnostic.enable(not vim.diagnostic.is_enabled())
end, { desc = "Toggle diagnostics (global)" })

-- blink.cmp v2: build the Rust fuzzy matcher if it's missing (no-op when
-- already built; rebuilds after a plugin update). Needs cargo (rustup).
require('blink.cmp').build():pwait()
require('blink.cmp').setup({
  keymap = {
    ['<C-y>'] = { 'accept' },
    ['<C-e>'] = { 'hide' },
    ['<C-n>'] = { 'select_next' },
    ['<C-p>'] = { 'select_prev' },
  },

  completion = {
    ghost_text = { enabled = true },
    menu = { auto_show = true },
  },

  sources = {
    default = { 'lsp', 'path', 'snippets', 'buffer' },
    providers = {
      lsp = {
        async = true,
        timeout_ms = 500,
      }
    }
  },
})

require('marks').setup()

map('i', '<C-q>', function()
  require('blink.cmp').show({ sources = { 'lsp' } })
end)

-- nvim-treesitter `main` branch (master does not support Neovim >= 0.12).
-- Parsers are built with the `tree-sitter` CLI; install only what you use.
require('nvim-treesitter').install({
  "lua", "vim", "vimdoc", "query", "markdown", "markdown_inline",
  "python", "go", "c", "cpp", "rust", "zig", "java", "ruby", "ocaml",
  "javascript", "typescript", "json", "yaml", "bash", "asm",
})
vim.api.nvim_create_autocmd("FileType", {
  callback = function(args)
    -- Start treesitter highlighting if a parser exists for this filetype.
    pcall(vim.treesitter.start, args.buf)
  end,
})
require('tabline').setup({})
require("barbecue").setup()
require("oil").setup({
  view_options = { show_hidden = true },
  skip_confirm_for_simple_edits = true,
  columns = {
    "permissions",
    "size",
  },
  keymaps = {
    ["g?"] = "actions.show_help",
    ["<CR>"] = "actions.select",
    ["<C-s>"] = { "actions.select", opts = { vertical = true }, },
    ["<C-h>"] = { "actions.select", opts = { horizontal = true }, },
    ["<C-t>"] = { "actions.select", opts = { tab = true } },
    ["<C-p>"] = "actions.preview",
    ["q"] = "actions.close",
    ["<C-l>"] = "actions.refresh",
    ["-"] = "actions.parent",
    ["_"] = "actions.open_cwd",
  },
})

-- Oil navigation: "-" opens the current file's dir; "-" again inside Oil goes up.
map("n", "-", "<cmd>Oil<CR>", { desc = "Oil: parent dir" })
map("n", "<leader>-", function() require("oil").toggle_float() end, { desc = "Oil: float" })

-- Project helpers -----------------------------------------------------------

-- Jump to the nearest build file (searching upward).
map("n", "<leader>gb", function()
  local b = vim.fs.find({ "BUILD", "BUILD.bazel", "Cargo.toml", "go.mod", "package.json", "pyproject.toml",
    "CMakeLists.txt", "Makefile", "build.zig", "pom.xml", "build.gradle", "build.gradle.kts" },
    { upward = true, path = vim.fn.expand("%:p:h") })[1]
  if b then vim.cmd.edit(b) else vim.notify("No build file found", vim.log.levels.WARN) end
end, { desc = "Go to build file" })

-- Alternate file: foo.cc <-> foo.h, foo_test.cc -> foo.cc, foo.go <-> foo_test.go,
-- src/main/java/.../Foo.java <-> src/test/java/.../FooTest.java.
map("n", "<leader>a", function()
  local f = vim.fn.expand("%:p")
  local base, ext = f:match("^(.*)%.(%w+)$")
  if not base then return end
  local cands = {}
  local src = base:match("^(.*)_test$")
  if ext == "go" then
    cands = src and { src .. ".go" } or { base .. "_test.go" }
  elseif ext == "cc" or ext == "cpp" then
    cands = src and { src .. "." .. ext, src .. ".h" } or { base .. ".h", base .. ".hpp", base .. "_test." .. ext }
  elseif ext == "h" or ext == "hpp" then
    cands = { base .. ".cc", base .. ".cpp", base .. ".c", base .. "_test.cc" }
  elseif ext == "c" then
    cands = { base .. ".h" }
  elseif ext == "java" or ext == "kt" then
    local jsrc = base:match("^(.*)Test$")
    if jsrc then
      cands = { (jsrc:gsub("/src/test/", "/src/main/")) .. "." .. ext, jsrc .. "." .. ext }
    else
      cands = { (base:gsub("/src/main/", "/src/test/")) .. "Test." .. ext, base .. "Test." .. ext }
    end
  end
  for _, c in ipairs(cands) do
    if vim.uv.fs_stat(c) then return vim.cmd.edit(c) end
  end
  vim.notify("No alternate file found", vim.log.levels.WARN)
end, { desc = "Alternate file" })

-- colors
require("rose-pine").setup({
  styles = {
    italic       = false,
    transparency = true,
  },
})

require("gruber-darker").setup({
  transparent = true, -- removes the background
  italic = {
    strings = false,
    comments = false,
  },
  underline = false, -- disables underline fonts
})

vim.cmd.colorscheme("chroma")
-- vim.cmd.colorscheme("rose-pine")
-- vim.cmd.colorscheme("gruber-darker")
vim.diagnostic.enable(false)

local ls = require("luasnip")
ls.setup({ enable_autosnippets = true })
map("i", "<C-e>", function() ls.expand_or_jump(1) end, { silent = true })
map({ "i", "s" }, "<C-J>", function() ls.jump(1) end, { silent = true })
map({ "i", "s" }, "<C-K>", function() ls.jump(-1) end, { silent = true })
vim.api.nvim_set_hl(0, "CursorLine", { bg = "#2e2e2e" })
