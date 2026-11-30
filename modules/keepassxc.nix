{
  flake.nixosModules.keepassxc =
    { pkgs, ... }:
    {
      # polkitd only reads actions from the system profile; KeePassXC Quick Unlock needs this one
      environment.systemPackages = [
        (pkgs.runCommand "keepassxc-polkit-action" { } ''
          mkdir -p $out/share/polkit-1/actions
          ln -s ${pkgs.keepassxc}/share/polkit-1/actions/*.policy $out/share/polkit-1/actions/
        '')
      ];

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
            };
          };
        }
      ];
    };
}
