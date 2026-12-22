{
  config,
  inputs,
  self,
  ...
}:
let
  id = config.secrets.identities.personal;
  userName = id.userName;
in
{
  machines.gimle.nixos =
    {
      config,
      lib,
      modulesPath,
      pkgs,
      ...
    }:
    let
      blockedModules = [
        "cfg80211"
        "bluetooth"
        "snd"
        "soundcore"
        "pcspkr"
        "wwan"
        "usbnet"
        "catc"
        "cdc_phonet"
        "hso"
        "ipheth"
        "kaweth"
        "lan78xx"
        "pegasus"
        "r8152"
        "rtl8150"
        "thunderbolt_net"
        "firewire_net"
      ];
    in
    {
      imports = [
        "${modulesPath}/profiles/minimal.nix"
        "${modulesPath}/installer/cd-dvd/iso-image.nix"
        self.commonModules.cli
        self.commonModules.ghostty
        self.commonModules.latest-pkgs
        self.nixosModules.encryption
        self.nixosModules.fonts
        self.nixosModules.home-manager
        self.nixosModules.hyprland
        self.nixosModules.niri
        self.nixosModules.plasma
        self.nixosModules.rex-rune
        self.nixosModules.rex-server
        self.nixosModules.xremap
      ];

      nixpkgs.hostPlatform = "x86_64-linux";
      system.stateVersion = "26.11";
      time.timeZone = "UTC";
      nix.channel.enable = false;

      # Disable networking
      networking = {
        useDHCP = false;
        dhcpcd.enable = false;
        networkmanager.enable = false;
        wireless.enable = false;
        wireless.iwd.enable = false;
        useNetworkd = true;
        enableIPv6 = false;
        nftables = {
          enable = true;
          tables.gimle-offline = {
            family = "inet";
            content = ''
              chain output {
                type filter hook output priority filter; policy drop;
                oifname "lo" accept
              }
            '';
          };
        };
      };
      systemd.network = {
        wait-online.enable = false;
        networks."10-always-down" = {
          matchConfig.Type = "!loopback";
          linkConfig.ActivationPolicy = "always-down";
          networkConfig = {
            DHCP = "no";
            LinkLocalAddressing = "no";
            IPv6AcceptRA = false;
          };
        };
      };
      services.resolved.enable = false;
      services.geoclue2.enable = false;
      services.fwupd.enable = false;
      boot.initrd.network.enable = false;
      boot.initrd.systemd.network.enable = false;
      boot.kernelParams = [
        "ipv6.disable=1"
        "module_blacklist=${lib.concatStringsSep "," blockedModules}"
      ];
      system.checks = [
        (pkgs.runCommand "gimle-blocked-modules" { } ''
          for module in ${toString blockedModules}; do
            grep --quiet --extended-regexp "/''${module//_/[_-]}\.ko[^:]*:" \
              ${config.system.modulesTree}/lib/modules/${config.boot.kernelPackages.kernel.modDirVersion}/modules.dep \
              || { echo "$module is not a loadable kernel module" >&2; exit 1; }
          done
          touch $out
        '')
      ];

      # Disable Bluetooth
      hardware.bluetooth.enable = false;

      # Disable audio
      hardware.alsa.enable = false;
      services.pipewire.enable = false;
      services.pulseaudio.enable = false;

      # Live image and portable hardware support
      hardware.enableAllHardware = true;

      isoImage.makeBiosBootable = true;
      isoImage.makeEfiBootable = true;
      isoImage.makeUsbBootable = true;
      isoImage.appendToMenuLabel = " Gimle Live";
      isoImage.configurationName = "Niri";
      isoImage.edition = "gimle";
      system.disableInstallerTools = true;

      # Desktop and input
      niri.startupApps = [ "com.mitchellh.ghostty.desktop" ];
      services.displayManager = {
        plasma-login-manager.enable = true;
        defaultSession = "niri-uwsm";
        autoLogin = {
          enable = true;
          user = userName;
        };
      };
      # Plasma gets its own boot menu entry
      specialisation.plasma.configuration = {
        isoImage.configurationName = lib.mkForce "Plasma";
        services.displayManager.defaultSession = lib.mkForce "plasma";
      };
      environment.systemPackages = [
        inputs.bip39gen.packages.${pkgs.stdenv.hostPlatform.system}.default
        pkgs.wl-clipboard-rs
        pkgs.keepassxc
        pkgs.sparrow
      ];

      # Live user
      users.users.${userName} = {
        isNormalUser = true;
        initialHashedPassword = id.initialHashedPassword;
        extraGroups = [ "wheel" ];
        shell = pkgs.nushell;
      };
      environment.shells = [ pkgs.nushell ];
      services.getty.autologinUser = userName;

      # Home files
      home-manager.users.${userName} =
        { config, lib, ... }:
        {
          programs.nixvim.plugins.lsp.enable = lib.mkForce false;
          programs.plasma.taskbarLaunchers = [
            "applications:com.mitchellh.ghostty.desktop"
            "applications:org.keepassxc.KeePassXC.desktop"
            "applications:org.kde.dolphin.desktop"
          ];

          home.username = userName;
          home.homeDirectory = "/home/${userName}";
          home.stateVersion = "26.11";
          home.preferXdgDirectories = true;
          xdg.userDirs = {
            enable = true;
            createDirectories = true;
            projects = "${config.home.homeDirectory}/scratch";
          };
          # No repo on the live system, so ship a copy instead of the live link
          xdg.configFile."hypr/host.lua".source = lib.mkForce ./hypr.lua;
          xdg.configFile."niri/host.kdl".source = lib.mkForce ./niri.kdl;
          home.file = {
            "bin/c".source = ../../home/bin/c;
            "bin/gen-seed".source = ../../home/bin/gen-seed;
            "bin/tms".source = ../../home/bin/tms;
            ".config/helix".source = ../../home/.config/helix;
            ".config/niri/config.kdl".source = ../../home/.config/niri/config.kdl;
            ".config/hypr" = {
              source = ../../home/.config/hypr;
              recursive = true;
            };
            ".config/dms/settings.json".source = ../../home/.config/dms/settings.json;
            ".config/dms/plugin_settings.json".source = ../../home/.config/dms/plugin_settings.json;
            ".config/rex/init.lua".source = ../../home/.config/rex/init.lua;
            ".config/rex-rune/shortcuts.json".source = ../../home/.config/rex-rune/shortcuts.json;
            ".config/starship.toml".source = ../../home/.config/starship.toml;
            ".config/zellij/config.kdl".source = ../../home/.config/zellij/config.kdl;
          };
          home.activation.mkDirs = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
            mkdir -p ${config.home.homeDirectory}/scratch
          '';
        };
    };
}
