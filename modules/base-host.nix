{ self, ... }:
{
  flake.nixosModules.base-host =
    { ... }:
    {
      imports = [
        self.commonModules.cli
        self.commonModules.env
        self.commonModules.home-dirs
        self.commonModules.home-symlinks
        self.commonModules.latest-pkgs
        self.commonModules.vcs
        self.nixosModules.agenix
        self.nixosModules.base-settings
        self.nixosModules.docker
        self.nixosModules.home-manager
        self.nixosModules.nix-settings
        self.nixosModules.pki
        self.nixosModules.rex-server
        self.nixosModules.ssh
        self.nixosModules.syncthing
        self.nixosModules.tailscale
        self.nixosModules.user
      ];
    };
}
