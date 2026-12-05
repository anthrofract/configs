{ self, config, ... }:
{
  flake.commonModules.keepassxc = {
    age.secrets.keepass-password = {
      file = ../secrets/keepass-password.age;
      owner = config.secrets.identities.personal.userName;
    };

    home-manager.sharedModules = [
      {
        programs.keepassxc = {
          enable = true;
          settings = {
            # Without it, KeePassXC reruns its config migration on every start
            General.ConfigVersion = 2;
            Browser = {
              AlwaysAllowAccess = true;
              Enabled = true;
            };
            GUI = {
              MinimizeOnClose = true;
              ShowTrayIcon = true;
              TrayIconAppearance = "monochrome-light";
            };
            PasswordGenerator.Length = 14;
            Security = {
              ClearClipboardTimeout = 30;
              LockDatabaseIdle = false;
              LockDatabaseScreenLock = false;
            };
            SSHAgent.Enabled = true;
          };
        };
      }
    ];
  };

  flake.nixosModules.keepassxc =
    { pkgs, ... }:
    {
      imports = [
        self.commonModules.keepassxc
        self.nixosModules.ssh-agent
      ];

      # polkitd only reads actions from the system profile; KeePassXC Quick Unlock needs this one
      environment.systemPackages = [
        (pkgs.runCommand "keepassxc-polkit-action" { } ''
          mkdir -p $out/share/polkit-1/actions
          ln -s ${pkgs.keepassxc}/share/polkit-1/actions/*.policy $out/share/polkit-1/actions/
        '')
      ];
    };

  flake.darwinModules.keepassxc = {
    imports = [
      self.commonModules.keepassxc
      self.darwinModules.ssh-agent
    ];

    # Touch ID unlock needs the Keychain entitlements only the official signed build has
    homebrew.casks = [ "keepassxc" ];
    home-manager.sharedModules = [ { programs.keepassxc.package = null; } ];
  };
}
