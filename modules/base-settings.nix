{ self, ... }:
{
  flake.nixosModules.base-settings =
    { pkgs, ... }:
    {
      imports = [ self.nixosModules.kernel ];

      boot.loader.efi.canTouchEfiVariables = true;
      boot.loader.systemd-boot = {
        enable = true;
        editor = false;
      };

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

  flake.nixosModules.kernel = {
    boot.kernelParams = [
      "randomize_kstack_offset=on"
      "vsyscall=none"
      "slab_nomerge"
      "page_alloc.shuffle=1"
    ];

    boot.kernel.sysctl = {
      "kernel.kptr_restrict" = 2;
      "kernel.dmesg_restrict" = 1;

      "kernel.unprivileged_bpf_disabled" = 1;
      "net.core.bpf_jit_harden" = 2;

      "kernel.perf_event_paranoid" = 3;

      "fs.protected_fifos" = 2;
      "fs.protected_regular" = 2;
      "fs.suid_dumpable" = 0;

      "kernel.yama.ptrace_scope" = 1;
    };

    boot.blacklistedKernelModules = [
      # Obscure network protocols
      "af_802154"
      "appletalk"
      "atm"
      "ax25"
      "can"
      "dccp"
      "decnet"
      "econet"
      "ipx"
      "n-hdlc"
      "netrom"
      "p8022"
      "p8023"
      "psnap"
      "rds"
      "rose"
      "sctp"
      "tipc"
      "x25"

      # Legacy or rare filesystems and test drivers
      "adfs"
      "affs"
      "befs"
      "bfs"
      "cramfs"
      "efs"
      "erofs"
      "exofs"
      "f2fs"
      "freevxfs"
      "gfs2"
      "hfs"
      "hfsplus"
      "hpfs"
      "jffs2"
      "jfs"
      "ksmbd"
      "minix"
      "nilfs2"
      "omfs"
      "qnx4"
      "qnx6"
      "sysv"
      "vivid"

      # FireWire DMA attack surface
      "firewire-core"
    ];
  };
}
