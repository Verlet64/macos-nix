-- Grammars are compiled in at build time via nixpkgs' withPlugins (see
-- flake.nix), so there's nothing to install here - just turn highlighting
-- on for the languages this config actually has grammars for.
--
-- .tf files get filetype "terraform", but the grammar itself is called
-- "hcl" - there's no separate "terraform" parser to register.
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "lua", "rust", "go", "hcl" },
  callback = function()
    vim.treesitter.start()
  end,
})
vim.api.nvim_create_autocmd("FileType", {
  pattern = "terraform",
  callback = function()
    vim.treesitter.start(0, "hcl")
  end,
})
