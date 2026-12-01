{ config, inputs, ... }:
let
  ids = config.secrets.identities;
in
{
  flake.nixosModules.emacs =
    host@{ latestPkgs, ... }:
    {
      # ACP adapters for agent-shell
      environment.systemPackages = [
        latestPkgs.claude-agent-acp
        latestPkgs.codex-acp
      ];

      home-manager.sharedModules = [
        (
          { pkgs, ... }:
          {
            programs.emacs = {
              enable = true;
              package = pkgs.emacs-pgtk;
              # Forge and pr-review read GitHub tokens through auth-source, as USER^forge and
              # USER^emacs-pr-review entries. Write them to a private file in the runtime directory
              # (tmpfs), here so the usernames stay in secrets. Each account maps to its token file;
              # add a personal one here once it has a token.
              extraConfig = ''
                (let ((authinfo (expand-file-name "github-authinfo" (getenv "XDG_RUNTIME_DIR"))))
                  (with-file-modes #o600
                    (with-temp-file authinfo
                      (pcase-dolist (`(,user . ,token-file)
                                     '(("${ids.work.githubUser}" . "${host.config.age.secrets.github-token.path}")))
                        (when (file-readable-p token-file)
                          (let ((token (string-trim (with-temp-buffer
                                                      (insert-file-contents token-file)
                                                      (buffer-string)))))
                            (dolist (package '("forge" "emacs-pr-review"))
                              (insert (format "machine api.github.com login %s^%s password %s\n"
                                              user package token))))))))
                  (add-to-list 'auth-sources authinfo))
              '';
              extraPackages = epkgs: [
                (epkgs.treesit-grammars.with-grammars (grammars: [
                  grammars.tree-sitter-bash
                  grammars.tree-sitter-markdown
                  grammars.tree-sitter-markdown-inline
                  grammars.tree-sitter-nix
                  grammars.tree-sitter-nu
                  grammars.tree-sitter-rust
                ]))
                epkgs.agent-shell
                epkgs.avy
                epkgs.consult
                epkgs.diff-hl
                epkgs.doom-modeline
                epkgs.evil
                epkgs.evil-collection
                epkgs.evil-ghostel
                epkgs.evil-surround
                epkgs.evil-textobj-tree-sitter
                epkgs.forge
                epkgs.ghostel
                epkgs.magit
                epkgs.majutsu
                epkgs.nix-ts-mode
                epkgs.nushell-ts-mode
                epkgs.perspective
                epkgs.pr-review
                # Omarchy's themes, without its desktop integration
                (epkgs.melpaBuild {
                  pname = "omarchy-themes";
                  version = builtins.substring 0 8 inputs.omarchy-el.lastModifiedDate;
                  src = inputs.omarchy-el;
                  files = ''("omarchy-themes.el" ("themes" "themes/*.el"))'';
                  packageRequires = [ epkgs.modus-themes ];
                })
              ];
            };
          }
        )
      ];
    };
}
