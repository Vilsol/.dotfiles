# Experimental: an extra "nv2ram" boot entry whose NVIDIA kernel module serves
# video memory requests over a cgroup's dmem.max from system RAM instead of
# failing them. The default boot entry keeps the stock module.
{
  config,
  lib,
  ...
}: let
  stock = config.hardware.nvidia.package;
in {
  specialisation.nv2ram.configuration = {
    # The patch is inert unless this key is set.
    boot.extraModprobeConfig = "options nvidia NVreg_RegistryDwords=RmMemacctSysmemRedirect=1";
    hardware.nvidia.package = lib.mkForce (stock
      // {
        open = stock.open.overrideAttrs (old: {
          patches = (old.patches or []) ++ [./nvidia-vidmem-sysmem-redirect.patch];
        });
      });
  };
}
