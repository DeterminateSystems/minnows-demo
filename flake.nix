{
  description = "Try Minnows";

  inputs = {
    minnows.url = "https://flakehub.com/f/DeterminateSystems/minnows/0.1";

    nixpkgs.follows = "minnows/nixpkgs";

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
            # Inherit inputs from checks.
            checks = self.checks.${system};

            # Additional dev-shell environment variables can be set directly
            # MY_CUSTOM_DEVELOPMENT_VAR = "something else";

            # Extra inputs can be added here; cargo and rustc are provided by default.
            packages = [
              # pkgs.ripgrep
            ];
          };
        }
      );

      packages = forEachSupportedSystem (
        { pkgs, ... }:
        let
          src = pkgs.craneLib.cleanCargoSource ./.;

          commonArgs = {
            inherit src;
            strictDeps = true;

            buildInputs = [
              # Add additional build inputs here
            ]
            ++ lib.optionals pkgs.stdenv.isDarwin [
              # Additional darwin specific inputs can be set here
              pkgs.libiconv
            ];

            # Additional environment variables can be set directly
            # MY_CUSTOM_VAR = "some value";
          };

          cargoArtifacts = pkgs.craneLib.buildDepsOnly commonArgs;
        in
        {
          default = pkgs.craneLib.buildPackage (
            commonArgs
            // {
              inherit cargoArtifacts;
            }
          );
        }
      );

      overlays.default = final: prev: {
        craneLib = inputs.crane.mkLib final;
      };

      inherit (inputs.minnows) schemas;
    };
}
