{ ... }:
{
  flake.commonModules.tmux =
    { ... }:
    {
      home-manager.sharedModules = [
        (
          { pkgs, ... }:
          let
            nu = "${pkgs.nushell}/bin/nu";
            # Empty if the saved pane has been killed or moved to another window.
            paneInWindow = option: "#{P:#{?#{==:#{pane_id},#{${option}}},1,}}";
            drawerHere = paneInWindow "@drawer_pane";
            previousHere = paneInWindow "@drawer_prev_pane";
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
              shell = nu;
              terminal = "tmux-256color";
              extraConfig = ''
                set-option -g display-time 4000
                set-option -g status-interval 0
                set-option -g detach-on-destroy off
                set-option -g set-titles on
                set-option -g set-titles-string "#S / #W"
                set-option -ga terminal-features ",xterm-ghostty:extkeys:sync:RGB"
                set-option -ga terminal-features "*:hyperlinks"

                set-option -gq allow-passthrough on
                set-option -g extended-keys always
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

                # Pass argv directly, retaining the login environment without an outer shell.
                bind-key o display-popup -w 66% -h 66% -e SHELL=${nu} -E ${nu} -l -c 'exec ($nu.home-dir | path join projects/sesh/target/release/sesh) tui'

                bind-key r source-file ~/.config/tmux/tmux.conf
                bind-key Space switch-client -l
                bind-key Enter {
                  if-shell -F '#{==:#{pane_id},#{@drawer_pane}}' {
                    if-shell -F '#{==:#{window_panes},1}' {
                      if-shell -F '#{W:${previousHere}}' {
                        run-shell -C 'select-window -t #{@drawer_prev_pane} ; select-pane -t #{@drawer_prev_pane}'
                      } {
                        last-window
                      }
                    } {
                      break-pane -d -n drawer
                      if-shell -F '${previousHere}' {
                        run-shell -C 'select-pane -t #{@drawer_prev_pane}'
                      }
                    }
                  } {
                    set-option -F @drawer_prev_pane '#{pane_id}'
                    if-shell -F '${drawerHere}' {
                      run-shell -C 'select-pane -t #{@drawer_pane}'
                    } {
                      if-shell -F '#{window_zoomed_flag}' { resize-pane -Z }
                      if-shell -F '#{W:${drawerHere}}' {
                        run-shell -C 'join-pane -v -l 50% -s #{@drawer_pane} -t "{bottom-left}"'
                      } {
                        # P: uses its second format only for the active pane, not the split target.
                        split-window -v -l 50% -t '{bottom-left}' -c '#{P:,#{pane_current_path}}'
                      }
                      # A split can fail if the bottom-left pane is too short.
                      if-shell -F '#{!=:#{pane_id},#{@drawer_prev_pane}}' {
                        set-option -F @drawer_pane '#{pane_id}'
                        resize-pane -y 50%
                      }
                    }
                  }
                }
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
