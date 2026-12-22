{ config, inputs, ... }:
let
  ids = config.secrets.identities;
in
{
  flake.commonModules.vcs =
    { pkgs, ... }:
    let
      workspaceSync = pkgs.writers.writeNu "jj-workspace-sync" ''
        $env.PATH = ($env.PATH | prepend ["${pkgs.jujutsu}/bin" "${pkgs.watchman}/bin"])
        ${builtins.readFile ./jj-workspace-sync.nu}
      '';
    in
    {
      environment.systemPackages = [
        pkgs.git
        inputs.majjit.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];

      home-manager.sharedModules = [
        (
          { lib, ... }:
          {
            home.activation.jjWorkspaceSync = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
              run ${workspaceSync}
            '';
          }
        )
        {
          # The private keys live in KeePassXC; ssh matches these public keys against its agent
          home.file.".ssh/${ids.personal.sshKey}.pub".text = ids.personal.sshPublicKey;

          # One SSH alias per GitHub identity, so each identity gets its own shared connection
          programs.ssh.settings = {
            github-personal = {
              HostName = "github.com";
              IdentityFile = "~/.ssh/${ids.personal.sshKey}.pub";
              IdentitiesOnly = "yes";
            };
          };

          # Git
          programs.git = {
            enable = true;
            settings = {
              user = {
                name = ids.personal.name;
                email = ids.personal.email;
              };
              github.user = ids.personal.githubUser;
              push.autoSetupRemote = true;
              pull.rebase = true;
            };
            includes = [ { contents.url."git@github-personal:".insteadOf = "git@github.com:"; } ];
            ignores = [
              ".direnv"
              "AGENTS-GI.md"
              "PLAN.md"
            ];
            signing.format = null;
          };

          # Jj
          programs.jujutsu = {
            enable = true;
            ediff = false;
            settings = {
              user = {
                name = ids.personal.name;
                email = ids.personal.email;
              };
              ui = {
                default-command = "log";
                diff-formatter = [
                  "difft"
                  "--color=always"
                  "$left"
                  "$right"
                ];
              };
              # Git's default `log --graph` colors
              colors = {
                "graph line0" = "red";
                "graph line1" = "green";
                "graph line2" = "yellow";
                "graph line3" = "blue";
                "graph line4" = "magenta";
                "graph line5" = "cyan";
                "graph line6" = {
                  fg = "red";
                  bold = true;
                };
                "graph line7" = {
                  fg = "green";
                  bold = true;
                };
                "graph line8" = {
                  fg = "yellow";
                  bold = true;
                };
                "graph line9" = {
                  fg = "blue";
                  bold = true;
                };
                "graph line10" = {
                  fg = "magenta";
                  bold = true;
                };
                "graph line11" = {
                  fg = "cyan";
                  bold = true;
                };
              };
              snapshot.auto-update-stale = true;
              # Watchman tells jj what changed instead of jj scanning, and snapshots the working
              # copy whenever files change, so tools watching jj operations (Emacs) see edits live
              fsmonitor = {
                backend = "watchman";
                watchman.register-snapshot-trigger = true;
              };
              templates = {
                log_node = ''
                  coalesce(
                    if(!self, label("elided", "~")),
                    label(
                      separate(" ",
                        if(current_working_copy, "working_copy"),
                        if(immutable, "immutable"),
                        if(conflict, "conflict"),
                      ),
                      coalesce(
                        if(current_working_copy, "@"),
                        if(root, "┴"),
                        if(immutable, "●"),
                        if(conflict, "⊗"),
                        "○",
                      )
                    )
                  )
                '';
                op_log_node = ''if(current_operation, "@", "○")'';
              };
            };
          };
        }
      ];
    };

  # Work identity
  flake.commonModules.vcs-work = {
    home-manager.sharedModules = [
      (
        { config, lib, ... }:
        {
          home.file.".config/git/ignore-work".text = ''
            .direnv
            .envrc
            AGENTS-GI.md
            PLAN.md
          '';

          home.file.".ssh/${ids.work.sshKey}.pub".text = ids.work.sshPublicKey;

          programs.ssh.settings.github-work = {
            HostName = "github.com";
            IdentityFile = "~/.ssh/${ids.work.sshKey}.pub";
            IdentitiesOnly = "yes";
          };

          # Git uses the first of equally long insteadOf matches, so this must precede the personal rewrite
          programs.git.includes = lib.mkBefore [
            {
              condition = "gitdir:${config.home.homeDirectory}/work/";
              contents = {
                user = {
                  name = ids.work.name;
                  email = ids.work.email;
                };
                github.user = ids.work.githubUser;
                url."git@github-work:".insteadOf = "git@github.com:";
                core.excludesFile = "~/.config/git/ignore-work";
              };
            }
          ];

          programs.jujutsu.settings."--scope" = [
            {
              "--when".repositories = [ "~/work" ];
              user = {
                name = ids.work.name;
                email = ids.work.email;
              };
            }
          ];
        }
      )
    ];
  };
}
