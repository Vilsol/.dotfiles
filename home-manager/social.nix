{
  pkgs,
  inputs,
  ...
}: {
  imports = [inputs.nixcord.homeModules.nixcord];

  home.packages = with pkgs; [
    # element-desktop
    slack
    telegram-desktop
    # quasselClient
    # vesktop
    # discord-canary
  ];

  # Phoenix: Discord's native (Rust) client; the Electron one is disabled.
  programs.nixcord = {
    enable = true;
    discord.enable = false;
    discord.phoenix.enable = true;
  };
}
