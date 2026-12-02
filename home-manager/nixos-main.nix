{
  config,
  pkgs,
  flake-inputs,
  colours,
  ...
}:
{
  # nixos-rebuild switch --install-bootloader --use-remote-sudo --flake ./path-to-flake#output-name
  # nix run home-manager/release-24.11 -- switch --impure --flake ./path-to-flake#output-name
  imports = [
    (import ./pkgs/agenix/agenix.nix {
      inherit config pkgs;
      inherit (flake-inputs) agenix;
    })
    (import ./pkgs/spotify.nix {
      inherit pkgs;
      inherit (flake-inputs) spicetify-nix;
    })
    (import ./themeing.nix {
      inherit config;
      inherit pkgs;
      inherit (flake-inputs) stylix;
    })
    (import ./pkgs/plasma/plasma.nix {
      inherit config pkgs colours;
      inherit (flake-inputs) plasma-manager;
    })

    ./gaming.nix
  ]
  ++ (map
    (
      fname:
      import (./. + "/pkgs/${fname}.nix") {
        inherit
          config
          pkgs
          colours
          ;
      }
    )
    [
      "bash"
      "bat"
      # "blesh" # uses colours
      "bottom"
      "cod"
      "duf"
      "dust"
      "eza"
      "firefox/firefox"
      "fzf"
      "git" # also installed system-wide
      "kitty"
      # "latex"
      "lazygit"
      "neovim/neovim"
      "pdftools"
      # "python/python"
      "ripgrep"
      "rofi/rofi" # uses colours
      "starship"
      # "sublime-text/sublime-text"
      "tldr"
      # "vscodium/vscodium"
      "xdg"
      "yazi"
      # "zotero/zotero"
      "zoxide"
    ]
  );

  home.packages = with pkgs; [
    # nix programs
    nix-output-monitor # sudo nixos-rebuild [usual options] |& nom
    nix-search-tv

    # cli programs
    cbonsai
    cloc
    dconf
    fastfetch
    jless # https://jless.io/user-guide
    jq
    lavat
    lua
    pond
    starfetch
    tokei
    ugrep
    unar
    wl-clipboard
    xdg-ninja

    # gui programs
    imv
    karp
    kdePackages.ark # archive manager
    kdePackages.dolphin
    krita
    kdePackages.okular
    onlyoffice-desktopeditors
    qjournalctl
    vlc
    zoom-us
    discord
    anki
    kdePackages.skanlite

    kdePackages.kdialog
    darktable
    bitwarden-desktop
    sshfs
    cambium
  ];

  xdg.desktopEntries."MarioKartWii" = {
    name = "Mario Kart Wii";
    exec = "nvidia-offload dolphin-emu-nogui --exec \"${config.common.userHome}/Games/Mario Kart Wii.nkit.iso\"";
    prefersNonDefaultGPU = true;
  };

  # could set this up to read filenames out of some custom config item so they can be populated next to the relevant locations
  home.activation.removeBackups = config.lib.dag.entryBefore [ "checkLinkTargets" ] /* bash */ ''
    remove() {
      backup="$1.backup"
      
      if [[ -f "$backup" ]]; then
        rm "$backup"
        echo "$backup removed"
      fi
    }
    run remove /home/tai/.config/gtkrc-2.0
    run remove ~/.config/mimeapps.list
  '';

  fonts.fontconfig.enable = true;

  programs.bash.bashrcExtra = ''
    # add completions
    complete -F _command get-package-path
    complete -F _command whichl
  '';
  xresources.path = "${config.common.configHome}/X11/xresources";
  home.shellAliases = {
    "install-smapi" = "steam-run ./internal/linux/SMAPI.installer";
    "rebuild-rpi" =
      "nixos-rebuild switch --flake ${config.common.nixConfigDirectory}#raspberry-pi --target-host tai@192.168.1.31 --build-host localhost --sudo --ask-sudo-password";
  };

  home.file."clean_bash.sh" = {
    text = ''
      #!/usr/bin/env bash

      kitty -- bash --norc
    '';
    executable = true;
  };

  common.nixConfigDirectory = "${config.home.homeDirectory}/Nix";
  common.useXDG = true;
  common.nixos = true;

  home.stateVersion = "23.11";
}
