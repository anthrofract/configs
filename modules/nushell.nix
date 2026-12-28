{ ... }:
{
  flake.commonModules.nushell =
    { lib, pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.nushell ];

      environment.etc."nu-with-config/nu".source =
        let
          configHome = if pkgs.stdenv.hostPlatform.isDarwin then "Library/Application Support" else ".config";
        in
        pkgs.writeShellScript "nu-with-config" ''
          exec ${lib.getExe pkgs.nushell} --config "''${XDG_CONFIG_HOME:-$HOME/${configHome}}/nushell/config.nu" "$@"
        '';

      home-manager.sharedModules = [
        (
          { lib, pkgs, ... }:
          {
            programs.nushell = {
              enable = true;
              loadSessionVariables = true;

              settings = {
                show_banner = false;
                buffer_editor = "nvim";
                history = {
                  file_format = "sqlite";
                  max_size = 10000;
                  sync_on_enter = true;
                  isolation = true;
                };
              };

              environmentVariables = {
                CARAPACE_BRIDGES = "zsh,fish,bash,inshellisense";

                TRANSIENT_PROMPT_COMMAND = lib.hm.nushell.mkNushellInline ''
                  {||
                    let dir = if $env.PWD == $nu.home-dir {
                      '~'
                    } else if ($env.PWD | str starts-with $"($nu.home-dir)/") {
                      $env.PWD | str replace $nu.home-dir '~'
                    } else {
                      $env.PWD
                    }
                    let time = date now | format date '%I:%M%P '
                    let ms = $env.CMD_DURATION_MS | into int
                    let duration = if $ms > 1000 { $" ($ms // 1000)s" } else { "" }
                    let path_color = if (is-admin) { ansi red_bold } else { ansi blue }

                    $"(ansi dark_gray)($time)($path_color)($dir)(ansi yellow)($duration) ❯ "
                  }
                '';
              };

              extraConfig = ''
                $env.config.menus ++= [{
                  name: completion_menu
                  only_buffer_difference: false
                  marker: ""
                  type: {
                    layout: ide
                    border: false
                    correct_cursor_pos: true
                    max_completion_height: 25
                  }
                  style: {
                    text: white
                    selected_text: green_reverse
                    description_text: yellow
                    match_text: { attr: u }
                    selected_match_text: { attr: ur }
                  }
                }]

                def --wrapped bat-pager [...args] {
                  with-env { BAT_PAGER: 'less -R' } {
                    bat --number --paging=always ...$args
                  }
                }

                def --wrapped just-make [...args] {
                  if ("Justfile" | path exists) {
                    just ...$args
                  } else {
                    make ...$args
                  }
                }

                def --wrapped la [...args] {
                  let paths = if ($args | is-empty) { ["."] } else { $args | each {|arg| $arg | path expand } }
                  ls --all ...$paths | sort-by type name
                }

                def --wrapped lad [...args] {
                  let paths = if ($args | is-empty) { ["."] } else { $args | each {|arg| $arg | path expand } }
                  ls --all --du --long --threads ...$paths | sort-by type name
                }

                def --wrapped lade [...args] {
                  lad ...$args | sort-by type name | explore
                }

                def copy-last-command [] {
                  history | last 2 | get 0.command | c
                }

                def jbr [] {
                  jj log -r "heads(::@ & bookmarks())" --no-graph -T 'bookmarks.map(|b| b.name())'
                }

                def --env jj-cd-default-workspace [] {
                  cd (jj workspace root --name default --ignore-working-copy | str trim)
                }

                def jj-init [] {
                  jj git init --colocate
                  jj bookmark create master
                }

                def jj-fetch-new-trunk [] { jj git fetch; jj new 'trunk()' }

                def tmux-dev-layout [] {
                  if ($env.TMUX? | is-empty) {
                    print "Error: You must be inside a tmux session to run this."
                    return
                  }

                  let right_pane = (tmux split-window -h -c $env.PWD -P -F '#{pane_id}' | str trim)
                  tmux send-keys -t $right_pane "omp --continue" Enter
                  nvim -c 'lua require("majjit").open()'
                }
              '';

              shellAliases = {
                cat = "bat --plain --paging=never";
                clc = "copy-last-command";
                dw = "jj-cd-default-workspace";
                ff = "fastfetch";
                ghb = "gh browse";
                ghpr = "gh pr view (jbr)";
                ghprn = "gh pr new --head (jbr)";
                ghprnd = "gh pr new --draft --head (jbr)";
                jclone = "jj git clone --colocate";
                jnM = "jj-fetch-new-trunk";
                kp = "unlock-keepass --detach ~/keepass/main.kdbx";
                less = "bat-pager";
                lt = "lsd --color always -A --date relative --group-directories-first --tree";
                lt2 = "lsd --color always -A --date relative --group-directories-first --tree --depth 2";
                lt3 = "lsd --color always -A --date relative --group-directories-first --tree --depth 3";
                m = "just-make";
                mj = "nvim -c SeshWorkspaces";
                ns = "nix-shell --command nu";
                p = "omp";
                sha = "hash sha256";
                t = "tmux-dev-layout";
                v = "nvim";
                x = "hx";
              };
            };

            programs.carapace.enable = true;
            programs.starship.enable = true;
            programs.zoxide.enable = true;

            home.sessionPath = [
              "$HOME/.local/bin"
              "$HOME/bin"
              "$HOME/.cargo/bin"
              "$HOME/.npm-global/bin"
            ]
            ++ lib.optional pkgs.stdenv.hostPlatform.isDarwin "/opt/homebrew/bin";

            home.sessionVariables = {
              PAGER = "bat --plain";
              LESS = "--mouse --wheel-lines=1";
            };

            home.file.".zshrc" = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
              text = ''
                SHELL=${lib.getExe pkgs.nushell} exec ${lib.getExe pkgs.nushell} --login
              '';
            };
          }
        )
      ];
    };
}
