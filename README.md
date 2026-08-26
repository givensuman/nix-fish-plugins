# nix-fish-plugins

A Nix flake deriving some plugins for the Fish shell.

I wasn't happy with the plugins available in the official repositories. I've also written a lot of [Fish plugins](https://github.com/givensuman?tab=repositories&q=fish-&type&language&sort)
and didn't want to import a flake for each one in my NixOS configuration.

## Installation

Add this flake as an input to your Nix configuration:

```nix
{
  inputs.fish-plugins.url = "github:givensuman/nix-fish-plugins";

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

## Usage

The flake exposes `overlays.default` which provides `myFishPlugins.<name>` for each plugin. Dots in TOML keys become dashes in attribute names (e.g., `my.plugin` → `myFishPlugins.my-plugin`).

## License

[MIT](./LICENSE)
