{ config, ... }:
{
  programs.zoxide = {
    enable = true;
    options = [ "--cmd cd" ];
  };
  home.sessionVariables = {
    _ZO_ECHO = 1; # print before cd
    _ZO_EXCLUDE_DIRS = "$HOME";
    _ZO_FZF_OPTS = builtins.concatStringsSep " " config.programs.fzf.changeDirWidget.options;
    _ZO_RESOLVE_SYMLINKS = 1;
  };
}
