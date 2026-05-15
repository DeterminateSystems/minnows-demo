{
  inputs = {
    minnows.url = "https://flakehub.com/f/DeterminateSystems/minnows/*";
    nixpkgs.follows = "minnows/nixpkgs";

    nixpkgs-ovmf.url = "https://flakehub.com/f/NixOS/nixpkgs/=0.2505.811874";

    minnows-platform-qemu.url = "https://flakehub.com/f/DeterminateSystems/minnows-platform-qemu/*";
    minnows-platform-qemu.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    {
      self,
      minnows,
      nixpkgs,
      ...
    }@inputs:
    let
      supportedSystems = [
        "aarch64-linux"
        "x86_64-linux"
      ];
      forSystem =
        system: f:
        f rec {
          inherit system;
          pkgs = import nixpkgs {
            inherit system;
          };
          lib = pkgs.lib;
        };
      forAllSystems = f: nixpkgs.lib.genAttrs supportedSystems (system: (forSystem system f));
    in
    {
      inherit (minnows) schemas;

      minnowsSystems = forAllSystems (
        { system, pkgs, ... }:
        {
          default =
            inputs.minnows.lib.minnowsSystem {
              inherit system;

              metadata = {
                name = "sample-machine";
                description = "A Minnows system used for internal experimentation and continuous integration testing";
                flakeref = "minnows-sample-machine";
                attributes = {
                  role = "debug";
                };
                tags = [
                  "sample"
                  "testing"
                ];
              };

              platforms = {
                "demo-qemu" = {
                  definition = inputs.minnows-platform-qemu.minnowsPlatforms.default;
                };
                "demo-enable-debug" = {
                  definition = {
                    id = "enable-debug";
                    description = "enable-debug";
                    docs = "enable-debug";
                    include = {
                      minnows.debug = true;
                    };
                    mkBootspecOutputs = _: { };
                  };
                };
              };

              resources = {
                users.postgres = {
                  uid = 7;
                };

                groups.postgres = {
                  gid = 7;
                };

                devices.console = {
                  path = "/dev/console";
                };

                listeningPorts.postgres = {
                  family = null; # or limit to "ipv4" or "ipv6"
                  protocol = "tcp";
                  port = 5432;
                };

                listeningPorts.ssh = {
                  family = null;
                  protocol = "tcp";
                  port = 22;
                };

                listeningPorts.prometheus = {
                  family = null;
                  protocol = "tcp";
                  port = 9090;
                };

                listeningPorts.vault = {
                  family = null;
                  protocol = "tcp";
                  port = 8200;
                };

                listeningPorts.hello-frontend = {
                  family = null;
                  protocol = "tcp";
                  port = 3000;
                };

                listeningPorts.hello-backend = {
                  family = null;
                  protocol = "tcp";
                  port = 3001;
                };

                listeningPorts.hello-slow = {
                  family = null;
                  protocol = "tcp";
                  port = 5000;
                };
              };

              flows.test-true = {
                definition = (
                  { flow }:

                  flow.new {
                    about = {
                      name = "detsys/ugh-no-please-stop";
                      description = "ugh";
                      flakeref = "https://flakehub.com/f/DeterminateSystems/minnows-flow-test-kill-sshd/0.1";
                      tags = [
                        "demonstration"
                        "local access"
                      ];
                      docs = "no";
                      examples = [ ];
                    };

                    resources = {
                      devices.console = {
                        description = "Console to run the shell on";
                        example = "/dev/console";
                      };
                    };

                    interface = { };

                    capabilities = {
                      requiredCapabilities.runAsRoot = true;
                    };

                    # TODO: `this` here is not actually `implementation`, it's the resolved `interface` thinger.
                    implementation =
                      {
                        this,
                        flowContext,
                        pkgs,
                        resources,
                        ...
                      }:
                      let
                        inherit (resources.devices) console;

                        env = pkgs.buildEnv {
                          name = "minnows-test-kill-sshd-env";
                          paths = with pkgs; [
                            # The barebones things
                            coreutils
                            findutils
                            gnugrep
                            strace
                            util-linux
                            curl
                            systemd
                            iproute2
                            cacert
                            nftables
                            tcpdump
                            iputils
                            nix
                            procps
                          ];
                          pathsToLink = [ "/bin" ];
                        };
                        script = pkgs.writeShellScript "test-true.sh" ''
                          set -x
                          set -ueo pipefail
                          true
                        '';
                      in
                      {
                        systemd.services.test-kill-sshd = {
                          Install.WantedBy = [
                            "multi-user.target"
                          ];
                          Service.Type = "exec";
                          Service.KillSignal = "SIGKILL";
                          Service.TTYPath = console.path;
                          Service.StandardInput = "tty";
                          Service.StandardOutput = "tty";
                          Service.StandardError = "tty";
                          Service.ExecStart = "${script}";
                        };
                      };
                  }
                );

                config = { };

                resources = {
                  devices.console = "console";
                };

                grantedCapabilities.runAsRoot = true;
              };
            };
        }
      );

      checks = forAllSystems (
        { pkgs, system, ... }:
        {
          default = (
            let
              minnows-cli = inputs.minnows.packages.${system}.minnows-cli;
              bootspec = inputs.self.minnowsSystems.${system}.default.bootspec;
            in
            pkgs.runCommand "vmtest" { } ''
              set -x
              set -ueo pipefail

              sbdir="$(mktemp -d)"
              disk="$(mktemp --dry-run)"
              "${minnows-cli}/bin/minnows-cli" sb gen --dir "''${sbdir}"

              "${minnows-cli}/bin/minnows-cli" build-disk \
                --bootspec-path "${bootspec}" \
                --secure-boot-dir "''${sbdir}" \
                --output "''${disk}"

              "${minnows-cli}/bin/minnows-cli" run vmtest \
                --disk "''${disk}" \
                --var-store "''${sbdir}/vars.json" \
                --expect-success "flow-test-true-test-true.service"

              touch $out
            ''
          );
        }
      );
    };
}
