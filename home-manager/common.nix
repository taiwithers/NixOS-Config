{
  config,
  pkgs,
  config-name,
  ...
}:
{
  options.common = with pkgs.lib; {
    nixConfigDirectory = mkOption {
      default = ../.;
      type = types.path;
      description = "location of nix config";
    };

    useXDG = mkOption {
      default = true;
      type = types.bool;
      description = ''
        Tell Nix and Home Manager to use XDG directories.
        Requires manually adding 'use-xdg-base-directories = true' to /etc/nix/nix.conf on non-NixOS'';
    };

    nixos = mkOption {
      default = true;
      type = types.bool;
    };

    wsl = mkOption {
      default = false;
      type = types.bool;
    };

    # Reference options
    userHome = mkOption { default = "/home/${config.home.username}"; };
    configHome = mkOption { default = config.xdg.configHome; };
    stateHome = mkOption { default = config.xdg.stateHome; };
    dataHome = mkOption { default = config.xdg.dataHome; };
    cacheHome = mkOption { default = config.xdg.cacheHome; };
    hm-session-vars = mkOption { default = ""; };
  };

  config = {
    # Option-controlled configs
    home.preferXdgDirectories = config.common.useXDG;
    nix.settings.use-xdg-base-directories = config.common.useXDG; # throws warning but is needed for correct location of hm-session-variables.sh
    common.hm-session-vars =
      if config.common.useXDG then
        "~/.local/state/nix/profile/etc/profile.d/hm-session-vars.sh"
      else
        "/etc/profiles/per-user/${config.home.username}/etc/profile.d/hm-session-vars.sh";

    targets.genericLinux.enable = !config.common.nixos;

    # Static configs
    home.sessionVariables = with config.common; {
      XDG_CONFIG_HOME = configHome;
      XDG_STATE_HOME = stateHome;
      XDG_DATA_HOME = dataHome;
      XDG_CACHE_HOME = cacheHome;

      LESS = "--quit-if-one-screen --line-numbers --squeeze-blank-lines --use-color --RAW-CONTROL-CHARS";

      _JAVA_OPTIONS = "-Djava.util.prefs.userRoot=${configHome}/java";
      CUDA_CACHE_PATH = "${cacheHome}/nv";
      ERRFILE = "${cacheHome}/x11/xsession-errors";
      GNUPGHOME = "${dataHome}/GNUPG";
      ICEAUTHORITY = "${cacheHome}/ICEauthority";
      KERAS_HOME = "${stateHome}/keras";
      LESSHISTFILE = "${stateHome}/less_history";
      PARALLEL_HOME = "${configHome}/parallel";
      PASSWORD_STORE_DIR = "${dataHome}/pass";
      SQLITE_HISTORY = "${cacheHome}/sqlite_history";
      TEXMFVAR = "${cacheHome}/texlive/texmf-var";
      USERXSESSIONRC = "${cacheHome}/x11/xsessionrc";
      FIGNORE = ".lock"; # don't include .lock files in filename completion

      __HM_SESS_VARS_SOURCED = ""; # "unset" this
    };

    programs.fd.enable = true;
    programs.ripgrep.enable = true;

    home.packages =
      with pkgs;
      [
        # nix
        # nixfmt # broken on 25.11 - Dec 14
        clean
        get-package-path
        search
        nixshell
        nvd
        diff-nix-generations
        nix-tree

        # utilities
        rename
        sd
        zip
        trash-cli
        whichl
        htop
        tree
        whois
        nmap
        unzip
        python-http-server
        sysz # fzf on systemctl objects
      ]
      ++ pkgs.lib.optionals (!config.common.nixos) [
        coreutils
        xdg-utils
        diffutils
        findutils
        curl
      ]
      ++ pkgs.lib.optionals config.common.nixos [
        nixos-generations

        # fonts
        cm_unicode
        open-sans
        dejavu_fonts
        nerd-fonts.space-mono
        nerd-fonts.symbols-only
        nerd-fonts.intone-mono
      ];

    home.shellAliases =
      with config.common;
      {
        ".." = "cd ..";
        "chx" = "chmod +x";
        "aliases" = "alias | bat --language sh --plain";
        "rm" = "rm --interactive=always --verbose";
        "mv" = "mv --interactive";
        "lsblk" = "lsblk | bat --language=conf --plain";
        "untar" = "tar -xvf";
        "printenv" = "printenv | sort | bat --plain --language sh";
        "wget" = "wget --hsts-file=${stateHome}/wget_hsts";
        "o" = "xdg-open";
        "confdir" = "cd ${nixConfigDirectory}";
        "nvdir" = "cd ${nixConfigDirectory}/home-manager/pkgs/neovim";
        "rebuild" =
          "home-manager switch --flake ${nixConfigDirectory}#${config-name} --impure && diff-hm-generations ";
        # note we need `--impure` in order to symlink wsl-clipboard.lua
        "pullconfig" = "(cd ${nixConfigDirectory} && git pull)";
        "formatconfig" = "(cd ${nixConfigDirectory} && nix fmt)";
        "diff-hm-generations" = "diff-nix-generations home";
        "which" = "(alias; declare -f) | which --read-alias --read-functions --show-tilde --show-dot";
      }
      // pkgs.lib.optionalAttrs config.common.nixos {
        "nixrebuild" =
          let
            nixconfig-name = pkgs.lib.lists.last (pkgs.lib.strings.splitString "-" config-name);
          in
          "nixos-rebuild switch --show-trace --sudo --flake ${nixConfigDirectory}#${nixconfig-name} && diff-nixos-generations ";
        "diff-nixos-generations" = "diff-nix-generations nixos";
      };

    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;
      settings."*" = {
        forwardAgent = false;
        serverAliveInterval = 0;
        serverAliveCountMax = 3;
        hashKnownHosts = false;
        userKnownHostsFile = "~/.ssh/known_hosts";
        controlMaster = "no";
        controlPath = "~/.ssh/master-%r@%n:%p";
        controlPersist = "no";
      };
      includes = [ "extras/*" ];
    };

    programs.bash.bashrcExtra = ''
      # add completions
      complete -F _command get-package-path
      complete -F _command whichl
    '';

    xdg.configFile."${config.common.configHome}/vim/vimrc".text = ''
      if !has('nvim') " Neovim has its own location which already complies with XDG specification
        set viminfofile=$XDG_STATE_HOME/viminfo
      endif
    '';

    home.file = pkgs.lib.optionalAttrs (!config.common.nixos) {
      ".hushlogin".text = "";
    };

    programs.man = {
      enable = true; # default true
      generateCaches = true; # slightly slows rebuild, but allows things like apropos to work
    };

    programs.direnv = {
      enable = true;
      nix-direnv.enable = true;
      config = {
        global.hide_env_diff = true; # don't show big blob of environment variable changes
      };
    };

    home.backupFileExtension = "backup";
    home.pointerCursor.enable = true; # new since 26.11
    news.display = "silent"; # no output about hm news during switch
    nix.package = pkgs.lix;
    nix.settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
    # nix.settings.trusted-users = [ "@wheel"]; # no effect i think, needs to be done in /etc/nix/nix.conf

    home.homeDirectory = config.common.userHome;
    programs.home-manager.enable = true;
  };
}
