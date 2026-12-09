{
  description = "Project Description";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-26.11/nixexprs.tar.zst";
    # issues with 26.05+ for micromamba
    # https://discourse.nixos.org/t/how-to-properly-use-micromamba-mamba-cpp-in-nix-develop-shell/78127
    micromamba-nixpkgs.url = "github:nixos/nixpkgs/nixos-25.11";

    flake-utils = {
      url = "github:numtide/flake-utils";
      inputs.systems.follows = "nix-systems";
    };
    nix-systems.url = "github:nix-systems/default";
  };

  outputs =
    { nixpkgs, micromamba-nixpkgs, ... }@flake-inputs:
    let
      nixpkgs-for-system = sys: nixpkgs.legacyPackages.${sys};

      # system-specific items
      system = flake-inputs.flake-utils.lib.system.x86_64-linux;
      pkgs = nixpkgs-for-system system;

      libraries = pkgs.lib.makeLibraryPath [
        pkgs.stdenv.cc.cc.lib
        pkgs.zlib
      ];

      micromamba-wrapped =
        let
          micromamba-package = micromamba-nixpkgs.legacyPackages.${system}.micromamba;
        in
        pkgs.buildFHSEnv {
          name = "micromamba"; # executable inside env
          LD_LIBRARY_PATH = "${libraries}";
          runScript = "${micromamba-package}/bin/micromamba";
        };
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        name = "devshell";
        LD_LIBRARY_PATH = "${libraries}";
        packages = [
          pkgs.just
          # pkgs.nodejs_latest

          # micromamba-wrapped

          # (pkgs.poetry.withPlugins (ps: [ pkgs.python313Packages.poetry-dynamic-versioning ]))
          # OR
          # pkgs.poetry

          # (pkgs.python313.withPackages (pypkgs: [
          #   pypkgs.ipython
          # ]))
        ];
      };
    };
}
