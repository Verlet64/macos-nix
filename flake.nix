# A "flake" is Nix's name for a self-contained project: it pins exactly which
# versions of its dependencies ("inputs") it uses, so running it produces the
# same result on any machine, any time.
#
# This flake describes a macOS system configuration (via nix-darwin) for this
# Mac. Each layer added on top of this file gets its own commit, builds on
# the layer before it, and is checked before moving on to the next.
{
  description = "macOS developer environment (nix-darwin)";

  inputs = {
    # The massive catalog of software Nix can install (the "nixpkgs" repo).
    # "nixpkgs-unstable" tracks the latest packages rather than a slower,
    # more conservative release branch.
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    # nix-darwin applies a Nix configuration to macOS itself (apps, shell
    # defaults, system settings) the same way NixOS does for Linux.
    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Homebrew itself still does the actual installing for casks (macOS .app
    # bundles) and Mac App Store apps — Nix doesn't package those. nix-homebrew
    # just lets this flake *declare* which casks/taps/apps should be there,
    # the same way it declares everything else.
    nix-homebrew.url = "github:zhaofengli-wip/nix-homebrew";

    # Pinned copies of Homebrew's own "tap" repositories, so installing them
    # is reproducible too rather than always pulling whatever's newest.
    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };
    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };
    homebrew-bundle = {
      url = "github:homebrew/homebrew-bundle";
      flake = false;
    };

    # home-manager manages things *inside* a user's home directory
    # (dotfiles, app configs) the way nix-darwin manages the system as a
    # whole. Needed from here on for anything that ships its own config
    # files (like Neovim's) rather than just installing a binary.
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, nix-darwin, nix-homebrew, homebrew-core, homebrew-cask, homebrew-bundle, home-manager }:
    let
      user = "tawhidhannan";
    in
    {
      darwinConfigurations."Tawhids-MacBook-Pro" = nix-darwin.lib.darwinSystem {
        system = "aarch64-darwin";
        modules = [
          ({ pkgs, ... }: {
            # The bare minimum every other layer in this flake assumes is
            # already there.
            environment.systemPackages = with pkgs; [ vim git gh ];
            environment.variables.EDITOR = "nvim";

            # Nix itself is already installed and managed by the Determinate
            # Systems installer (see ../macos-devel/bootstrap.sh) — this
            # tells nix-darwin not to also try to manage it, which would
            # make the two installers fight over the same files.
            nix.enable = false;

            users.users.${user}.home = /Users/${user};
            # The one human account this machine is configured for — some
            # options (like Homebrew's) need to know which user that is.
            system.primaryUser = user;
            programs.zsh.enable = true; # the default shell on macOS

            # Lets `darwin-version` report which commit built the running
            # system — handy when checking what's actually live.
            system.configurationRevision = self.rev or self.dirtyRev or null;

            # A nix-darwin compatibility marker, bumped only when a new
            # nix-darwin release says to (see `darwin-rebuild changelog`).
            # Not a version number for anything in this file.
            system.stateVersion = 4;

            # A plain string, not a Nix path: a path literal here gets
            # checked for existence at eval time, which fails on a brand
            # new machine where nothing has activated this config yet.
            environment.systemPath = [ "/run/current-system/sw/bin" ];
          })
          nix-homebrew.darwinModules.nix-homebrew
          {
            nix-homebrew = {
              inherit user;
              enable = true;
              taps = {
                "homebrew/homebrew-core" = homebrew-core;
                "homebrew/homebrew-cask" = homebrew-cask;
                "homebrew/homebrew-bundle" = homebrew-bundle;
              };
              # Don't let Homebrew auto-update/retap on its own — only change
              # when this flake says to.
              mutableTaps = false;
              # This Mac already has Homebrew (and some casks) installed by
              # hand, from before this flake existed. This adopts that
              # existing install instead of fighting with it.
              autoMigrate = true;
            };
          }
          {
            homebrew = {
              enable = true;
              # Nothing to install yet (that's the next layer) — leaving
              # casks/masApps empty here just brings Homebrew itself under
              # management. Pinned explicitly so that an empty list here
              # doesn't get read as "uninstall everything not listed" once
              # the next layer *does* list things.
              onActivation.cleanup = "none";

              # `mas` is the CLI that actually drives Mac App Store installs
              # (used below the next couple of layers). Declaring it here
              # rather than relying on `brew bundle` to auto-install it keeps
              # the version pinned and known-good: an old `mas` silently
              # fails to install free apps on current macOS (it's missing a
              # command newer Homebrew expects it to have).
              brews = [ "mas" ];

              casks = [ "podman-desktop" ];

              masApps = {
                "1Password for Safari" = 1569813296;
                "Pages" = 361309726;
              };
            };
          }
          home-manager.darwinModules.home-manager
          {
            # `useGlobalPkgs`/`useUserPackages` keep home-manager sharing
            # nix-darwin's own package set and generations, instead of
            # keeping a separate copy of everything it installs.
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            # Files like ~/.config/nvim/init.lua already existed on this
            # Mac before home-manager ever managed them. Rather than
            # refusing to switch (the default) or silently overwriting
            # them, move any such pre-existing, non-symlink file aside
            # with this suffix the first time home-manager takes it over.
            home-manager.backupFileExtension = "backup";
            home-manager.users.${user} = {
              # Required by home-manager itself, same idea as nix-darwin's
              # own stateVersion above — a compatibility marker, not a
              # version number to bump casually.
              home.stateVersion = "24.05";
            };
          }
          {
            # Nix packages `rustup` itself (reproducibly), but deliberately
            # leaves it in charge of the actual Rust toolchain: `rustup`
            # can switch toolchains/targets on demand, which a toolchain
            # pinned directly by this flake couldn't do without an edit
            # and a rebuild each time.
            home-manager.users.${user} = { pkgs, lib, config, ... }: {
              home.packages = [ pkgs.rustup ];

              # rustup installs toolchain binaries (rustc, cargo, and the
              # components below, including rust-analyzer) under here —
              # not on PATH by default, so the shell and Neovim's LSP
              # config (home/nvim/lua/plugins/lsp.lua) both need it added
              # explicitly.
              home.sessionPath = [ "${config.home.homeDirectory}/.cargo/bin" ];

              # `rustup toolchain install`/`component add` are themselves
              # idempotent (a no-op if already done), so this is safe to
              # run on every activation rather than needing its own
              # existence check first.
              #
              # rust-analyzer is a component here rather than Mason's or
              # nixpkgs' own copy, so it always matches whatever toolchain
              # rustup has active — the same reasoning as leaving the
              # toolchain itself up to rustup instead of pinning it here.
              home.activation.rustupStable = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
                run $DRY_RUN_CMD ${pkgs.rustup}/bin/rustup toolchain install stable --no-self-update
                run $DRY_RUN_CMD ${pkgs.rustup}/bin/rustup component add rustfmt clippy rust-src rust-analyzer --toolchain stable
              '';
            };
          }
          {
            # Unlike casks/MAS apps, Neovim is a plain nixpkgs package (not
            # a macOS .app bundle), so Nix itself — not Homebrew — installs
            # it here. `home.file` manages the actual config files below,
            # so editing them means editing this flake, not hand-editing
            # ~/.config/nvim on the machine.
            #
            # Plugins come from nixpkgs' `vimPlugins` (via home-manager's
            # `programs.neovim`) rather than lazy.nvim fetching them from
            # GitHub at runtime — that keeps the whole plugin set pinned
            # by flake.lock like everything else here, instead of
            # whatever `:Lazy update` happened to pull last.
            home-manager.users.${user} = { pkgs, ... }: {
              programs.neovim = {
                enable = true;
                defaultEditor = true;
                # Nothing here needs the Ruby or Python3 plugin hosts
                # (mason.nvim/mason-lspconfig.nvim/nvim-lspconfig are all
                # pure Lua) — set explicitly to silence home-manager's
                # "using the legacy default" warning rather than relying
                # on home.stateVersion's implicit, soon-to-change default.
                withRuby = false;
                withPython3 = false;
                plugins = with pkgs.vimPlugins; [
                  mason-nvim
                  mason-lspconfig-nvim
                  nvim-lspconfig
                  # Debug Adapter Protocol client, plus a UI for it and a
                  # Go-specific adapter config (home/nvim/lua/plugins/dap.lua).
                  # nvim-dap-ui needs nvim-nio as a library dependency.
                  nvim-dap
                  nvim-dap-go
                  nvim-dap-ui
                  nvim-dap-virtual-text
                  nvim-nio
                ];
                # home-manager's own `programs.neovim` already manages
                # .config/nvim/init.lua once enabled (that's how the
                # plugins above actually reach Neovim's packpath) — a
                # plain `home.file` entry for the same path conflicts
                # with it, so all Lua files' content is read in here
                # instead, concatenated. (Kept as separate files in this
                # repo for readability; `require()`ing them from init.lua
                # at runtime doesn't work, since the wrapped `nvim` this
                # flake builds doesn't add ~/.config/nvim/lua to Neovim's
                # module search path the way a plain install does.)
                initLua =
                  (builtins.readFile ./home/nvim/lua/plugins/lsp.lua)
                  + "\n"
                  + (builtins.readFile ./home/nvim/lua/plugins/dap.lua)
                  + "\n"
                  + (builtins.readFile ./home/nvim/lua/plugins/treesitter.lua)
                  + "\n"
                  + (builtins.readFile ./home/nvim/init.lua);
              };
            };
          }
          {
            # Herdr (https://herdr.dev) has no Nix package and installs
            # itself via its own curl|sh script. This can be fully
            # automated (unlike the Nix bootstrap in ../macos-devel)
            # because the installer is entirely user-scoped under
            # ~/.local and ~/Applications, needs no sudo, and verifies
            # its own download against a published checksum before
            # running anything.
            home-manager.users.${user} = { pkgs, lib, ... }: {
              home.activation.herdr = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
                if [[ ! -e "$HOME/.local/bin/herdr-app" ]]; then
                  run $DRY_RUN_CMD ${pkgs.bash}/bin/bash -c \
                    'curl -fsSL https://releases.herdr.dev/app/install.sh | sh'
                fi
              '';
            };
          }
          {
            # The Go toolchain itself, reproducibly pinned by this flake
            # (unlike Rust's rustup, Go has no separate toolchain-switcher
            # convention to preserve, so there's no reason not to just pin
            # it directly here).
            home-manager.users.${user} = { pkgs, config, ... }: {
              home.packages = [ pkgs.go ];

              # `go install` puts binaries here by default - not on PATH
              # otherwise.
              home.sessionPath = [ "${config.home.homeDirectory}/go/bin" ];
            };
          }
          {
            # gopls is the official Go language server; Neovim's LSP
            # config (home/nvim/lua/plugins/lsp.lua) enables it directly,
            # the same way as rust_analyzer, rather than through Mason.
            home-manager.users.${user} = { pkgs, ... }: {
              home.packages = [ pkgs.gopls ];
            };
          }
          {
            # golangci-lint is the linter CLI itself; golangci-lint-langserver
            # wraps it so its findings show up as ordinary LSP diagnostics
            # (nvim-lspconfig's "golangci_lint_ls"), the same architecture
            # as every other LSP server here rather than a separate
            # linting plugin.
            home-manager.users.${user} = { pkgs, ... }: {
              home.packages = [ pkgs.golangci-lint pkgs.golangci-lint-langserver ];
            };
          }
          {
            # Delve is Go's debugger; nvim-dap-go (wired in
            # home/nvim/lua/plugins/dap.lua) drives it over the Debug
            # Adapter Protocol via `dlv dap`.
            home-manager.users.${user} = { pkgs, ... }: {
              home.packages = [ pkgs.delve ];
            };
          }
          {
            # OpenTofu itself, plus its language server (tofu-ls, the
            # "tofu_ls" config in nvim-lspconfig) wired the same way as
            # gopls/rust_analyzer.
            home-manager.users.${user} = { pkgs, ... }: {
              home.packages = [ pkgs.opentofu pkgs.tofu-ls ];
            };
          }
          {
            # Hetzner Cloud's CLI - plain tool, no editor integration.
            home-manager.users.${user} = { pkgs, ... }: {
              home.packages = [ pkgs.hcloud ];
            };
          }
          {
            # Treesitter grammars for syntax highlighting - one per
            # language that already has an LSP server configured above,
            # plus Lua for editing this config's own Neovim files.
            home-manager.users.${user} = { pkgs, ... }: {
              programs.neovim.plugins = [
                (pkgs.vimPlugins.nvim-treesitter.withPlugins (p: [
                  p.lua
                  p.rust
                  p.go
                  p.hcl
                ]))
              ];
            };
          }
          {
            # AWS's CLI - plain tool, no editor integration.
            home-manager.users.${user} = { pkgs, ... }: {
              home.packages = [ pkgs.awscli2 ];
            };
          }
        ];
      };
    };
}
