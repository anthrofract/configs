{
  self,
  config,
  inputs,
  ...
}:
let
  ids = config.secrets.identities;
in
{
  config.flake.darwinModules.darwin =
    { pkgs, latestPkgs, ... }:
    {
      imports = [
        inputs.home-manager.darwinModules.home-manager
        self.commonModules.cli
        self.commonModules.development
        self.commonModules.encryption
        self.commonModules.env
        self.commonModules.flake-inputs
        self.commonModules.ghostty
        self.commonModules.home-dirs
        self.commonModules.home-symlinks
        self.commonModules.latest-pkgs
        self.commonModules.pki
        self.commonModules.vcs
        self.commonModules.vcs-work
        self.darwinModules.agenix
        self.darwinModules.handy
        self.darwinModules.helium
        self.darwinModules.keepassxc
        self.darwinModules.nix-settings
        self.darwinModules.rex
        self.darwinModules.ssh
        self.darwinModules.tailscale
      ];

      nix.enable = false; # For determinate nix
      nixpkgs.hostPlatform = "aarch64-darwin";

      environment.systemPackages = [
        pkgs.google-chrome
        pkgs.meetingbar
        pkgs.obsidian
        pkgs.raycast
        pkgs.spotify
        pkgs.tart
        self.packages.${pkgs.stdenv.hostPlatform.system}.tern
      ];

      environment.variables = {
        LANG = "en_US.UTF-8";
        LC_CTYPE = "en_US.UTF-8";
      };

      homebrew = {
        enable = true;
        onActivation = {
          autoUpdate = true;
          cleanup = "zap";
          upgrade = true;
          extraFlags = [ "--force-cleanup" ];
        };
        casks = [
          "docker-desktop"
          "karabiner-elements"
          "signal"
          "slack"
          "syncthing-app"
        ];
      };

      security.pam.services.sudo_local = {
        touchIdAuth = true;
        reattach = true;
      };

      security.sudo.extraConfig = "Defaults timestamp_timeout=480";

      system.defaults.CustomUserPreferences."com.apple.AdLib".allowIdentifierForAdvertising = false;
      system.defaults.CustomUserPreferences."com.apple.desktopservices" = {
        DSDontWriteNetworkStores = true;
        DSDontWriteUSBStores = true;
      };
      system.defaults.LaunchServices.LSQuarantine = false;
      system.defaults.NSGlobalDomain.ApplePressAndHoldEnabled = false;
      system.defaults.NSGlobalDomain.AppleShowScrollBars = "Always";
      system.defaults.NSGlobalDomain.NSAutomaticDashSubstitutionEnabled = false;
      system.defaults.NSGlobalDomain.NSAutomaticQuoteSubstitutionEnabled = false;
      system.defaults.NSGlobalDomain.NSAutomaticSpellingCorrectionEnabled = false;
      system.defaults.NSGlobalDomain.NSAutomaticWindowAnimationsEnabled = false;
      system.defaults.NSGlobalDomain.NSDocumentSaveNewDocumentsToCloud = false;
      system.defaults.NSGlobalDomain.NSNavPanelExpandedStateForSaveMode = true;
      system.defaults.NSGlobalDomain.NSWindowShouldDragOnGesture = true;
      system.defaults.WindowManager.EnableStandardClickToShowDesktop = false;
      system.defaults.controlcenter.Bluetooth = true;
      system.defaults.controlcenter.Sound = true;
      system.defaults.dock.autohide = true;
      system.defaults.dock.expose-group-apps = true;
      system.defaults.dock.mru-spaces = false;
      system.defaults.dock.orientation = "right";
      system.defaults.dock.show-recents = false;
      system.defaults.finder.AppleShowAllExtensions = true;
      system.defaults.finder.AppleShowAllFiles = true;
      system.defaults.finder.FXEnableExtensionChangeWarning = false;
      system.defaults.finder.FXRemoveOldTrashItems = true;
      system.defaults.finder._FXShowPosixPathInTitle = true;
      system.defaults.finder._FXSortFoldersFirst = true;
      system.defaults.screencapture.disable-shadow = true;
      system.defaults.spaces.spans-displays = true;
      system.keyboard.enableKeyMapping = true;
      system.keyboard.remapCapsLockToEscape = true;

      launchd.daemons.limit-maxfiles = {
        serviceConfig = {
          Label = "limit.maxfiles";
          ProgramArguments = [
            "/bin/launchctl"
            "limit"
            "maxfiles"
            "524288"
            "524288"
          ];
          RunAtLoad = true;
        };
      };

      system.primaryUser = ids.personal.userName;
      users.users.${ids.personal.userName} = {
        home = "/Users/${ids.personal.userName}";
        openssh.authorizedKeys.keys = config.secrets.authorizedKeys;
      };

      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        extraSpecialArgs = { inherit inputs; };
        users.${ids.personal.userName} = { };
        sharedModules = [
          {
            home.username = ids.personal.userName;
            home.homeDirectory = "/Users/${ids.personal.userName}";
            programs.home-manager.enable = true;
            programs.ghostty.settings.font-size = 15;
            programs.zellij.settings.terminal.font_size = 15;
          }
        ];
      };
    };
}
