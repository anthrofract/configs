{ config, lib, ... }:
let
  id = config.secrets.identities.personal;
  devices = config.machines |> lib.filterAttrs (_: machine: machine.syncthing.id != null);
  devicesSharing =
    folder:
    devices |> lib.filterAttrs (_: machine: lib.elem folder machine.syncthing.folders) |> lib.attrNames;
in
{
  flake.nixosModules.syncthing =
    { ... }:
    {
      # Syncthing
      services.syncthing = {
        enable = true;
        overrideDevices = true;
        overrideFolders = true;
        user = id.userName;
        dataDir = "/home/${id.userName}";
        configDir = "/home/${id.userName}/.config/syncthing";
        openDefaultPorts = true;
        settings = {
          devices = devices |> lib.mapAttrs (_: machine: { inherit (machine.syncthing) id addresses; });
          folders = {
            "notes" = {
              path = "/home/${id.userName}/notes";
              devices = devicesSharing "notes";
              versioning = {
                type = "staggered";
                params = {
                  cleanInterval = "3600"; # 1 hour
                  maxAge = "31536000"; # 365 days
                };
              };
            };
            "pictures" = {
              path = "/home/${id.userName}/Pictures";
              devices = devicesSharing "pictures";
              versioning = {
                type = "trashcan";
                params = {
                  cleanoutDays = "30";
                };
              };
            };
            "keepass" = {
              path = "/home/${id.userName}/keepass";
              devices = devicesSharing "keepass";
              versioning = {
                type = "staggered";
                params = {
                  cleanInterval = "3600"; # 1 hour
                  maxAge = "31536000"; # 365 days
                };
              };
            };
            "emulation" = {
              path = "/home/${id.userName}/Emulation";
              devices = devicesSharing "emulation";
              type = "sendreceive";
              versioning = {
                type = "staggered";
                params = {
                  cleanInterval = "3600"; # 1 hour
                  maxAge = "2592000"; # 30 days
                };
              };
            };
          };
        };
      };

      home-manager.sharedModules = [
        (
          { pkgs, ... }:
          {
            services.syncthing.tray = {
              enable = true;
              # nixpkgs has the wrong hash for qtutilities' Qt Quick Controls patch.
              # Remove this override once our nixpkgs pin includes NixOS/nixpkgs#603194 or drops the patch.
              package =
                let
                  qtutilities = pkgs.kdePackages.qtutilities.overrideAttrs {
                    patches = [
                      (pkgs.fetchpatch {
                        name = "fix-quick-controls-style-module-name.patch";
                        url = "https://github.com/Martchus/qtutilities/commit/4ab34adf6d8ab95cce2c49bf4ee3478eb9981fae.diff";
                        hash = "sha256-Sk1ecwlQ69jtEO1rU3oUD9qK2YQ/rPCKzpUg7iROrsk=";
                      })
                    ];
                  };
                in
                pkgs.syncthingtray-minimal.override {
                  syncthingtray = pkgs.syncthingtray.override {
                    kdePackages = pkgs.kdePackages // {
                      inherit qtutilities;
                      qtforkawesome = pkgs.kdePackages.qtforkawesome.override { inherit qtutilities; };
                    };
                  };
                };
            };
          }
        )
      ];
    };
}
