-- ── Closs Neovim Configuration (ported from nixvim.nix for CachyOS) ─────────
-- Self-bootstrapping via lazy.nvim with the Closs Base16 palette, flat lualine,
-- Telescope, Treesitter, nvim-cmp, and native LSP.

vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- ── Options ─────────────────────────────────────────────────────────────────
local opt = vim.opt
opt.mouse = ""
opt.guicursor = "n-v-c:block-blinkon1-CursorInsert,i:block-CursorInsert"
opt.number = true
opt.relativenumber = true
opt.tabstop = 2
opt.shiftwidth = 2
opt.softtabstop = 2
opt.expandtab = true
opt.smartindent = true
opt.wrap = false
opt.swapfile = false
opt.backup = false
opt.undofile = true
opt.hlsearch = false
opt.incsearch = true
opt.termguicolors = true
opt.scrolloff = 8
opt.signcolumn = "no"
opt.cmdheight = 0
opt.updatetime = 50
opt.colorcolumn = "80"
opt.conceallevel = 3
opt.foldmethod = "expr"
opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
opt.foldlevel = 99
opt.foldnestmax = 1
opt.splitright = true
opt.isfname:append("@-@")

-- Invisible split borders (panes distinguished by bg color only)
opt.fillchars = {
  vert = " ", horiz = " ", horizup = " ", horizdown = " ",
  vertleft = " ", vertright = " ", verthoriz = " ",
}

-- ── Autocommands ────────────────────────────────────────────────────────────
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "markdown", "text", "gitcommit" },
  command = "setlocal wrap textwidth=80",
})

vim.api.nvim_create_autocmd("VimResized", {
  pattern = "*",
  command = "wincmd =",
})

-- Strip italics from every highlight group & keep statusline transparent
local function apply_closs_hl_fixes()
  for _, group in ipairs(vim.fn.getcompletion("", "highlight")) do
    local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = group })
    if ok and hl and hl.italic then
      hl.italic = false
      pcall(vim.api.nvim_set_hl, 0, group, hl)
    end
  end
  vim.cmd("hi StatusLine guibg=NONE ctermbg=NONE | hi StatusLineNC guibg=NONE ctermbg=NONE")
end

vim.api.nvim_create_autocmd({ "ColorScheme", "VimEnter" }, {
  pattern = "*",
  callback = apply_closs_hl_fixes,
})

