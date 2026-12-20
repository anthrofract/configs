{ inputs, self, ... }:
{
  flake.commonModules.cli =
    { pkgs, ... }:
    {
      imports = [
        self.commonModules.neovim
        self.commonModules.nushell
        self.commonModules.tmux
      ];

      environment.systemPackages = [
        pkgs.bc
        pkgs.btop
        pkgs.difftastic
        pkgs.fastfetch
        pkgs.fd
        pkgs.gnumake
        pkgs.inetutils
        pkgs.jc
        pkgs.jq
        pkgs.just
        pkgs.lazyjournal
        pkgs.less
        pkgs.lsd
        pkgs.lsof
        pkgs.moreutils
        pkgs.openssl
        pkgs.ouch
        pkgs.pv
        pkgs.rclone
        pkgs.ripgrep
        pkgs.sd
        pkgs.tokei
        pkgs.tree-sitter
        pkgs.unzip
        pkgs.usbutils
        pkgs.uutils-coreutils-noprefix
        pkgs.watchman
        pkgs.wget
        pkgs.wireguard-tools
        inputs.sesh.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];

      home-manager.sharedModules = [
        (
          { ... }:
          {
            programs.bat = {
              enable = true;
              config.theme = "ansi";
            };

            programs.helix.enable = true;
            programs.zellij.enable = true;

            programs.fzf = {
              enable = true;
              enableNushellIntegration = false;
              defaultOptions = [
                "--pointer='>'"
                "--gutter=' '"
              ];
              colors = {
                "bg+" = "#322d2a";
                "fg+" = "#ebdbb2";
                gutter = "-1";
                hl = "#ffd25b";
                "hl+" = "#ffd25b";
                pointer = "#ffd25b";
              };
            };
          }
        )
      ];
    };
}
