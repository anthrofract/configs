{ inputs, self, ... }:
{
  flake.darwinModules.rex =
    { pkgs, ... }:
    {
      home-manager.sharedModules = [
        inputs.rex.homeManagerModules.default
        {
          programs.rex = {
            enable = true;
            package = self.packages.${pkgs.stdenv.hostPlatform.system}.rex-app;
          };
        }
      ];

      system.defaults.CustomUserPreferences."com.superlogical.rex" = {
        "Workspace.activePaneBorderColor" = "terminalForeground";
        "Workspace.activePaneBorderOpacity" = 0.2;
        "Workspace.activePaneBorderTransition" = "off";
        "Workspace.activityGrouping" = "priority";
        "Workspace.animationStyle" = "snappy";
        "Workspace.cursorShader" = "blazeNoTrail";
        "Workspace.cursorShadersEnabled" = true;
        "Workspace.focusFollowsMouse" = true;
        "Workspace.inactivePaneContentOpacity" = 0.9;
        "Workspace.inactivePaneSurfaceOpacity" = 0.9;
        "Workspace.interfaceStyle" = "useTheme";
        "Workspace.lightThemeID" = "merino-light";
        "Workspace.paneDensity" = "comfortable";
        "Workspace.paneHeaderVisibility" = "onHover";
        "Workspace.prefersSampledPaneRim" = true;
        "Workspace.shellIconTheme" = "default";
        "Workspace.showsActivePaneBorder" = true;
        "Workspace.showsPaneHeaders" = false;
        "Workspace.sidebarPosition" = "left";
        "Workspace.sidebarShowsActivity" = false;
        "Workspace.sidebarSwipe" = "swipe";
        "Workspace.sshAgentChoice" = "system";
        "Workspace.tabBarEdge" = "top";
        "Workspace.tabIconColorMode" = "always";
        "Workspace.tabIconCount" = 3;
        "Workspace.tabIconTintMode" = "off";
        "Workspace.tabStyle" = "horizontal";
        "Workspace.tabsFillAvailableSpace" = false;
        "Workspace.terminalCopyOnSelect" = true;
        "Workspace.terminalCursorBlinkIntervalMilliseconds" = 500;
        "Workspace.terminalCursorBlinkUsesCustomInterval" = false;
        "Workspace.terminalCursorStyle" = "block";
        "Workspace.terminalFontName" = "JetBrains Mono NL";
        "Workspace.terminalFontPointSize" = 15.0;
        "Workspace.terminalSelectionRoundedCorners" = true;
        "Workspace.terminalSmoothScrolling" = true;
        "Workspace.terminalStartupCommand" = "nu --login";
        "Workspace.toolbarBehavior" = "alwaysShow";
        "Workspace.usesPaneGlass" = true;
        "rex.developer-mode-enabled" = false;
        "rex.server.automatic-restart-enabled" = true;
        "rex.server.block-plugin-reload-enabled" = false;
        "rex.server.run-mode" = "bundled";
        "rex.server.web-client-origin-patterns" = [ "https://rex.superlogical.com" ];
      };
    };

  flake.nixosModules.rex-rune =
    { pkgs, ... }:
    let
      mergeSettings = pkgs.writers.writeNu "merge-rune-settings" ''
        let settings = {
          chrome_theme: "ghostty:GruvboxDarkHardCVD"
          dark_chrome_theme: "ghostty:GruvboxDarkHardCVD"
          terminal_theme: "follow_chrome"
          font_family: "JetBrains Mono NL"
          font_size: 12
          font_size_unit: "pt"
          ui_scale: 1.1
          vertical_tabs: true
          pane_header: "on_hover"
          interface: {
            focus_follows_mouse: true
            highlight_active_pane: true
            tab_icon_color: "always"
            tab_icon_count: 3
          }
          terminal: {
            copy_on_selection: true
            cursor_blink: "normal"
            selection_rounded: true
          }
        }

        let current = if ("workspace.json" | path exists) {
          open --raw workspace.json | from json --strict
        } else { {} }

        let tmp = mktemp --tmpdir-path . --suffix .json
        $current | merge deep $settings | save --force $tmp
        mv --force $tmp workspace.json
      '';
    in
    {
      environment.systemPackages = [
        self.packages.${pkgs.stdenv.hostPlatform.system}.rex-rune
      ];

      home-manager.sharedModules = [
        (
          { config, lib, ... }:
          {
            home.activation.mergeRuneSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
              (
                run cd "${config.xdg.configHome}/rex-rune"
                run ${lib.getExe' pkgs.util-linux "flock"} workspace.json.lock ${mergeSettings}
              )
            '';
          }
        )
      ];
    };

  flake.nixosModules.rex-server = {
    home-manager.sharedModules = [
      inputs.rex.homeManagerModules.default
      { services.rex.enable = true; }
    ];
  };
}
