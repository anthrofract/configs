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
        "Workspace.paneDensity" = "compact";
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
        "Workspace.terminalStartupCommand" = "/run/current-system/sw/bin/nu --login";
        "Workspace.toolbarBehavior" = "alwaysShow";
        "Workspace.usesPaneGlass" = true;
        "rex.developer-mode-enabled" = false;
        "rex.server.automatic-restart-enabled" = true;
        "rex.server.block-plugin-reload-enabled" = false;
        "rex.server.run-mode" = "bundled";
        "rex.server.web-client-origin-patterns" = [ "https://rex.superlogical.com" ];
      };
    };

  flake.nixosModules.rex-server = {
    home-manager.sharedModules = [
      inputs.rex.homeManagerModules.default
      { services.rex.enable = true; }
    ];
  };
}
