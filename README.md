![nix-fish-plugins logo](./assets/logo.png)

# nix-fish-plugins

## Installation

Add the flake as an input:

```nix
inputs.fish-plugins.url = "github:givensuman/nix-fish-plugins";
```

## Usage

I wasn't happy with the plugins available in the official repositories. I've also written a lot of [Fish plugins](https://github.com/givensuman?tab=repositories&q=fish-&type&language&sort)
and didn't want to import a flake for each one in my NixOS configuration.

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

### Plugins

| Package | Source |
| --- | --- |
| `fish-archive` | [givensuman/fish-archive](https://github.com/givensuman/fish-archive) |
| `fish-autovenv` | [givensuman/fish-autovenv](https://github.com/givensuman/fish-autovenv) |
| `fish-bat` | [givensuman/fish-bat](https://github.com/givensuman/fish-bat) |
| `fish-brew` | [givensuman/fish-brew](https://github.com/givensuman/fish-brew) |
| `fish-cdutils` | [givensuman/fish-cdutils](https://github.com/givensuman/fish-cdutils) |
| `fish-copyutils` | [givensuman/fish-copyutils](https://github.com/givensuman/fish-copyutils) |
| `fish-eza` | [givensuman/fish-eza](https://github.com/givensuman/fish-eza) |
| `fish-fd` | [givensuman/fish-fd](https://github.com/givensuman/fish-fd) |
| `fish-flake` | [givensuman/fish-flake](https://github.com/givensuman/fish-flake) |
| `fish-peek` | [givensuman/fish-peek](https://github.com/givensuman/fish-peek) |
| `fish-ripgrep` | [givensuman/fish-ripgrep](https://github.com/givensuman/fish-ripgrep) |
| `fish-zoxide` | [givensuman/fish-zoxide](https://github.com/givensuman/fish-zoxide) |


## License

[MIT](./LICENSE)
