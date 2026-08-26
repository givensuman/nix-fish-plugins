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
        myFishPlugins =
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
        pkgs.lib.filterAttrs (name: value: builtins.elem name [ "override" "overrideDerivation" "passthru" ] == false && pkgs.lib.isDerivation value) pkgs.myFishPlugins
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
