# nix-fish-plugins

Fish shell plugins packaged as a Nix flake with automatic version pinning via [nvfetcher](https://github.com/berberman/nvfetcher).

## Quick Start

Add this flake as an input to your Nix configuration:

```nix
{
  inputs.fish-plugins.url = "github:youruser/nix-fish-plugins";

  outputs = { self, nixpkgs, fish-plugins }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      modules = [{
        nixpkgs.overlays = [ fish-plugins.overlays.default ];
        programs.fish.plugins = [
          pkgs.myFishPlugins.fzf-fish
          pkgs.myFishPlugins.done
        ];
      }];
    };
  };
}
```

## Available Plugins

| Attribute | Source | Description |
|-----------|--------|-------------|
| `fzf-fish` | [PatrickF1/fzf.fish](https://github.com/PatrickF1/fzf.fish) | fzf integration for fish |
| `done` | [franciscolourenco/done](https://github.com/franciscolourenco/done) | Notification for long-running commands |

## Adding a Plugin

Edit `nvfetcher.toml` and add a new entry:

```toml
["my.plugin"]
src.github = "owner/repo"
fetch.github = "owner/repo"
# Optional: branch = "main"
```

Then run:

```bash
nix develop
nvfetcher
```

This updates `nvfetcher.toml` and regenerates `_sources/generated.nix`.

## Updating Plugins

```bash
nix develop
nvfetcher          # Update all plugins
nvfetcher done     # Update a single plugin
nvfetcher fetch    # Download sources for offline builds
```

## Using the Overlay

The flake exposes `overlays.default` which provides `myFishPlugins.<name>` for each plugin. Dots in TOML keys become dashes in attribute names (e.g., `my.plugin` → `myFishPlugins.my-plugin`).

## Building Plugins Directly

You can also build plugins directly without the overlay:

```bash
nix build .#fzf-fish
nix build .#done
```
