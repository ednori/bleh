# Personal (non-Google) tmux config. Same as the work one, but the CitC `tw`
# picker is replaced by a plain project/session picker (bin/ts).
# Install: copy this folder to ~/.config/tmux/ (tmux 3.2+), then
#   git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
# and press prefix I inside tmux to install plugins.

unbind r
bind r source-file ~/.config/tmux/tmux.conf \; display "Config reloaded!"

# niceties
set -g mouse on
set -g set-clipboard on

# open panes/windows in zsh, wherever it is installed (Linux /usr/bin, macOS /bin, Homebrew)
run-shell 'command -v zsh >/dev/null && tmux set -g default-shell "$(command -v zsh)" || true'

# true color: tell tmux the outer terminal supports RGB
set -g default-terminal "tmux-256color"
set -as terminal-features ",*:RGB"
set -sg escape-time 10   # snappy <Esc> in nvim

# status line
set -g status-style "bg=default fg=#888888"
set -g status-justify centre
# Window label: your name if renamed (prefix ,), otherwise the folder name.
set-window-option -g window-status-format " #I:#{?automatic-rename,#{b:pane_current_path},#W}"
set -g window-status-style  fg=#888888
set-window-option -g window-status-current-format " #I:#{?automatic-rename,#{b:pane_current_path},#W}"
set-window-option -g window-status-current-style "fg=red, bold"
set -g status-interval 5
set -g status-left "#{pane_current_command} "
set -g status-right "#S "

unbind C-b
set -g prefix C-a
bind C-a send-prefix

set -g base-index 1
set -g pane-base-index 1
set -g renumber-windows on

bind C-c new-session

# find session
bind C-f command-prompt -p find-session 'switch-client -t %%'

set-window-option -g mode-keys vi
bind-key -T copy-mode-vi v send -X begin-selection
bind-key -T copy-mode-vi V send -X select-line

# pane navigation
bind h select-pane -L # move left
bind j select-pane -D # move down
bind k select-pane -U # move up
bind l select-pane -R # move right
bind > swap-pane -D   # swap current pane with the next one
bind < swap-pane -U   # swap current pane with the previous one

# pane resizing
bind -r H resize-pane -L 2
bind -r J resize-pane -D 2
bind -r K resize-pane -U 2
bind -r L resize-pane -R 2

# ---- sessions / project homes --------------------------------------------
# prefix o   picker: sessions + project dirs (type a new name to create one)
# prefix P   pin current pane folder as this session's home (press again to re-pin)
# prefix c   new window at home (falls back to current folder)
bind o display-popup -E -w 85% -h 75% "$HOME/.config/tmux/bin/ts"
bind P set -F @home "#{pane_current_path}" \; display "home: #{pane_current_path}"
bind c new-window -c "#{?@home,#{@home},#{pane_current_path}}"
# splits open in the current pane's folder
bind - split-window -v -c "#{pane_current_path}"
bind '"' split-window -v -c "#{pane_current_path}"
bind % split-window -h -c "#{pane_current_path}"
# move current window left/right (hold to repeat)
bind -r C-h swap-window -d -t -1
bind -r C-l swap-window -d -t +1

set -g @plugin 'tmux-plugins/tpm'
set -g @plugin 'tmux-plugins/tmux-yank'
set -g @plugin 'tmux-plugins/tmux-resurrect'
set -g @plugin 'tmux-plugins/tmux-continuum'
set -g @continuum-restore 'on'        # restore last saved sessions when tmux starts
set -g @continuum-save-interval '15'  # minutes

run ~/.tmux/plugins/tpm/tpm