-- ── Bootstrap lazy.nvim ─────────────────────────────────────────────────────
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  vim.fn.system({
    "git", "clone", "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable", lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

-- Closs Base16 palette
local closs_palette = {
  base00 = "#151516",
  base01 = "#1c1c1e",
  base02 = "#2c2c2e",
  base03 = "#636366",
  base04 = "#9a9a9f",
  base05 = "#ebebf0",
  base06 = "#ebebf0",
  base07 = "#ffffff",
  base08 = "#d98b80",
  base09 = "#d6a27c",
  base0A = "#d8c38e",
  base0B = "#a7b98f",
  base0C = "#93b8b1",
  base0D = "#94aac2",
  base0E = "#b8a0bc",
  base0F = "#b4bea4",
}

-- ── Plugins ─────────────────────────────────────────────────────────────────
require("lazy").setup({
  {
    "RRethy/base16-nvim",
    lazy = false,
    priority = 1000,
    config = function()
      require("base16-colorscheme").with_config({
        telescope = true,
        indentblankline = true,
        notify = true,
        ts_rainbow = true,
        cmp = true,
        illuminate = true,
      })
      require("base16-colorscheme").setup(closs_palette)
      apply_closs_hl_fixes()
    end,
  },

  {
    "xiyaowong/transparent.nvim",
    lazy = false,
    config = function()
      require("transparent").setup({
        extra_groups = {
          "StatusLine",
          "StatusLineNC",
          "lualine_c_normal",
          "lualine_c_inactive",
        },
      })
      pcall(vim.cmd, "TransparentEnable")
    end,
  },

  { "nvim-tree/nvim-web-devicons", lazy = true },
  { "folke/which-key.nvim", event = "VeryLazy", opts = {} },
  { "kdheepak/lazygit.nvim", cmd = { "LazyGit", "LazyGitConfig", "LazyGitCurrentFile" }, dependencies = { "nvim-lua/plenary.nvim" } },
  { "christoomey/vim-tmux-navigator", lazy = false },
  { "lambdalisue/vim-suda", cmd = { "SudaRead", "SudaWrite" } },

  {
    "nvim-lualine/lualine.nvim",
    config = function()
      local ok, lualine_theme = pcall(require, "lualine.themes.base16")
      if not ok then
        lualine_theme = "auto"
      else
        for _, mode in pairs({ "normal", "insert", "visual", "command", "replace", "inactive" }) do
          if lualine_theme[mode] then
            lualine_theme[mode].c = lualine_theme[mode].c or {}
            lualine_theme[mode].c.bg = "NONE"
          end
        end
      end

      require("lualine").setup({
        options = {
          component_separators = "",
          section_separators = "",
          icons_enabled = false,
          theme = lualine_theme,
        },
        sections = {
          lualine_a = { "mode" },
          lualine_b = { "branch" },
          lualine_c = { "filename" },
          lualine_x = {
            function()
              local enc = vim.o.fileencoding
              if enc == "" then
                return vim.bo.fileformat .. " :: " .. vim.bo.filetype
              else
                return enc .. " :: " .. vim.bo.fileformat .. " :: " .. vim.bo.filetype
              end
            end,
          },
          lualine_y = { "progress" },
          lualine_z = { "location" },
        },
        inactive_sections = {
          lualine_a = {},
          lualine_b = {},
          lualine_c = { "filename" },
          lualine_x = { "location" },
          lualine_y = {},
          lualine_z = {},
        },
      })
    end,
  },

  {
    "nvim-treesitter/nvim-treesitter",
    branch = "master",
    build = ":TSUpdate",
    config = function()
      local ok, configs = pcall(require, "nvim-treesitter.configs")
      if ok then
        configs.setup({
          auto_install = true,
          highlight = { enable = true },
        })
      end
    end,
  },

  {
    "nvim-telescope/telescope.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    keys = {
      { "<leader>ff", "<cmd>Telescope find_files<cr>", desc = "find files" },
      { "<leader>fg", "<cmd>Telescope git_files<cr>", desc = "git files" },
      { "<leader>fw", "<cmd>Telescope live_grep<cr>", desc = "live grep" },
    },
  },

  {
    "hrsh7th/nvim-cmp",
    event = "InsertEnter",
    dependencies = {
      "hrsh7th/cmp-nvim-lsp",
      "hrsh7th/cmp-buffer",
      "hrsh7th/cmp-path",
      "L3MON4D3/LuaSnip",
      "saadparwaiz1/cmp_luasnip",
      "rafamadriz/friendly-snippets",
    },
    config = function()
      local cmp = require("cmp")
      require("luasnip.loaders.from_vscode").lazy_load()

      cmp.setup({
        snippet = {
          expand = function(args)
            require("luasnip").lsp_expand(args.body)
          end,
        },
        mapping = {
          ["<Tab>"] = cmp.mapping.confirm({ select = true }),
          ["<S-Tab>"] = cmp.mapping(cmp.mapping.select_next_item(), { "i", "s" }),
          ["<Esc>"] = cmp.mapping(function(fallback)
            cmp.close()
            fallback()
          end, { "i", "s" }),
        },
        sources = {
          { name = "nvim_lsp" },
          { name = "luasnip" },
          { name = "buffer" },
          { name = "path" },
        },
      })
    end,
  },

  {
    "neovim/nvim-lspconfig",
    dependencies = { "hrsh7th/cmp-nvim-lsp" },
    config = function()
      local capabilities = vim.lsp.protocol.make_client_capabilities()
      local ok_cmp, cmp_lsp = pcall(require, "cmp_nvim_lsp")
      if ok_cmp then
        capabilities = cmp_lsp.default_capabilities(capabilities)
      end

      local servers = {
        bashls = "bash-language-server",
        pyright = "pyright-langserver",
        ts_ls = "typescript-language-server",
        clangd = "clangd",
        marksman = "marksman",
        lua_ls = "lua-language-server",
      }

      for server, bin in pairs(servers) do
        if vim.fn.executable(bin) == 1 then
          if vim.lsp.config and vim.lsp.enable then
            vim.lsp.config(server, { capabilities = capabilities })
            vim.lsp.enable(server)
          else
            require("lspconfig")[server].setup({ capabilities = capabilities })
          end
        end
      end

      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(ev)
          local map = function(lhs, rhs, desc)
            vim.keymap.set("n", lhs, rhs, { buffer = ev.buf, desc = desc })
          end
          map("K", vim.lsp.buf.hover, "LSP hover")
          map("gD", vim.lsp.buf.references, "LSP references")
          map("gd", vim.lsp.buf.definition, "LSP definition")
          map("gi", vim.lsp.buf.implementation, "LSP implementation")
          map("gt", vim.lsp.buf.type_definition, "LSP type definition")
          map("<leader>rn", vim.lsp.buf.rename, "LSP rename")
          map("<leader>ca", vim.lsp.buf.code_action, "LSP code action")
        end,
      })
    end,
  },
}, {
  checker = { enabled = false },
  change_detection = { notify = false },
})

-- ── Keymaps ─────────────────────────────────────────────────────────────────
local map = vim.keymap.set

map("n", "<Esc>", "<cmd>noh<CR>")
map("n", "<leader>ex", "<cmd>Ex<CR>", { desc = "netrw" })
map("n", "<leader>sr", "<cmd>SudaRead<CR>", { desc = "read as root" })
map("n", "<leader>sw", "<cmd>SudaWrite<CR>", { desc = "write as root" })
map("n", "<leader>ev", ":ex ")
map("n", "<leader>nn", "<cmd>Ex ~/Notes<CR>", { desc = "open Notes" })

map("v", "J", ":m '>+1<CR>gv=gv")
map("v", "K", ":m '<-2<CR>gv=gv")

map("n", "n", "nzzzv")
map("n", "N", "Nzzzv")
map("n", "<C-u>", "<C-u>zz")
map("n", "<C-n>", "<C-d>zz")
map("n", "J", "mzJ`z")

map("x", "<leader>p", '"_dP')
map({ "n", "v" }, "<leader>y", '"+y')
map("n", "<leader>Y", '"+Y')
map({ "n", "v" }, "<leader>d", '"_d')

map("n", "Q", "<nop>")
map("n", "<C-k>", "<cmd>cnext<CR>")
map("n", "<C-j>", "<cmd>cprev<CR>")
map("n", "<leader>j", vim.diagnostic.goto_next, { desc = "next diagnostic" })
map("n", "<leader>k", vim.diagnostic.goto_prev, { desc = "prev diagnostic" })

map("n", "<leader>fr", ":%s/\\<<C-r><C-w>\\>/<C-r><C-w>/g<Left><Left>", { desc = "find and replace" })
map("v", "<leader>fr", '"hy:%s/<C-r>=escape(@h, "/\\.*^$[]")<CR>/<C-r>=escape(@h, "/\\.*^$[]")<CR>/g<Left><Left>', { desc = "find and replace" })
map("n", "<leader>x", "<cmd>!chmod +x %<CR>", { silent = true })
map("n", "<leader>gs", "<cmd>LazyGit<CR>", { desc = "lazygit" })
