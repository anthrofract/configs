{ ... }:
{
  flake.commonModules.tmux =
    { ... }:
    {
      home-manager.sharedModules = [
        (
          { pkgs, ... }:
          let
            tmuxDrawer = pkgs.writeShellScript "tmux-drawer" ''
              set -eu
              tmux="${pkgs.tmux}/bin/tmux"
              s="$1" w="$2" p="$3"

              drawer=$("$tmux" show-option -qv -t "$s" @drawer_pane || true)
              dwin=""
              [ -n "$drawer" ] && dwin=$("$tmux" list-panes -s -t "$s" -f "#{==:#{pane_id},$drawer}" -F '#{window_id}')

              if [ "$dwin" = "$w" ]; then
                if [ "$drawer" = "$p" ]; then
                  prev=$("$tmux" show-option -qv -t "$s" @drawer_prev_pane || true)
                  if [ "$("$tmux" display-message -p -t "$w" '#{window_panes}')" -le 1 ]; then
                    if [ -n "$prev" ] && [ "$prev" != "$drawer" ] && "$tmux" select-window -t "$prev" 2>/dev/null; then
                      "$tmux" select-pane -t "$prev" 2>/dev/null || true
                    else
                      "$tmux" last-window -t "$s" 2>/dev/null || true
                    fi
                    exit 0
                  fi
                  "$tmux" break-pane -d -n drawer -s "$drawer" -t "$s:"
                  [ -n "$prev" ] && [ "$prev" != "$drawer" ] && [ "$("$tmux" display-message -p -t "$prev" '#{window_id}' 2>/dev/null || true)" = "$w" ] && "$tmux" select-pane -t "$prev"
                else
                  "$tmux" set-option -t "$s" @drawer_prev_pane "$p"
                  "$tmux" select-pane -t "$drawer"
                fi
                exit 0
              fi

              "$tmux" set-option -t "$s" @drawer_prev_pane "$p"
              [ "$("$tmux" display-message -p -t "$w" '#{window_zoomed_flag}')" = 1 ] && "$tmux" resize-pane -Z -t "$w"

              read -r target target_h < <("$tmux" list-panes -t "$w" -f '#{&&:#{pane_at_left},#{pane_at_bottom}}' -F '#{pane_id} #{pane_height}')
              win_h=$("$tmux" display-message -p -t "$w" '#{window_height}')
              h=$((win_h / 2))
              [ "$h" -lt 1 ] && h=1

              split_h=$h
              max_h=$((target_h / 2))
              [ "$max_h" -gt $((target_h - 2)) ] && max_h=$((target_h - 2))
              [ "$split_h" -gt "$max_h" ] && split_h=$max_h
              [ "$split_h" -lt 1 ] && split_h=1

              if [ -n "$dwin" ]; then
                "$tmux" join-pane -v -l "$split_h" -s "$drawer" -t "$target"
              else
                cwd=$("$tmux" display-message -p -t "$p" '#{pane_current_path}')
                new=$("$tmux" split-window -v -l "$split_h" -c "$cwd" -t "$target" -P -F '#{pane_id}')
                "$tmux" set-option -t "$s" @drawer_pane "$new"
              fi
              [ "$split_h" -lt "$h" ] && "$tmux" resize-pane -y "$h" || true
            '';
          in
          {
            programs.tmux = {
              enable = true;
              package = pkgs.tmux;
              aggressiveResize = true;
              baseIndex = 1;
              escapeTime = 0;
              focusEvents = true;
              historyLimit = 50000;
              keyMode = "vi";
              mouse = true;
              prefix = "`";
              plugins = [ pkgs.tmuxPlugins.vim-tmux-navigator ];
              shell = "${pkgs.nushell}/bin/nu";
              terminal = "tmux-256color";
              extraConfig = ''
                set-option -g display-time 4000
                set-option -g status-interval 1
                set-option -g detach-on-destroy off
                set-option -g set-titles on
                set-option -g set-titles-string "#S / #W"
                set-option -ga terminal-features ",xterm-ghostty:extkeys:sync:RGB"
                set-option -ga terminal-features "*:hyperlinks"

                set-option -gq allow-passthrough on
                set-option -g extended-keys on
                set-option -g extended-keys-format csi-u
                set-option -g renumber-windows on
                set-option -g set-clipboard on

                bind-key -n M-1 select-window -t 1
                bind-key -n M-2 select-window -t 2
                bind-key -n M-3 select-window -t 3
                bind-key -n M-4 select-window -t 4
                bind-key -n M-5 select-window -t 5
                bind-key -n M-6 select-window -t 6
                bind-key -n M-7 select-window -t 7
                bind-key -n M-8 select-window -t 8
                bind-key -n M-9 select-window -t 9

                bind-key \\ split-window -h -c "#{pane_current_path}"
                bind-key | split-window -hb -c "#{pane_current_path}"
                bind-key - split-window -v -c "#{pane_current_path}"
                bind-key _ split-window -vb -c "#{pane_current_path}"

                bind-key o display-popup -w 66% -h 66% -E "${pkgs.nushell}/bin/nu -l -c '~/projects/sesh/default/target/release/sesh tui'"
                bind-key a run-shell "${pkgs.nushell}/bin/nu -l -c '~/projects/sesh/default/target/release/sesh open scratch'"

                bind-key r source-file ~/.config/tmux/tmux.conf
                bind-key Space switch-client -l
                bind-key Enter run-shell "${tmuxDrawer} '#{session_id}' '#{window_id}' '#{pane_id}'"
                bind-key e select-layout -E
                bind-key x kill-pane
                bind-key X kill-session

                bind-key -n PPage if-shell -F '#{alternate_on}' 'send-keys PPage' 'copy-mode -eu'

                bind-key -T copy-mode-vi x send -X select-line
                bind-key -T copy-mode-vi WheelUpPane send-keys -X -N 2 scroll-up
                bind-key -T copy-mode-vi WheelDownPane send-keys -X -N 2 scroll-down

                set-option -s theme terminal
                set-option -g cursor-style blinking-block
                set-option -g status-position bottom
                set-option -g status-style bg="#322d2a",fg="#ebdbb2"

                set-option -g window-status-style bg="#322d2a",fg="#928374"
                set-option -g window-status-format " #{window_index}:#W#F"

                set-option -g window-status-current-style bg="#322d2a",fg="#ebdbb2"
                set-option -g window-status-current-format " (#W#{?#{==:#F,*},,#F})"

                set-option -g mode-style bg="#ebdbb2",fg="#322d2a",bold
                set-option -g message-style bg="#ebdbb2",fg="#322d2a"
                set-option -g message-command-style bg="#ebdbb2",fg="#322d2a"

                set-option -g pane-active-border-style fg="#665c54"
                set-option -g pane-border-style fg="#665c54"
                set-option -g popup-style default
                set-option -g popup-border-style fg="#665c54"

                set-option -g status-right-length 50
                set-option -g status-left-length 50
                set-option -g status-left "#[bg=#322d2a,fg=#ebdbb2] [#{session_name}] "
                set-option -g status-right "#H #{?#{==:#{pane_mode},copy-mode},#[bg=#ebdbb2]#[fg=black],}#{?client_prefix,#[bg=green]#[fg=black]  ,  }"

                set-environment -g TIMG_PIXELATION kitty
              '';
            };
          }
        )
      ];
    };
}
