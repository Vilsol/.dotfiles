{
  description = "NixOS configuration";

  inputs = {
    systems.url = "github:nix-systems/default";

    nixpkgs.url = "flake:nixpkgs/nixos-unstable";

    flake-utils.url = "github:numtide/flake-utils";
    flake-utils.inputs.systems.follows = "systems";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    nix-vscode-extensions.url = "github:nix-community/nix-vscode-extensions";
    nix-vscode-extensions.inputs.nixpkgs.follows = "nixpkgs";

    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    pre-commit-hooks = {
      url = "github:cachix/pre-commit-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Kept as a fallback while its binary cache is down
    # (xddxdd/nix-cachyos-kernel#110); kernels now come from chaotic.
    nix-cachyos-kernel = {
      url = "github:xddxdd/nix-cachyos-kernel/release";
    };

    # No nixpkgs.follows: Nyx builds against its own pin, and following ours
    # changes the kernel's store path and misses nyx-cache.chaotic.cx.
    chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable";

    witr = {
      url = "github:pranshuparmar/witr";
    };

    hyprland = {
      # Tracks main, pinned by flake.lock. NOT a 0.56.x tag: v0.56.0/.1/.2 all ship
      # the same Fifo.cpp that fifo-locks on wp_fifo_v1.wait_barrier alone. Both the
      # NVIDIA and Mesa Vulkan WSIs send an extra empty wait_barrier commit per frame
      # as a liveness safeguard, so that dummy commit gets held for a whole refresh:
      # native Wayland clients present 5 refreshes per 4 frames (48fps on a 60Hz
      # output). Fixed upstream only on main, by 6484f43 (PR #15504), which gates the
      # lock on `barrierSet && barrierWait`. Never backported to 0.56.x.
      #
      # The old "master breaks split-monitor-workspaces" pin no longer applies: the
      # plugin is a Lua package now, not a C++ plugin, so nothing links its ABI.
      url = "github:hyprwm/Hyprland";
    };

    hyprland-plugins = {
      url = "github:hyprwm/hyprland-plugins";
      inputs.hyprland.follows = "hyprland";
    };

    split-monitor-workspaces = {
      url = "github:Duckonaut/split-monitor-workspaces";
      inputs.hyprland.follows = "hyprland";
    };

    hyprshell = {
      url = "github:H3rmt/hyprshell?ref=hyprshell-release";
    };

    lan-mouse = {
      url = "github:feschber/lan-mouse";
    };

    quickshell = {
      url = "git+https://git.outfoxxed.me/outfoxxed/quickshell";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dank-material-shell = {
      url = "github:duxlabs-dev/dux-shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    claude-desktop = {
      # Pinned to 1.9255.2 (last release before the 1.9659.2 bump, whose
      # patcher fails with "addTrustedFolder anchor not found"; see upstream
      # issue #677). Revert to unpinned HEAD once the fix PR #674 merges.
      url = "github:aaddrick/claude-desktop-debian/5dd948e96d853ed37636bc0e2368fc2665cd1104";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    firefox-nightly = {
      # Nightly, not release: release/beta hard-block DMABuf WebGL on every NVIDIA
      # proprietary driver (bug 1924578), so WebGL frames get read back and
      # re-uploaded. Street View / GeoGuessr at 4K lag badly. Nightly only
      # blocks drivers 470..580.76.05 (bug 1981326). gfx.blocklist.all is
      # compiled out on release, so there's no pref to lift it there.
      url = "github:nix-community/flake-firefox-nightly";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    klados = {
      url = "github:Vilsol/klados";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    screepy = {
      url = "github:erencanucarr/screepy";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixcord = {
      url = "github:4evy/nixcord";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Local checkout; run `nix flake update nv2ram` after changing it.
    nv2ram = {
      url = "path:/home/vilsol/Projects/Vilsol/nv2ram";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    self,
    nixpkgs,
    home-manager,
    pre-commit-hooks,
    flake-utils,
    ...
  } @ inputs:
    flake-utils.lib.eachDefaultSystem (
      system: let
        # Plain nixpkgs: this shell only runs the pre-commit hooks, so it needs
        # neither the overlays nor the config the machines use.
        pkgs = nixpkgs.legacyPackages.${system};
      in {
        formatter = pkgs.alejandra;

        checks = {
          pre-commit-hooks = pre-commit-hooks.lib.${system}.run {
            hooks = {
              alejandra.enable = true;
              statix.enable = true;
              deadnix.enable = true;
            };

            src = ./.;
          };
        };

        devShells.default = pkgs.mkShell {
          inherit (self.checks.${system}.pre-commit-hooks) shellHook;
        };
      }
    )
    // (
      let
        mkSystem = system: name: is-full-desktop: let
          # Every module reaches flake inputs as `inputs.<name>`, so adding an
          # input needs no change here.
          specialArgs = {inherit inputs;};

          modules = [
            {
              nixpkgs.overlays = import ./overlays inputs;
            }

            (./. + "/system/machines/${name}/configuration.nix")

            inputs.chaotic.nixosModules.default

            home-manager.nixosModules.home-manager
            {
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                users.vilsol = {
                  imports = [./home-manager/default.nix];
                  my.fullDesktop = is-full-desktop;
                };
                extraSpecialArgs = specialArgs;
              };
            }
          ];
        in
          nixpkgs.lib.nixosSystem {
            inherit system modules specialArgs;
          };
      in {
        nixosConfigurations = {
          cortex = mkSystem "x86_64-linux" "cortex" true;
          framework = mkSystem "x86_64-linux" "framework" false;
        };
      }
    );
}
