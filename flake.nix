{
  description = "Try Minnows";

  inputs = {
    minnows.url = "https://flakehub.com/f/DeterminateSystems/minnows/0.1";

    nixpkgs.follows = "minnows/nixpkgs";
    flake-schemas.follows = "minnows/flake-schemas";

    crane.url = "https://flakehub.com/f/ipetkov/crane/0";

    advisory-db = {
      url = "github:rustsec/advisory-db";
      flake = false;
    };

    minnows-platform-qemu = {
      url = "https://flakehub.com/f/DeterminateSystems/minnows-platform-qemu/0.1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    minnows-flow-debug-shell.url = "https://flakehub.com/f/DeterminateSystems/minnows-flow-debug-shell/0.1";
  };

  outputs =
    { self, ... }@inputs:

    let
      inherit (inputs.nixpkgs) lib;

      rustPkgMeta = (builtins.fromTOML (builtins.readFile ./Cargo.toml)).package;

      pkgsFor = system: {
        inherit system;
        pkgs = import inputs.nixpkgs {
          inherit system;
          overlays = [ self.overlays.default ];
        };
      };

      forEachLinuxSystem =
        f: lib.genAttrs [ "aarch64-linux" "x86_64-linux" ] (system: f (pkgsFor system));

      forEachSupportedSystem =
        f:
        lib.genAttrs [
          "aarch64-linux"
          "x86_64-linux"
          "aarch64-darwin"
        ] (system: f (pkgsFor system));
    in
    {
      minnowsSystems = forEachLinuxSystem (
        { system, ... }:
        {
          demo-hello-minnows = import ./system.nix {
            inherit inputs system;
          };
        }
      );

      devShells = forEachSupportedSystem (
        { pkgs, system }:
        {
          default = pkgs.craneLib.devShell {
            checks = self.checks.${system};

            packages = [ ];
          };
        }
      );

      apps = forEachSupportedSystem (
        { pkgs, system }:
        {
          default = self.apps.${system}.hello-minnows;

          hello-minnows = {
            type = "app";
            program = lib.getExe pkgs.hello-minnows;
          };
        }
      );

      checks = forEachSupportedSystem (
        { pkgs, ... }:
        {
          inherit (pkgs) hello-minnows;

          hello-crate-clippy = pkgs.craneLib.cargoClippy (
            pkgs.commonArgs
            // {
              inherit (pkgs) cargoArtifacts;
              cargoClippyExtraArgs = "--all-targets -- --deny warnings";
            }
          );

          hello-crate-fmt = pkgs.craneLib.cargoFmt {
            inherit (pkgs) src;
          };
        }
      );

      packages = forEachSupportedSystem (
        { pkgs, system }:
        {
          default = self.packages.${system}.hello-minnows;

          inherit (pkgs) hello-minnows;
        }
      );

      overlays.default =
        final: prev:
        let
          craneLib = inputs.crane.mkLib final;

          src = craneLib.cleanCargoSource ./.;

          commonArgs = {
            pname = rustPkgMeta.name;
            inherit (rustPkgMeta) version;
            inherit src;
            strictDeps = true;

            buildInputs = lib.optionals final.stdenv.isDarwin [
              final.libiconv
            ];

            meta.mainProgram = rustPkgMeta.name;
          };

          cargoArtifacts = craneLib.buildDepsOnly commonArgs;
        in
        {
          inherit
            cargoArtifacts
            commonArgs
            craneLib
            src
            ;

          hello-minnows = craneLib.buildPackage (
            commonArgs
            // {
              inherit cargoArtifacts;
            }
          );
        };

      formatter = forEachSupportedSystem ({ pkgs, ... }: pkgs.nixfmt);

      schemas = {
        inherit (inputs.minnows.exportedSchemas) minnowsSystems;
      }
      // {
        inherit (inputs.flake-schemas.exportedSchemas)
          apps
          checks
          devShells
          formatter
          overlays
          packages
          schemas
          ;
      };
    };
}
