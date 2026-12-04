{
  description = "A Nix flake that packages some plugins for the Fish shell";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;

      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      forAllSystems = lib.genAttrs systems;

      pkgsFor =
        system:
        import nixpkgs {
          inherit system;
          overlays = [ self.overlays.default ];
        };

      # Options shared by the NixOS and Home Manager modules.
      pluginOptions = {
        enable = lib.mkEnableOption "fish plugins from nix-fish-plugins";
        plugins = lib.mkOption {
          type = lib.types.listOf lib.types.package;
          default = [ ];
          description = "List of fish plugin packages to install.";
        };
      };
    in
    {
      overlays.default = final: _prev: {
        fish-plugins =
          let
            # Not callPackage: it would add override and overrideDerivation
            # to the set, and those are not plugins.
            sources = import ./_sources/generated.nix {
              inherit (final)
                fetchgit
                fetchurl
                fetchFromGitHub
                dockerTools
                ;
            };
          in
          lib.mapAttrs' (
            name: source:
            lib.nameValuePair (lib.replaceStrings [ "." ] [ "-" ] name) (
              final.fishPlugins.buildFishPlugin {
                inherit (source) pname src;
                # Sources that track commits have a date, which reads better than a hash.
                version = if source ? date then "unstable-${source.date}" else source.version;
              }
            )
          ) sources;
      };

      packages = forAllSystems (system: (pkgsFor system).fish-plugins);

      nixosModules.default =
        { config, ... }:
        let
          cfg = config.programs.fish-plugins;
        in
        {
          options.programs.fish-plugins = pluginOptions;

          config = lib.mkIf cfg.enable {
            nixpkgs.overlays = [ self.overlays.default ];
            # NixOS fish picks up the vendor directories of system packages.
            environment.systemPackages = cfg.plugins;
          };
        };

      # This module does not add the overlay, because Home Manager cannot set
      # nixpkgs.overlays when it uses the system's packages (useGlobalPkgs).
      homeModules.default =
        { config, ... }:
        let
          cfg = config.programs.fish-plugins;
        in
        {
          options.programs.fish-plugins = pluginOptions;

          config = lib.mkIf cfg.enable {
            # Home Manager expects the unbuilt plugin source, not the package.
            programs.fish.plugins = map (plugin: {
              name = plugin.pname;
              inherit (plugin) src;
            }) cfg.plugins;
          };
        };

      checks = forAllSystems (
        system:
        import ./checks.nix {
          inherit self nixpkgs;
          pkgs = pkgsFor system;
        }
      );

      devShells = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShell {
            packages = with pkgs; [
              just
              nvfetcher
            ];
          };
        }
      );
    };
}
