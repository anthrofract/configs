{ inputs, ... }:
{
  flake.nixosModules.dux =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      hyprlandTarget = "wayland-session-xdg-autostart@hyprland.desktop.target";
      niriTarget = "wayland-session-xdg-autostart@niri.target";
      dmsPackage = inputs.dux-shell.packages.${pkgs.stdenv.hostPlatform.system}.dms-shell;
      # Delay slightly so the launcher modal finishes closing before the screen is captured
      dmsScreenshot = pkgs.writeShellScript "dms-screenshot-launcher" ''
        ${lib.getExe' pkgs.coreutils "sleep"} 0.2
        exec ${lib.getExe' dmsPackage "dms"} screenshot "$@"
      '';
    in
    {
      imports = [ inputs.dux-calendar.nixosModules.default ];

      programs.dux-shell = {
        enable = true;
        package = dmsPackage;
        systemd.target = hyprlandTarget;
        excludePackages = [ pkgs.matugen ];
        plugins = {
          Calculator.src = inputs.dank-calculator;
          DankKDEConnect = lib.mkIf config.programs.kdeconnect.enable {
            src = "${inputs.dux-plugins}/DankKDEConnect";
          };
        };
      };

      programs.dank-calendar = {
        enable = true;
        systemd.enable = true;
        systemd.target = hyprlandTarget;
      };

      # Both modules accept a single target. Add Niri without changing the packaged units' ordering.
      systemd.user.services.dms.wantedBy = [ niriTarget ];
      systemd.user.services.dcal.wantedBy = [ niriTarget ];

      home-manager.sharedModules = [
        {
          # Its scripts are hardcoded to the user plugin dir, so it can't go in programs.dux-shell.plugins
          xdg.configFile."dms/plugins/dankCalendarAgenda".source = pkgs.applyPatches {
            name = "dms-dankcalendar";
            src = inputs.dms-dankcalendar;
            patches = [
              ./dux/dank-calendar-agenda-hours.patch
              ./dux/dank-calendar-agenda-icon-only.patch
              # Join opens links through `dms open`, which always shows the browser picker
              ./dux/dank-calendar-agenda-xdg-open.patch
            ];
          };

          xdg.desktopEntries.dms-screenshot = {
            name = "Screenshot";
            comment = "Capture a screenshot with Dux";
            icon = "accessories-screenshot-tool";
            exec = "${dmsScreenshot}";
            categories = [ "Utility" ];
            startupNotify = false;
            settings.Keywords = "screenshot;screen shot;capture;snip;screen;region;scroll;annotate;";
            actions = {
              full = {
                name = "Capture Fullscreen";
                exec = "${dmsScreenshot} full";
              };
              window = {
                name = "Capture Focused Window";
                exec = "${dmsScreenshot} window";
              };
              all = {
                name = "Capture All Screens";
                exec = "${dmsScreenshot} all";
              };
              scroll = {
                name = "Capture Scrolling Region";
                exec = "${dmsScreenshot} scroll";
              };
              draw = {
                name = "Capture and Annotate";
                exec = "${dmsScreenshot} draw";
              };
            };
          };
        }
      ];
    };
}
