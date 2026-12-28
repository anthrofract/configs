{ self, lib, ... }:
let
  muxSocketRel = ".ssh/ssh-agent-mux.sock";
  muxSocket = "~/${muxSocketRel}";

  # gpg-agent serves the YubiKey but can't remove keys, so KeePassXC loads its keys into the
  # agent in $SSH_AUTH_SOCK, and ssh-agent-mux offers both to ssh
  muxFor =
    pkgs:
    pkgs.writeShellScript "ssh-agent-mux" ''
      ${lib.getExe' pkgs.coreutils "rm"} -f "$HOME/${muxSocketRel}"
      exec ${lib.getExe pkgs.ssh-agent-mux} --listen "$HOME/${muxSocketRel}" \
        "$(${lib.getExe' pkgs.gnupg "gpgconf"} --list-dirs agent-ssh-socket)" "$SSH_AUTH_SOCK"
    '';
in
{
  flake.commonModules.ssh-agent = {
    home-manager.sharedModules = [
      { programs.ssh.settings."*".IdentityAgent = muxSocket; }
    ];
  };

  flake.nixosModules.ssh-agent = {
    imports = [ self.commonModules.ssh-agent ];

    # Runs before gpg-agent's fallback so login shells and uwsm don't point KeePassXC at gpg-agent
    environment.extraInit = lib.mkBefore ''
      if [ -z "$SSH_AUTH_SOCK" ]; then
        export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/ssh-agent"
      fi
    '';

    home-manager.sharedModules = [
      (
        { pkgs, ... }:
        {
          services.ssh-agent.enable = true;

          systemd.user.services.ssh-agent-mux = {
            Unit.After = [ "set-SSH_AUTH_SOCK.service" ];
            Service = {
              ExecStart = muxFor pkgs;
              Restart = "on-failure";
              RestartSec = 1;
            };
            Install.WantedBy = [ "default.target" ];
          };
        }
      )
    ];
  };

  # macOS already gives every app an agent in $SSH_AUTH_SOCK
  flake.darwinModules.ssh-agent = {
    imports = [ self.commonModules.ssh-agent ];

    home-manager.sharedModules = [
      (
        { pkgs, ... }:
        {
          launchd.agents.ssh-agent-mux = {
            enable = true;
            config = {
              Program = muxFor pkgs;
              KeepAlive = true;
            };
          };
        }
      )
    ];
  };
}
