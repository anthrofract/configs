{ config, ... }:
let
  userName = config.secrets.identities.personal.userName;
in
{
  flake.nixosModules.gui-system =
    { config, pkgs, ... }:
    {
      # Booting
      boot = {
        consoleLogLevel = 3;
        plymouth = {
          enable = true;
          theme = "breeze";
          logo = "${pkgs.nixos-icons}/share/icons/hicolor/128x128/apps/nix-snowflake.png";
        };
        kernelParams = [
          "quiet"
          "splash"
          "boot.shell_on_fail"
          "udev.log_priority=3"
          "rd.systemd.show_status=auto"
        ];
      };

      services.displayManager.plasma-login-manager.enable = true;
      # nixpkgs bakes PreselectedSession=plasma.desktop into the greeter's defaults, which beats the
      # remembered last session. Only /etc/plasmalogin.conf outranks it; .conf.d files don't
      environment.etc."plasmalogin.conf".text = ''
        [Greeter]
        PreselectedSession=
      '';

      # Log in automatically
      services.displayManager = {
        defaultSession = "hyprland-uwsm";
        autoLogin = {
          enable = true;
          user = userName;
        };
      };
      # Unlock KDE Wallet with the LUKS passphrase
      security.pam.services.plasmalogin-autologin.rules.auth = {
        systemd-loadkey = {
          control = "optional";
          modulePath = "${config.systemd.package}/lib/security/pam_systemd_loadkey.so";
          order = 10300;
        };
        kwallet = {
          control = "optional";
          modulePath = config.security.pam.services.login.rules.auth.kwallet.modulePath;
          order = 10400;
        };
      };
      systemd.services.plasmalogin.serviceConfig.KeyringMode = "inherit";

      # Wayland tooling
      environment.systemPackages = [
        pkgs.wayland-utils
        pkgs.wl-clipboard-rs
      ];

      # Kmscon
      services.kmscon = {
        enable = true;
        config = {
          "font-name" = "JetBrains Mono NL";
          "font-dpi" = 192;
        };
      };

      # Enable OpenGL
      hardware.graphics = {
        enable = true;
        enable32Bit = true;
      };

      # Enable CUPS to print documents.
      services.printing.enable = true;

      # Enable sound with pipewire.
      services.pulseaudio.enable = false;
      security.rtkit.enable = true;
      services.pipewire = {
        enable = true;
        alsa.enable = true;
        alsa.support32Bit = true;
        pulse.enable = true;
      };

      # Bluetooth support
      hardware.bluetooth.enable = true;
      hardware.bluetooth.powerOnBoot = true;

      programs.appimage.enable = true;
    };
}
