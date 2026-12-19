# Single source of overlays. Imported by the NixOS module system so that every
# `pkgs` in this flake -- system modules and home-manager alike (useGlobalPkgs
# is on) -- resolves against the same package set.
inputs: [
  inputs.nix-cachyos-kernel.overlays.pinned
  inputs.nix-vscode-extensions.overlays.default
  inputs.claude-desktop.overlays.default

  (_final: prev:
    if prev.stdenv.hostPlatform.system == "i686-linux"
    then {
      openldap = prev.openldap.overrideAttrs (_: {
        doCheck = false;
      });
    }
    else {})

  # patool's tests fail under python 3.14 (nixpkgs#540025); it is
  # only pulled in as a bottles library dep. pytestCheckHook runs
  # in installCheckPhase, so doCheck is not the flag to unset.
  # Drop once that issue closes.
  (_final: prev: {
    pythonPackagesExtensions =
      prev.pythonPackagesExtensions
      ++ [
        (_pyFinal: pyPrev: {
          patool = pyPrev.patool.overrideAttrs (_: {
            doInstallCheck = false;
          });
        })
      ];
  })

  # Python derivations now default to __structuredAttrs, so the list
  # sphinxBuilders becomes a bash array and sphinx-hook's
  # `$sphinxBuilders` only sees "html"; the man output is never built.
  # Pulled in by DMS calendar events. Drop once the hook handles arrays.
  (_final: prev: {
    khal = prev.khal.overrideAttrs (_: {
      sphinxBuilders = "html man";
    });
  })

  # Discord 1.0.171 dropped the legacy module updater, so the modules
  # nixpkgs stages are never put on the require path ("Cannot find
  # module 'discord_desktop_core'"). build_info's disableUpdater +
  # localModulesRoot makes it load them directly. Drop once
  # nixpkgs#587050 closes.
  (final: prev: {
    discord = prev.discord.override {
      unwrappedDiscord = prev.discord.unwrappedDiscord.overrideAttrs (old: {
        nativeBuildInputs = old.nativeBuildInputs ++ [final.jq];
        postInstall =
          (old.postInstall or "")
          + ''
            for app in $out/opt/*/; do
              jq --arg root "''${app}modules" '. + { disableUpdater: true, localModulesRoot: $root }' \
                "$app/resources/build_info.json" > build_info.json
              install -m444 build_info.json "$app/resources/build_info.json"
            done
          '';
      });
    };
  })
]
