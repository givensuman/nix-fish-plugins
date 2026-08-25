{
  description = "Fish shell plugins packaged with nvfetcher";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }: let
    systems = [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" "x86_64-darwin" ];
    forAllSystems = nixpkgs.lib.genAttrs systems;
  in {
    overlays.default = final: prev: {
      myFishPlugins = let
        sources = final.callPackage ./_sources/generated.nix {};
        replaceDot = final.lib.replaceStrings ["."] ["-"];
      in final.lib.mapAttrs' (name: source: {
        name = replaceDot name;
        value = final.fishPlugins.buildFishPlugin {
          pname = source.pname or name;
          inherit (source) version;
          src = source.src;
        };
      }) sources;
    };

    packages = forAllSystems (system:
      let
        pkgs = import nixpkgs {
          inherit system;
          overlays = [ self.overlays.default ];
        };
      in pkgs.myFishPlugins
    );

    devShells = forAllSystems (system:
      let pkgs = nixpkgs.legacyPackages.${system};
      in pkgs.mkShell { packages = [ pkgs.nvfetcher ]; }
    );
  };
}
