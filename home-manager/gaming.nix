{ pkgs, ... }:
{
  home.packages = with pkgs; [
    # tetrio-desktop
    mgba
    mindustry-wayland
    rare
    prismlauncher
    dolphin-emu
    heroic
  ];

  # run steam with gpu
  # xdg.dataFile."applications/steam.desktop".text =
  #   builtins.replaceStrings
  #     [ "Exec=" ]
  #     [
  #       "Exec=nvidia-offload "
  #     ]
  #     (builtins.readFile /run/current-system/sw/share/applications/steam.desktop);
  home.sessionVariables."STEAM_EXTRA_COMPAT_TOOLS_PATHS" =
    "\${HOME}/.steam/root/compatibilitytools.d";
}
