{
  description = "a Nix flake deriving some plugins for the Fish shell";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
        "x86_64-darwin"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      overlays.default = final: prev: {
        fish-plugins =
          let
            sources = final.callPackage ./_sources/generated.nix { };
            replaceDot = final.lib.replaceStrings [ "." ] [ "-" ];
          in
          final.lib.mapAttrs' (name: source: {
            name = replaceDot name;
            value = final.fishPlugins.buildFishPlugin {
              pname = source.pname or name;
              inherit (source) version;
              inherit (source) src;
            };
          }) sources;
      };

      packages = forAllSystems (
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            overlays = [ self.overlays.default ];
          };
        in
        pkgs.lib.filterAttrs (name: value: builtins.elem name [ "override" "overrideDerivation" "passthru" ] == false && pkgs.lib.isDerivation value) pkgs.fish-plugins
      );

      nixosModules.default =
        { config, pkgs, lib, ... }:
        let
          cfg = config.programs.fish-plugins;
        in
        {
          options.programs.fish-plugins = {
            enable = lib.mkEnableOption "Enable fish plugins from nix-fish-plugins";
            plugins = lib.mkOption {
              type = lib.types.listOf lib.types.package;
              default = [ ];
              description = "List of fish plugins to enable from nix-fish-plugins";
            };
          };

          config = lib.mkIf cfg.enable {
            nixpkgs.overlays = [ self.overlays.default ];
            programs.fish.plugins = cfg.plugins;
          };
        };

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
