zinit_home="${XDG_DATA_HOME:-$HOME/.local/share}/zinit/zinit.git"
if [[ -r "$zinit_home/zinit.zsh" ]]; then
    source "$zinit_home/zinit.zsh"
    zinit light zsh-users/zsh-completions
    zinit light zsh-users/zsh-autosuggestions
fi
unset zinit_home
