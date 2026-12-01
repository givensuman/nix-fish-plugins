![nix-fish-plugins logo](./assets/logo.png)

# nix-fish-plugins

A Nix flake deriving some plugins for the Fish shell.

I wasn't happy with the plugins available in the official repositories. I've also written a lot of [Fish plugins](https://github.com/givensuman?tab=repositories&q=fish-&type&language&sort)
and didn't want to import a flake for each one in my NixOS configuration.

## Usage

Add the flake as an input:

```nix
inputs.fish-plugins.url = "github:givensuman/nix-fish-plugins";
```

### NixOS

The module adds the overlay and installs the plugins system-wide.

```nix
{
  outputs = { nixpkgs, fish-plugins, ... }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      modules = [
        fish-plugins.nixosModules.default
        ({ pkgs, ... }: {
          programs.fish.enable = true;
          programs.fish-plugins = {
            enable = true;
            plugins = with pkgs.fish-plugins; [ fish-cdutils fish-peek ];
          };
        })
      ];
    };
  };
}
```

### Home Manager

The module passes the plugins to `programs.fish.plugins`. It does not add the overlay, so take the packages from this flake's `packages` output. Here `fish-plugins` is the flake input, passed to your module through `extraSpecialArgs`.

```nix
{ pkgs, fish-plugins, ... }:
{
  imports = [ fish-plugins.homeModules.default ];

  programs.fish.enable = true;
  programs.fish-plugins = {
    enable = true;
    plugins = with fish-plugins.packages.${pkgs.stdenv.hostPlatform.system}; [
      fish-cdutils
      fish-peek
    ];
  };
}
```

### Overlay

`overlays.default` provides every plugin as `pkgs.fish-plugins.<name>`.

## License

[MIT](./LICENSE)
