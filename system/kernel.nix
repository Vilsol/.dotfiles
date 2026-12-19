{
  pkgs,
  lib,
  ...
}: {
  boot = {
    kernelPackages = lib.mkDefault pkgs.linuxPackages_cachyos-lto-znver4;
    supportedFilesystems = ["ntfs"];
    loader.systemd-boot.enable = true;
    loader.efi.canTouchEfiVariables = true;
  };

  nixpkgs.config.packageOverrides = pkgs: {
    intel-vaapi-driver = pkgs.intel-vaapi-driver.override {enableHybridCodec = true;};
  };

  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver
      libva-vdpau-driver
      libvdpau-va-gl
    ];
  };

  services.scx-loader = {
    enable = true;
    config = {
      default_sched = "scx_lavd";
      # lavd ignores cgroup cpu.max unless asked; claude-cap's CPU caps depend on it.
      # A non-empty mode list replaces scx_loader's built-in Auto flags (--autopilot).
      scheds.scx_lavd.auto_mode = ["--enable-cpu-bw"];
    };
  };
}
