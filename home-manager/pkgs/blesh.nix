{
  config,
  pkgs,
  colours,
  ...
}:
{
  home.packages = [ pkgs.blesh ];
  programs.bash.bashrcExtra = pkgs.lib.mkAfter ''
    source ${pkgs.bash-completion}/share/bash-completion/bash_completion

    if [[ -n "$(builtin type -P blesh-share)" ]]; then
      source $(blesh-share)/ble.sh
    else
      source ${pkgs.blesh}/share/blesh/ble.sh
    fi
  '';
  xdg.configFile."${config.common.configHome}/blesh/init.sh".text = with colours.hex-hash; /* bash */ ''
    function toggle-comment() {
      # grab last command if nothing in current line
      if [[ -z $READLINE_LINE ]]; then
        READLINE_LINE="$(sed -n '$p' $HISTFILE)"
      fi
      # toggle comment string on current command
      if [[ $READLINE_LINE == \#* ]]; then
        READLINE_LINE="''${READLINE_LINE#'# '}"
        ((READLINE_POINT -= 2))
      elif [[ -n $READLINE_LINE ]]; then
        READLINE_LINE="# $READLINE_LINE"
        ((READLINE_POINT += 2))
      fi
    }

    function toggle-sudo() {
      # grab last command if nothing in current line
      if [[ -z $READLINE_LINE ]]; then
        READLINE_LINE="$(sed -n '$p' $HISTFILE)"
      fi
      # toggle `sudo` on current command
      if [[ $READLINE_LINE == sudo\ * ]]; then
        READLINE_LINE="''${READLINE_LINE#sudo }"
        ((READLINE_POINT -= 5))
      elif [[ -n $READLINE_LINE ]]; then
        READLINE_LINE="sudo $READLINE_LINE"
        ((READLINE_POINT += 5))
      fi
    }

    # vim mode settings
    function my/keymap-setup {
      # indicate normal just like insert
      bleopt keymap_vi_mode_string_nmap=$'\e[1m-- NORMAL --\e[m'

      # change cursor shape depending on mode
      _ble_term_Ss=$'\e[@1 q'
      ble-bind -m vi_nmap --cursor 2
      ble-bind -m vi_imap --cursor 5
      ble-bind -m vi_omap --cursor 4
      ble-bind -m vi_xmap --cursor 2
      ble-bind -m vi_cmap --cursor 0

      # -c binds to a shell command
      # -x binds to run an editing function
      # -f binds to run a widget
      ble-bind -m vi_imap -x 'C-c' 'toggle-comment'
      ble-bind -m vi_nmap -x 'C-c' 'toggle-comment'
      ble-bind -m vi_imap -x 'C-s' 'toggle-sudo'
      ble-bind -m vi_nmap -x 'C-s' 'toggle-sudo'
      ble-bind -m vi_imap -f 'C-g' 'insert-last-argument'
      ble-bind -m vi_nmap -f 'C-g' 'insert-last-argument'

      # open in editor, then execute
      ble-bind -m vi_nmap -f 'C-x C-x' 'vi-command/edit-and-execute-command'
      ble-bind -m vi_imap -f 'C-x C-x' 'edit-and-execute-command'

      ble-import lib/vim-surround # vim-surround
    }

    # completion settings
    function my/completion-setup {
      # generic
      # C-x /,! : start menu completion of filenames,commands
      bleopt complete_ambiguous= # Disable ambiguous completion

      # auto completion
      bleopt complete_auto_complete= # Disable auto-complete, default to menu if more than one option
      bleopt complete_auto_history=  # Disable auto-complete based on the command history
      ble-bind -m auto_complete -f TAB auto_complete/insert

      # menu completion
      bleopt complete_menu_maxlines=10
      bleopt complete_menu_style=desc # use align-nowrap for the grid without descriptions

    }

    blehook/eval-after-load keymap_vi my/keymap-setup
    blehook/eval-after-load complete my/completion-setup
    set -o vi # use vim mode for ble.sh

    ble-import -d integration/fzf-completion
    ble-import -d integration/fzf-key-bindings
    ble-import -d integration/fzf-menu

    bleopt edit_magic_accept=verify-syntax:sabbrev
    ble-sabbrev help='--help 2>&1 | bat --language=help --style=plain'

    bleopt prompt_eol_mark="" # Disable EOF marker like "[ble: EOF]"
    bleopt exec_errexit_mark= # Disable error exit marker like "[ble: exit %d]"
    bleopt exec_elapsed_mark= # Disable elapsed-time marker like "[ble: elapsed 1.203s (CPU 0.4%)]"
    bleopt prompt_rps1_transient=1 # only show most recent right prompt

    bleopt history_share=1         # share history between bash sessions

    # set up colors
    ble-face region='fg=${white},bg=${navy}' # selected text in editing line
    ble-face region_target= # "affected region of current command"
    ble-face region_match= # matched range of searches
    ble-face region_insert= # temp texts for dabbrev and menu completion
    ble-face disabled='fg=${grey}'
    ble-face overwrite_mode= # character which will be overwritten by the next input
    ble-face syntax_default='fg=${white}'
    ble-face syntax_command='fg=${green}'
    ble-face syntax_quoted= # quotation content
    ble-face syntax_quotation='copy:syntax_quoted' # quotation marks
    ble-face syntax_escape='fg=${pink}' # escapes like \?
    ble-face syntax_expr='fg=${light-blue}' # arithmetic expressions
    ble-face syntax_error='fg=${white},bg=${red}'
    ble-face syntax_varname='fg=${light-blue}'
    ble-face syntax_delimiter='bold' # ; & | etc
    ble-face syntax_param_expansion=
    ble-face syntax_function_name='fg=${pink}'
    ble-face syntax_comment='fg=${grey}'
    ble-face syntax_glob=
    ble-face syntax_brace=
    ble-face syntax_tilde=
    ble-face syntax_document=
    ble-face syntax_document_begin=
    ble-face command_builtin='copy:syntax_command'
    ble-face command_builtin_dot='copy:command_builtin' # '.' command
    ble-face command_alias='fg=${green},bold'
    ble-face command_function='copy:syntax_function_name'
    ble-face command_file='fg=${white}'
    ble-face command_keyword='fg=${brown}'
    ble-face command_jobs=
    ble-face command_directory='fg=${light-blue}'
    ble-face command_suffix= # filenames matching sufix sabbrevs
    ble-face command_suffix_new= # non-existent filenames matching suffix sabbrevs
    ble-face argument_option='fg=${peach}'
    ble-face argument_error='fg=${red}'
    # ble-face filename_directory='copy:command_directory' # LS_COLORS
    # ble-face filename_directory_sticky='copy:command_directory' # directories with sticky bit
    # ble-face filename_link='fg=${cyan}' # symbolic links
    # ble-face filename_orphan='fg=${cyan},bg=${red}' # dangling links
    # ble-face filename_setuid= # files with setuid bit
    # ble-face filename_setgid= # files with setgid bit
    # ble-face filename_executable='fg=${green}'
    # ble-face filename_other= # default
    # ble-face filename_socket=
    # ble-face filename_pipe=
    # ble-face filename_character= # character devices
    # ble-face filename_block= # block devices
    # ble-face filename_url='fg=${cyan},underline'
    ble-face filename_warning= # filename with warning?
    ble-face filename_ls_colors= # additional attributes for bleopt filename_ls_colors
    ble-face varname_unset='fg=${red}'
    ble-face varname_export='fg=${peach},bold' # enviroment variables
    ble-face varname_array='copy:syntax_varname'
    ble-face varname_hash='copy:syntax_varname'
    ble-face varname_number='copy:syntax_varname'
    ble-face varname_readonly='fg=${orange}'
    ble-face varname_transform='copy:syntax_varname'
    ble-face varname_empty='copy:varname_unset'
    ble-face varname_expr='copy:syntax_varname'
    ble-face varname_new='copy:varname_export' # when assigning new variables

    bleopt filename_ls_colors="$LS_COLORS"
  '';
}
