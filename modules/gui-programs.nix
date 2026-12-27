{ self, ... }:
{
  flake.nixosModules.gui-programs =
    { ... }:
    {
      imports = [
        self.commonModules.ghostty
        self.nixosModules.emacs
        self.nixosModules.handy
        self.nixosModules.helium
        self.nixosModules.keepassxc
        self.nixosModules.rex-rune
        self.nixosModules.tern
      ];

      # Zoom
      programs.zoom-us.enable = true;

      # Registers kpmcore's root helper and polkit action
      programs.partition-manager.enable = true;

      home-manager.sharedModules = [
        (
          { pkgs, latestPkgs, ... }:
          {
            home.packages = [
              # Re-enable once upstream fixes the libtextcodec_rust RustFFI.h build failure (NixOS/nixpkgs#584562)
              # latestPkgs.ladybird
              latestPkgs.slack
              latestPkgs.sparrow
              pkgs.chromium
              pkgs.discord
              pkgs.google-chrome
              pkgs.fastmail-desktop
              pkgs.font-manager
              pkgs.haruna
              pkgs.kdePackages.ark
              pkgs.kdePackages.discover
              pkgs.kdePackages.dolphin
              pkgs.kdePackages.filelight
              pkgs.kdePackages.gwenview
              pkgs.kdePackages.isoimagewriter
              pkgs.kdePackages.kate
              pkgs.kdePackages.kcharselect
              pkgs.kdePackages.kclock
              pkgs.kdePackages.kcolorchooser
              pkgs.kdePackages.kolourpaint
              pkgs.kdePackages.ksystemlog
              pkgs.kdePackages.okular
              pkgs.kdePackages.spectacle
              pkgs.libreoffice-qt
              pkgs.obsidian
              pkgs.qalculate-qt
              pkgs.signal-desktop
              pkgs.spotify
              pkgs.timg
              pkgs.tor-browser
              pkgs.transmission_4-qt
              pkgs.vscodium-fhs
              pkgs.wezterm
            ];

            systemd.user.services.tailscale-systray = {
              Unit = {
                Description = "Tailscale systray";
                PartOf = [ "graphical-session.target" ];
                After = [ "graphical-session.target" ];
              };
              Service = {
                ExecStart = "${pkgs.tailscale}/bin/tailscale systray";
                Restart = "on-failure";
              };
              Install.WantedBy = [ "graphical-session.target" ];
            };
          }
        )
      ];
    };
}
