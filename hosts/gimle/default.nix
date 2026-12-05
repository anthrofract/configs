{
  config,
  inputs,
  self,
  ...
}:
let
  userName = config.secrets.identities.personal.userName;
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
        self.nixosModules.home-manager
        self.nixosModules.hyprland
        self.nixosModules.plasma
        self.nixosModules.fonts
        self.nixosModules.xremap
        self.nixosModules.encryption
        self.commonModules.latest-pkgs
        self.commonModules.ghostty
        self.commonModules.cli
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
      isoImage.configurationName = "Hyprland";
      isoImage.edition = "gimle";
      system.disableInstallerTools = true;

      # Desktop and input
      services.displayManager = {
        plasma-login-manager.enable = true;
        defaultSession = "hyprland-uwsm";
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
          programs.ghostty.settings.initial-command = "${pkgs.nushell}/bin/nu -il -c \"tms ~/scratch\"";
          programs.plasma.kscreenlocker = {
            autoLock = false;
            lockOnResume = false;
            passwordRequired = false;
          };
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
          home.file = {
            "bin/c".source = ../../home/bin/c;
            "bin/gen-seed".source = ../../home/bin/gen-seed;
            "bin/tms".source = ../../home/bin/tms;
            ".config/helix".source = ../../home/.config/helix;
            ".config/hypr" = {
              source = ../../home/.config/hypr;
              recursive = true;
            };
            ".config/uwsm".source = ../../home/.config/uwsm;
            ".config/dms/settings.json".source = ../../home/.config/dms/settings.json;
            ".config/dms/plugin_settings.json".source = ../../home/.config/dms/plugin_settings.json;
            # The live user has no password, so a lock screen could never be unlocked
            ".config/dms/config.d/gimle.json".text = builtins.toJSON { lockBeforeSuspend = false; };
            ".config/starship.toml".source = ../../home/.config/starship.toml;
          };
          home.activation.mkDirs = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
            mkdir -p ${config.home.homeDirectory}/scratch
          '';
        };
    };
}
