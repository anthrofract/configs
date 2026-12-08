{ ... }:
{
  flake.nixosModules.base-settings =
    { pkgs, ... }:
    {
      boot.loader.efi.canTouchEfiVariables = true;
      boot.loader.systemd-boot.enable = true;

      services.dbus.implementation = "broker";
      services.fwupd.enable = true;

      # Select internationalisation properties.
      i18n.defaultLocale = "en_US.UTF-8";
      i18n.extraLocaleSettings = {
        LC_ADDRESS = "en_US.UTF-8";
        LC_IDENTIFICATION = "en_US.UTF-8";
        LC_MEASUREMENT = "en_US.UTF-8";
        LC_MONETARY = "en_US.UTF-8";
        LC_NAME = "en_US.UTF-8";
        LC_NUMERIC = "en_US.UTF-8";
        LC_PAPER = "en_US.UTF-8";
        LC_TELEPHONE = "en_US.UTF-8";
        LC_TIME = "en_US.UTF-8";
      };

      # Networking
      networking.networkmanager.enable = true;
      # Keeps the router from registering our hostnames in its LAN DNS, where they shadow the Tailscale names
      networking.networkmanager.settings.connection = {
        "ipv4.dhcp-send-hostname" = false;
        "ipv6.dhcp-send-hostname" = false;
      };
      services.resolved.enable = true;
      services.resolved.settings.Resolve.DNSOverTLS = "opportunistic";

      environment.shells = [
        pkgs.bash
        pkgs.nushell
      ];

      security.sudo-rs = {
        enable = true;
        extraConfig = ''
          Defaults env_keep += "EDITOR PATH"
          Defaults timestamp_timeout=480
        '';
      };

      documentation.nixos.enable = false;
      documentation.doc.enable = false;
      documentation.info.enable = false;

      environment.defaultPackages = [ ];
      programs.nano.enable = false;
    };
}
