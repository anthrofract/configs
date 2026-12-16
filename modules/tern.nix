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
              config.home.file.".config/tern/settings.json".source;
          }
        )
      ];
    };
}
