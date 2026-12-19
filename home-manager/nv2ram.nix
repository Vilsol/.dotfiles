# Per-app VRAM limits (bar widget + user service). Limits only take effect on the
# nv2ram boot entry, where the patched NVIDIA module runs with its redirect enabled.
{inputs, ...}: {
  imports = [inputs.nv2ram.homeModules.default];

  services.nv2ram = {
    enable = true;
    dmsPlugin = true;
  };
}
