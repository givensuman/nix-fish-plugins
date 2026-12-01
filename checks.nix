# Checks run by `nix flake check`: every plugin builds, and both modules work.
{
  self,
  nixpkgs,
  pkgs,
}:
let
  inherit (pkgs) lib;

  plugins = lib.attrValues pkgs.fish-plugins;

  settings.programs.fish-plugins = {
    enable = true;
    inherit plugins;
  };

  # Load every plugin the way an installed system would: from the vendor
  # directories of one merged profile. Any error output fails the check.
  load =
    pkgs.runCommand "fish-plugins-load"
      {
        nativeBuildInputs = with pkgs; [
          bat
          eza
          fd
          fish
          ripgrep
          zoxide
        ];
        profile = pkgs.buildEnv {
          name = "fish-plugins-profile";
          paths = plugins;
        };
      }
      ''
        export HOME=$TMPDIR TERM=xterm-256color
        for file in $profile/share/fish/vendor_*.d/*.fish; do
          fish --no-execute "$file"
        done
        for file in $profile/share/fish/vendor_conf.d/*.fish; do
          echo "loading $file"
          # The exit status is ignored: plugins return 1 when a tool such as
          # brew is unavailable.
          fish --no-config -c 'set -p fish_function_path $argv[1]; source $argv[2]' \
            $profile/share/fish/vendor_functions.d "$file" 2>stderr || true
          if test -s stderr; then
            cat stderr
            exit 1
          fi
        done
        touch $out
      '';

  nixosModule =
    let
      system = nixpkgs.lib.nixosSystem {
        modules = [
          self.nixosModules.default
          settings
          {
            nixpkgs.hostPlatform = pkgs.stdenv.hostPlatform.system;
            programs.fish.enable = true;
            system.stateVersion = "26.05";
          }
        ];
      };
      installed = system.config.environment.systemPackages;
      names = map lib.getName installed;
    in
    assert lib.all (plugin: lib.elem (lib.getName plugin) names) plugins;
    pkgs.emptyFile;

  # Home Manager is not a flake input, so this stands in for its
  # programs.fish.plugins option, which takes a list of { name, src }.
  homeModule =
    let
      evaluated = lib.evalModules {
        modules = [
          self.homeModules.default
          settings
          {
            options.programs.fish.plugins = lib.mkOption {
              type = lib.types.listOf (
                lib.types.submodule {
                  options = {
                    name = lib.mkOption { type = lib.types.str; };
                    src = lib.mkOption { type = lib.types.path; };
                  };
                }
              );
            };
          }
        ];
      };
      result = evaluated.config.programs.fish.plugins;
    in
    assert map (p: p.name) result == map (p: p.pname) plugins;
    pkgs.emptyFile;
in
pkgs.fish-plugins
// {
  inherit load;
  home-module = homeModule;
}
// lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
  nixos-module = nixosModule;
}
