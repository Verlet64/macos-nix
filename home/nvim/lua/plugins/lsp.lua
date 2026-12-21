-- Plain setup calls, not a lazy.nvim plugin spec — the plugins themselves
-- are installed by Nix (see flake.nix), so there's nothing left for a
-- plugin manager to fetch or version here.

require("mason").setup()

require("mason-lspconfig").setup({
  -- rust_analyzer deliberately isn't listed here: it comes from rustup
  -- instead (see flake.nix), so it always matches whatever toolchain
  -- rustup has active, rather than a second copy Mason would manage.
  ensure_installed = {},
})

vim.lsp.config("rust_analyzer", {
  cmd = { vim.fn.expand("~/.cargo/bin/rust-analyzer") },
})
vim.lsp.enable("rust_analyzer")

-- gopls comes from Nix (see flake.nix) and is on PATH already, so the
-- default lspconfig command (just "gopls") is all this needs.
vim.lsp.enable("gopls")

-- golangci-lint-langserver likewise comes from Nix and is on PATH -
-- surfaces golangci-lint's findings as ordinary LSP diagnostics.
vim.lsp.enable("golangci_lint_ls")

-- opentofu-ls (OpenTofu's own language server) comes from Nix too.
vim.lsp.enable("tofu_ls")
