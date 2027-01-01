{
  description = "Portable development environments";

  inputs = {
    devenv = {
      inputs = {
        flake-parts.follows = "flake-parts";
        git-hooks.follows = "git-hooks";
        nixpkgs.follows = "nixpkgs";
      };
      url = "github:cachix/devenv";
    };

    devlib = {
      inputs = {
        devenv.follows = "devenv";
        flake-parts.follows = "flake-parts";
        git-hooks.follows = "git-hooks";
        nixpkgs.follows = "nixpkgs";
        treefmt-nix.follows = "treefmt-nix";
      };
      url = "github:shikanime-labs/devlib";
    };

    flake-parts = {
      inputs.nixpkgs-lib.follows = "nixpkgs";
      url = "github:hercules-ci/flake-parts";
    };

    git-hooks = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:cachix/git-hooks.nix";
    };

    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";

    treefmt-nix = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:numtide/treefmt-nix";
    };
  };

  nixConfig = {
    extra-substituters = [
      "https://cachix.cachix.org"
      "https://devenv.cachix.org"
      "https://shikanime-labs.cachix.org"
      "https://shikanime-studio.cachix.org"
      "https://nix-community.cachix.org"
    ];
    extra-trusted-public-keys = [
      "cachix.cachix.org-1:eWNHQldwUO7G2VkjpnjDbWwy4KQ/HNxht7H4SSoMckM="
      "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
      "shikanime-labs.cachix.org-1:ZaVsINKHNJYGzOvNLqwQn3siqkGiFmHyZB5ywqUqpcU="
      "shikanime-studio.cachix.org-1:KxV6aDFU81wzoR9u6pF1uq0dQbUuKbodOSP8/EJHXO0="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    ];
  };

  outputs =
    inputs@{
      devenv,
      devlib,
      flake-parts,
      git-hooks,
      nixpkgs,
      treefmt-nix,
      ...
    }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        devenv.flakeModule
        devlib.flakeModule
        git-hooks.flakeModule
        treefmt-nix.flakeModule
      ];

      flake.templates.default = {
        path = ./templates/default;
        description = "A devenv template with default settings.";
      };

      perSystem =
        {
          lib,
          pkgs,
          system,
          ...
        }:
        with lib;
        {
          _module.args.pkgs = import nixpkgs {
            inherit system;
            config.allowUnfree = true;
          };

          devenv.shells = rec {
            default.imports = [
              devlib.devenvModules.git
              devlib.devenvModules.nix
              devlib.devenvModules.shell
            ];

            base = {
              containers = mkForce { };

              packages = with pkgs; [
                gh
                sapling
              ];
            };

            cloud-pi-native = {
              imports = [ base ];

              env.TELEPORT_ADD_KEYS_TO_AGENT = "no";

              packages = with pkgs; [
                jre_minimal
                kubectl
                kubectl-cnpg
                kubernetes-helm
                sonarqube-cli
                teleport
                vault
                velero
              ];
            };

            "cloud-pi-native/console" = {
              imports = [ cloud-pi-native ];

              env = {
                PRISMA_FMT_BINARY = "${pkgs.prisma-engines_6}/bin/prisma-fmt";
                PRISMA_QUERY_ENGINE_BINARY = "${pkgs.prisma-engines_6}/bin/query-engine";
                PRISMA_QUERY_ENGINE_LIBRARY = "${pkgs.prisma-engines_6}/lib/libquery_engine.node";
                PRISMA_SCHEMA_ENGINE_BINARY = "${pkgs.prisma-engines_6}/bin/schema-engine";
              };

              languages.javascript = {
                enable = true;
                pnpm.enable = true;
              };

              packages =
                with pkgs;
                [
                  docker
                  firefox
                  nodejs_26
                ]
                ++ optional (lib.meta.availableOn stdenv.hostPlatform chromium) chromium;

              services.prometheus = {
                enable = true;
                experimentalFeatures = {
                  enableExemplars = true;
                  enableOTLP = true;
                  enableTracing = true;
                };
              };
            };

            "cloud-pi-native/helm-charts" = {
              imports = [ cloud-pi-native ];

              languages.helm.enable = true;

              packages = with pkgs; [
                chart-testing
                helm-docs
              ];
            };

            "cloud-pi-native/socle" = {
              imports = [ cloud-pi-native ];

              languages = {
                python = {
                  enable = true;
                  uv.enable = true;
                };
                ruby.enable = true;
              };

              packages = with pkgs; [
                ansible
                gnutar
                yq-go
              ];
            };

            codegouvfr = {
              containers = mkForce { };

              languages.javascript = {
                enable = true;
                yarn.enable = true;
              };
            };

            jj-vcs = {
              imports = [ base ];

              languages.rust.enable = true;

              packages = with pkgs; [ libiconv ];
            };

            facebook.imports = [ base ];

            "facebook/sapling" = {
              imports = [ facebook ];

              languages = {
                javascript = {
                  enable = true;
                  yarn.enable = true;
                };
                rust.enable = true;
                python.enable = true;
              };

              packages = with pkgs; [
                gnumake
                libiconv
                mercurial
              ];
            };

            torvalds.imports = [ base ];

            "torvalds/linux" = {
              imports = [ torvalds ];

              languages.c.enable = true;

              packages =
                with pkgs;
                [
                  bc
                  bison
                  flex
                  gcc
                  gnumake
                  ncurses
                  openssl
                  pkg-config
                  python3
                  zlib
                ]
                ++ optional (lib.meta.availableOn stdenv.hostPlatform elfutils) elfutils
                ++ optional (lib.meta.availableOn stdenv.hostPlatform pahole) pahole;
            };

            longhorn = {
              imports = [ base ];

              git-hooks.hooks = {
                golangci-lint.enable = true;
                gotest.enable = true;
              };

              languages.go.enable = true;

              packages = with pkgs; [
                docker
                gnumake
                kubectl
                kustomize
              ];
            };

            nixos = {
              imports = [ base ];

              languages.nix.enable = true;

              packages = with pkgs; [ nixpkgs-review ];
            };

            zed = {
              imports = [ base ];

              languages.rust.enable = false;

              packages = with pkgs; [
                cmake
                clang
                curl
                fontconfig
                gettext
                git
                jq
                libgit2
                libx11
                libxcb
                libxkbcommon
                zstd
                llvm
                lld
                openssl
                pkg-config
                sqlite
                zlib
              ];
            };

            shikanime-studio = {
              imports = [ base ];

              languages.nix.enable = true;

              packages = with pkgs; [ ghstack ];
            };
          };
        };

      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
    };
}
