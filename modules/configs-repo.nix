{ lib, ... }:
{
  flake.commonModules.configs-repo = {
    home-manager.sharedModules = [
      (
        { config, ... }:
        {
          options.configsRepo = lib.mkOption {
            type = lib.types.str;
            readOnly = true;
            default = "${config.xdg.stateHome}/configs";
            description = "Symlink to the live configs checkout, maintained by `just link`.";
          };
        }
      )
    ];
  };
}
