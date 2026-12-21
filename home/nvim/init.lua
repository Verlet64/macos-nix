-- Plugins (mason.nvim, mason-lspconfig.nvim, nvim-lspconfig) come from
-- nixpkgs' vimPlugins instead of being fetched at runtime (see flake.nix)
-- — already on the runtimepath by the time this file runs, so there's no
-- plugin manager bootstrap here the way lazy.nvim needed one.

vim.g.mapleader = " "
vim.opt.number = true
vim.opt.expandtab = true
vim.opt.shiftwidth = 2
vim.opt.tabstop = 2

-- lua/plugins/lsp.lua's content is folded in here at build time instead
-- of being `require()`d (see flake.nix) — the wrapped `nvim` this flake
-- produces doesn't add ~/.config/nvim/lua to Neovim's module search path
-- the way a plain install does, so `require("plugins.lsp")` would
-- silently fail to find it.

-- Native LSP autocomplete (no extra plugin needed on Neovim 0.11+)
vim.o.completeopt = "menuone,noselect,popup"

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if client and client:supports_method("textDocument/completion") then
      vim.lsp.completion.enable(true, client.id, args.buf, { autotrigger = true })
    end
  end,
})

vim.keymap.set("i", "<C-Space>", function()
  vim.lsp.completion.get()
end, { desc = "Trigger LSP completion manually" })
