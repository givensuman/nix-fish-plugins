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

  # One command to run after loading each plugin. A new plugin needs an entry.
  probes = {
    fish-archive = "touch file; and compress file; and test -f file.tar.gz";
    fish-autovenv = "_fish_autovenv_auto";
    fish-bat = "cat /dev/null";
    fish-brew = "bl";
    fish-cdutils = "mkcd sub; and recd; and cdup";
    fish-copyutils = "function fish_clipboard_paste; echo text; end; pastefile pasted; and test -f pasted";
    fish-eza = "ll";
    fish-fd = "fdf";
    fish-flake = "flake no-such-command; test $status -eq 1";
    fish-peek = "peek .";
    fish-ripgrep = "echo text | grep text";
    fish-zoxide = "mkdir -p dest; and cd dest; and rcd ..";
  };

  # brew is not packaged for Nix, so this stands in for it.
  brew = pkgs.writeShellScriptBin "brew" ''
    [ "$1" = shellenv ] || echo "brew $*"
  '';

  # Nix itself is not available inside a build.
  nix = pkgs.writeShellScriptBin "nix" ''
    echo "nix $*"
  '';

  # Load every plugin the way an installed system would: from the vendor
  # directories of one merged profile. Each must load in an interactive shell
  # with a zero exit status and no error output, and its command must work.
  load =
    pkgs.runCommand "fish-plugins-load"
      {
        nativeBuildInputs = with pkgs; [
          bat
          brew
          eza
          fd
          fish
          nix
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

        run() {
          echo "loading $1"
          mkdir "work-$1"
          if ! (cd "work-$1" && fish --no-config --interactive -c '
              set -p fish_function_path $argv[1]
              source $argv[2]; or exit
              eval $argv[3] >/dev/null' \
              $profile/share/fish/vendor_functions.d \
              "$profile/share/fish/vendor_conf.d/$1.fish" "$2" 2>stderr) ||
              test -s "work-$1/stderr"; then
            cat "work-$1/stderr"
            exit 1
          fi
        }

        ${lib.concatMapStringsSep "\n" (
          plugin:
          let
            name = lib.getName plugin;
            # buildFishPlugin may prefix the package name
            key = lib.removePrefix "fishplugin-" name;
          in
          "run ${key} ${lib.escapeShellArg probes.${key}}"
        ) plugins}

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
