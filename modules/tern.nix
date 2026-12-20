{ self, ... }:
{
  flake.nixosModules.tern = {
    home-manager.sharedModules = [
      (
        { pkgs, ... }:
        {
          home.packages = [ self.packages.${pkgs.stdenv.hostPlatform.system}.tern ];
        }
      )
    ];
  };

  flake.darwinModules.tern =
    { pkgs, ... }:
    {
      imports = [ self.commonModules.home-symlinks ];

      environment.systemPackages = [ self.packages.${pkgs.stdenv.hostPlatform.system}.tern ];

      home-manager.sharedModules = [
        (
          { config, ... }:
          {
            home.file."Library/Application Support/Tern/settings.json".source =
              config.lib.file.mkOutOfStoreSymlink "${config.configsRepo}/modules/tern/settings-macos.json";
            home.file."Library/Application Support/Tern/plugins/sesh".source =
              config.lib.file.mkOutOfStoreSymlink "${config.configsRepo}/home/.config/tern/plugins/sesh";
          }
        )
      ];
    };
}
