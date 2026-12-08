{
  config,
  pkgs,
  colours,
  flake-inputs,
  ...
}:
{
  imports =
    map
      (
        fname:
        import ./pkgs/${fname}.nix {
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
        "bottom"
        "blesh"
        "cod"
        "common-git"
        "duf"
        "dust"
        "eza"
        "fzf"
        "glow"
        # "kitty" # use icat on remote
        # "latex"
        "lazygit"
        "micromamba"
        "neovim/neovim"
        "pdftools"
        # "python/python"
        "ripgrep"
        # "sublime-text/sublime-text"
        "starship"
        "tldr"
        "yazi"
        "zellij"
        "zoxide"
      ]
    ++ [
      (import ./themeing.nix {
        inherit config;
        inherit pkgs;
        inherit (flake-inputs) stylix;
      })
    ];
  home.packages = with pkgs; [
    fastfetch
    shfmt
    libqalculate
    nix-output-monitor
    xdg-ninja

    traceroute
    strace
    # ds9
    cloc
    visidata
    jq
    nbpreview

    cambium-nix

    just
    file
    hexyl
    gh
    sshfs
    lazydocker

    (pkgs.writeShellApplication {
      name = "docker-fzf-container";
      runtimeInputs = with pkgs; [ fzf ];
      text = ''
        containers=$(docker ps --all --format "table {{.ID}}\t{{.Image}}\t{{.Status}}\t{{.CreatedAt}}\t{{.Names}}\t{{.Ports}}"| sed 1d)
        selected_id=$(echo "$containers" | fzf --select-1 --query "''${1:-}")
        id=$(echo "$selected_id" | awk '{print $1}')
        echo "$id"
      '';
    })
    fzf-conda-envs
  ];

  programs.git = {
    settings = {
      credential.credentialStore = "gpg";
    };
    # signing.key = pkgs.lib.mkForce null;
    # signing.signByDefault = pkgs.lib.mkForce false;
  };

  home.sessionVariables = {
    AWS_SHARED_CREDENTIALS_FILE = "${config.xdg.configHome}/aws/credentials";
    AWS_CONFIG_FILE = "${config.xdg.configHome}/aws/config";
    AZURE_CONFIG_DIR = "${config.xdg.dataHome}/azure";
    DOCKER_CONFIG = "${config.xdg.configHome}/docker";
    DOTNET_CLI_HOME = "${config.xdg.dataHome}/dotnet";
    PYTHONSTARTUP = "${config.xdg.configHome}/python/pythonrc";
    IPYTHONDIR = "${config.xdg.configHome}/ipython";
    JUPYTER_CONFIG_DIR = "${config.xdg.configHome}/jupyter";
    NODE_REPL_HISTORY = "${config.xdg.stateHome}/node_repl_history";
    NPM_CONFIG_INIT_MODULE = "${config.xdg.configHome}/npm/config/npm-init.js";
    NPM_CONFIG_CACHE = "${config.xdg.cacheHome}/npm";
  };

  home.shellAliases = {
    tbt = "ssh tai@timbuktu";
    exe = "explorer.exe .";
    docker-ubuntu = "docker run --interactive --tty --rm ubuntu:latest bash -c 'apt update && bash'";
  };

  xdg.configFile."${config.xdg.configHome}/python/pythonrc".text = ''
    def is_vanilla() -> bool:
        import sys
        return not hasattr(__builtins__, '__IPYTHON__') and 'bpython' not in sys.argv[0]


    def setup_history():
        import os
        import atexit
        import readline
        from pathlib import Path

        if state_home := os.environ.get('XDG_STATE_HOME'): state_home = Path(state_home)
        else:
            state_home = Path.home() / '.local' / 'state'

        history: Path = state_home / 'python_history'

        if not os.path.exists(str(history)):
          f = open(str(history), mode='a')
          f.close()

        readline.read_history_file(str(history))
        atexit.register(readline.write_history_file, str(history))


    if is_vanilla():
        setup_history()
  '';

  # home.activation."astropyFoldersActivation" =
  #   with config.common;
  #   config.lib.dag.entryAfter [ "writeBoundary" ] ''
  #     if [[ ! -d "${configHome}/astropy" ]]; then
  #       mkdir "${configHome}/astropy"
  #     fi

  #     if [[ ! -d "${cacheHome}/astropy" ]]; then
  #       mkdir "${cacheHome}/astropy"
  #     fi
  #   '';

  # home.activation."linkBinariesForSudo" =
  #   let
  #     pkgname = pkgs.eza;
  #     binary = "eza";
  #   in
  #   config.lib.dag.entryAfter [ "writeBoundary" ] ''
  #     if [[ ! -e "/usr/bin/${binary}" ]]; then # file does not exist
  #       sudo ln -s ${pkgname}/bin/${binary} /usr/bin/${binary}
  #     fi
  #   '';

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };

  common.nixConfigDirectory = "${config.common.userHome}/Nix";
  common.useXDG = true;
  common.nixos = true;
  common.wsl = true;
  # home.shellAliases."storagespace" =
  # "dust --no-percent-bars --depth 0 --no-colors --skip-total --full-paths /1-Data-Fast /2-Data-Medium /3-Data-Slow /home/$USER /nix";
  home.stateVersion = "24.11";
}
