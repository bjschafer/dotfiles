##############################
# tmux autostart             #
##############################
# Defines tmux_autostart; .zshrc invokes it as the last line, after
# ~/.zshrc.local, so per-machine overrides there are honored.
#
# Herdr (the TUI and Herdr.app) and Tern are detected below. To disable on a
# machine for any other reason, either:
#   echo 'ZSH_TMUX_AUTOSTART=0' >> ~/.zshrc.local
#   touch "${XDG_CONFIG_HOME:-$HOME/.config}/zsh/no-tmux-autostart"

tmux_autostart() {
    emulate -L zsh

    # Opt-outs, checked first so they're cheap and unconditional.
    [[ "${ZSH_TMUX_AUTOSTART:-1}" == 1 ]] || return 0
    [[ -e "${ZDOTDIR:-$HOME/.config/zsh}/no-tmux-autostart" ]] && return 0

    [[ -o interactive ]] || return 0
    (( $+commands[tmux] )) || return 0

    # `zsh -i -c CMD` (Zed tasks, editor runners) is interactive with a tty,
    # but exec'ing tmux here would swallow CMD.
    [[ -n "$ZSH_EXECUTION_STRING" ]] && return 0

    # Already multiplexed, or nested. The herdr TUI sets HERDR_ENV in its
    # panes; Herdr.app panes only carry herdr-core's HC_* variables.
    [[ -n "$TMUX" || -n "$STY" || -n "$ZELLIJ" || -n "$HERDR_ENV" ]] && return 0
    [[ "$HC_TERMINAL_SOCKET" == */herdr-core/* ]] && return 0
    # Tern has its own panes and persistent sessions.
    [[ -n "$TERN_PANE" ]] && return 0

    # Needs a real terminal on both ends.
    [[ -t 0 && -t 1 ]] || return 0

    # Editor- and agent-embedded terminals drive the shell themselves;
    # wrapping them in tmux breaks their control of the pane.
    [[ -n "$INSIDE_EMACS" || -n "$NVIM" || -n "$VIM_TERMINAL" ]] && return 0
    [[ -n "$VSCODE_INJECTION" || "$TERM_PROGRAM" == vscode ]] && return 0
    [[ -n "$ZED_TERM" || "$TERM_PROGRAM" == zed ]] && return 0
    [[ -n "$CLAUDECODE" || -n "$CLAUDE_CODE_ENTRYPOINT" ]] && return 0

    # Terminal.app only opens launchers here (.command files). It runs them
    # by typing the path into a login shell, so exec'ing tmux would send the
    # launcher's command into an existing session instead.
    [[ "$TERM_PROGRAM" == Apple_Terminal ]] && return 0

    # Pick a session: prefer an unattached one, then the most recently used,
    # so a second terminal doesn't mirror the view you're already looking at.
    # session_last_attached is empty for a never-attached session, and sort
    # collapses blank runs unless -t is given -- so emit an explicit 0 and
    # pin the separator, keeping sort's field numbering identical to cut's.
    local target
    target=$(tmux list-sessions \
        -F '#{session_attached} #{?session_last_attached,#{session_last_attached},0} #{session_name}' \
        2>/dev/null | sort -t' ' -k1,1n -k2,2nr | head -1 | cut -d' ' -f3-)

    if [[ -n "$target" ]]; then
        exec tmux attach-session -t "=${target}"
    else
        exec tmux new-session -s "${ZSH_TMUX_SESSION:-main}"
    fi
}
