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
  };

  outputs = { self, nixpkgs, nix-darwin }:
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
            environment.systemPackages = with pkgs; [ vim git ];
            environment.variables.EDITOR = "nvim";

            # Nix itself is already installed and managed by the Determinate
            # Systems installer (see ../macos-devel/bootstrap.sh) — this
            # tells nix-darwin not to also try to manage it, which would
            # make the two installers fight over the same files.
            nix.enable = false;

            users.users.${user}.home = /Users/${user};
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
        ];
      };
    };
}
