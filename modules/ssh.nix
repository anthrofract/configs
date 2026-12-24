{
  config,
  lib,
  self,
  ...
}:
let
  sshHosts = config.machines |> lib.filterAttrs (_: machine: machine.ssh.hostKey != null);
  tailnetName = name: "${name}.${config.secrets.tailnetDomain}";
in
{
  flake.commonModules.ssh-client = {
    programs.ssh.knownHosts =
      sshHosts
      |> lib.mapAttrs (
        name: machine: {
          hostNames = [
            name
            (tailnetName name)
          ];
          publicKey = machine.ssh.hostKey;
        }
      );

    home-manager.sharedModules = [
      {
        programs.ssh = {
          enable = true;
          enableDefaultConfig = false;
          settings."*" = {
            ControlMaster = "auto";
            # %C hashes the resolved HostName, so %n keeps aliases of one host on separate sockets
            ControlPath = "~/.ssh/control-%n-%C";
            ControlPersist = "10m";
            ServerAliveInterval = 15;
          };
        };
      }
      {
        # A bare name can also resolve to the router's LAN record, which bypasses Tailscale SSH
        programs.ssh.settings = sshHosts |> lib.mapAttrs (name: _: { HostName = tailnetName name; });
      }
    ];
  };

  flake.nixosModules.ssh =
    { pkgs, ... }:
    {
      imports = [ self.commonModules.ssh-client ];

      services.openssh = {
        enable = true;
        ports = [ 22 ];
        settings = {
          PasswordAuthentication = false;
          AllowUsers = null;
          X11Forwarding = false;
        };
      };

      programs.mosh.enable = true;

      environment.systemPackages = [
        pkgs.ghostty.terminfo
      ];
    };

  flake.darwinModules.ssh =
    { pkgs, ... }:
    {
      imports = [ self.commonModules.ssh-client ];

      services.openssh.enable = true;

      environment.systemPackages = [ pkgs.mosh ];
    };
}
