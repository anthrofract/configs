{ self, ... }:
{
  flake.nixosModules.niri =
    {
      config,
      hostName,
      lib,
      pkgs,
      ...
    }:
    let
      uwsm = lib.getExe config.programs.uwsm.package;
    in
    {
      imports = [
        self.commonModules.configs-repo
        self.nixosModules.dux
        self.nixosModules.nvg
      ];

      options.niri.startupApps = lib.mkOption {
        type = lib.types.nonEmptyListOf lib.types.str;
        description = "Desktop entries or commands to launch through UWSM at Niri login, using systemd ExecStart syntax.";
      };

      config = {
        # Register only the UWSM session. niri --session overwrites XDG_CURRENT_DESKTOP,
        # which changes the password store selected by Chromium and Electron.
        programs.uwsm = {
          enable = true;
          waylandCompositors.niri = {
            prettyName = "Niri";
            binPath = "/run/current-system/sw/bin/niri";
          };
        };
        environment.systemPackages = [
          # Re-enable AC monitor power-off once a Niri release fixes niri-wm/niri#3295:
          # home/.config/dms/settings.json acPostLockMonitorTimeout = 1800,
          # hosts/valhalla/dms.json acMonitorTimeout = 43200, hosts/asgard/dms.json acMonitorTimeout = 10800
          pkgs.niri
          pkgs.xwayland-satellite
          pkgs.jq
        ];

        services.gnome.gnome-keyring.enable = false;
        xdg.portal = {
          enable = true;
          extraPortals = [ pkgs.xdg-desktop-portal-gnome ];
          config.niri = {
            default = "kde";
            "org.freedesktop.impl.portal.Secret" = "kwallet";
            "org.freedesktop.impl.portal.ScreenCast" = "gnome";
            "org.freedesktop.impl.portal.Screenshot" = "gnome";
            "org.freedesktop.impl.portal.RemoteDesktop" = "gnome";
          };
        };

        # The helper silently exits without PAM_KWALLET5_LOGIN. Run it after UWSM
        # exports the login and Wayland environment, before portals request the wallet.
        systemd.user.services.plasma-kwallet-pam = {
          overrideStrategy = "asDropin";
          enableDefaultPath = false;
          after = [ "wayland-session-waitenv.service" ];
          before = [ "wayland-session@niri.target" ];
        };

        systemd.user.services.niri-startup = {
          description = "Start Niri workspace applications";
          wantedBy = [ "wayland-session-xdg-autostart@niri.target" ];
          partOf = [ "graphical-session.target" ];
          wants = [ "plasma-kwallet-pam.service" ];
          after = [
            "graphical-session.target"
            "plasma-kwallet-pam.service"
            "dms.service"
          ];
          enableDefaultPath = false;
          restartIfChanged = false;
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            ExecStart = map (app: "${uwsm} app -t service -- ${app}") config.niri.startupApps;
          };
        };

        home-manager.sharedModules = [
          (
            { config, ... }:
            {
              xdg.configFile."uwsm/env-niri".text = ''
                export XDG_CURRENT_DESKTOP=niri:KDE
                export KDE_SESSION_VERSION=6
                export XDG_MENU_PREFIX=plasma-
                export SDL_VIDEO_MINIMIZE_ON_FOCUS_LOSS=0
                export UWSM_WAIT_VARNAMES="''${UWSM_WAIT_VARNAMES:+$UWSM_WAIT_VARNAMES }NIRI_SOCKET"
              '';
              xdg.configFile."niri/host.kdl".source =
                config.lib.file.mkOutOfStoreSymlink "${config.configsRepo}/hosts/${hostName}/niri.kdl";
            }
          )
        ];
      };
    };
}
