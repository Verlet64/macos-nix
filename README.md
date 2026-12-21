# macos-nix

A nix-darwin + home-manager configuration for this Mac, replacing most of
what [`macos-devel`](https://github.com/Verlet64/macos-devel) used to do by
hand with Ansible.

Built and reviewed as a stack of small, individually-verified layers rather
than one big change - see open pull requests for the current stack. Each
layer builds on the one below it and is checked (`nix build`, then
`darwin-rebuild switch` on the real machine) before the next one is added.

## Usage

```sh
# first time only, before Nix itself is installed - see ../macos-devel/bootstrap.sh

sh switch.sh   # build + activate the current configuration
```
