# nix-fish-plugins

A Nix flake deriving some plugins for the Fish shell.

I wasn't happy with the plugins available in the official repositories. I've also written a lot of [Fish plugins](https://github.com/givensuman?tab=repositories&q=fish-&type&language&sort)
and didn't want to import a flake for each one in my NixOS configuration.

## Usage

```nix
{
  inputs.fish-plugins.url = "github:givensuman/nix-fish-plugins";

  outputs = { self, nixpkgs, fish-plugins }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      modules = [
        fish-plugins.nixosModules.default
        {
          programs.fish-plugins = {
            enable = true;
            plugins = with pkgs.fish-plugins; [ fzf-fish done ];
          };
        }
      ];
    };
  };
}
```

## License

[MIT](./LICENSE)
