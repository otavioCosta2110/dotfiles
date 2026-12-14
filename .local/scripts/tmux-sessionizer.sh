#!/usr/bin/env bash
switch_to() {
    if [[ -z $TMUX ]]; then
        exec tmux attach-session -t "$1"
    else
        tmux switch-client -t "$1"
    fi
}

has_session() {
    tmux list-sessions | grep -q "^$1:"
}

hydrate() {
    if [ -f $2/.tmux-sessionizer ]; then
        tmux send-keys -t $1 "source $2/.tmux-sessionizer" c-M
    elif [ -f $HOME/.tmux-sessionizer ]; then
        tmux send-keys -t $1 "source $HOME/.tmux-sessionizer" c-M
    fi
}

if [[ $# -eq 1 ]]; then
    selected=$1
else
    # If someone wants to make this extensible, i'll accept
    # PR
    # dirs_in_notes=find ~/dev/notes -mindepth 1 -maxdepth 1 -type d;
    selected=$( (
    find ~/httpTests ~/dev ~/dev/notes -mindepth 1 -maxdepth 1 -type d;
    # echo -e "$(dirs_in_notes)"
    echo -e ~/.config/nvim/;
    echo -e ~/.config/alacritty/;
    echo -e ~/.config/hypr/;
    echo -e ~/.config/i3/;
    echo -e ~/.config/sway/;
    echo -e ~/.local/scripts/;
    ) | fzf )
fi

if [[ -z $selected ]]; then
    exit 0
fi

selected_name=$(basename "$selected" | tr . _)
tmux_running=$(pgrep tmux)

if [[ -z $TMUX ]] && [[ -z $tmux_running ]]; then
    tmux new-session -ds $selected_name -c $selected
    hydrate $selected_name $selected
fi

if ! has_session $selected_name; then
    tmux new-session -ds $selected_name -c $selected
    hydrate $selected_name $selected
fi

switch_to $selected_name
