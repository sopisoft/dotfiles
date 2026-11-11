# Auto-start zellij only for the outermost interactive shell.
if [[ ! -r /etc/arch-release ]] && [[ -o interactive ]] && [[ -t 0 ]] && [[ -t 1 ]] && [[ -z ${ZELLIJ:-} ]] && [[ -z ${CODEX_CI:-} ]] && [[ ${TERM:-} != dumb ]] && command -v zellij >/dev/null 2>&1; then
    exec zellij
fi
