return {
  {
    "williamboman/mason.nvim",
    config = true,
  },
  {
    "williamboman/mason-lspconfig.nvim",
    dependencies = {
      "williamboman/mason.nvim",
      "neovim/nvim-lspconfig",
    },
    opts = {
      -- rust_analyzer deliberately isn't listed here: it comes from
      -- rustup instead (see flake.nix), so it always matches whatever
      -- toolchain `rustup` has active, rather than a second copy Mason
      -- would download and manage on its own.
      ensure_installed = {},
    },
    config = function(_, opts)
      require("mason-lspconfig").setup(opts)

      vim.lsp.config("rust_analyzer", {
        cmd = { vim.fn.expand("~/.cargo/bin/rust-analyzer") },
      })
      vim.lsp.enable("rust_analyzer")
    end,
  },
}
