{ self, config, ... }:
let
  gpgPublicKey = config.secrets.gpgPublicKey;
in
{
  flake.commonModules.encryption =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        pkgs.age-plugin-openpgp-card
        pkgs.gnupg
        pkgs.openpgp-card-tools
        pkgs.opensc
        pkgs.rage
        pkgs.sequoia-chameleon-gnupg
        pkgs.sequoia-sop
        pkgs.sequoia-sq
        pkgs.sequoia-sqv
        pkgs.yubikey-manager
      ];

      home-manager.sharedModules = [
        (
          {
            config,
            lib,
            pkgs,
            ...
          }:
          let
            pubkeyFile = "${config.xdg.dataHome}/gpg-pubkey.asc";
            gpg = lib.getExe config.programs.gpg.package;
            sq = lib.getExe pkgs.sequoia-sq;
          in
          {
            xdg.dataFile."gpg-pubkey.asc".text = gpgPublicKey;

            programs.gpg = {
              enable = true;
              publicKeys = [
                {
                  text = gpgPublicKey;
                  trust = "ultimate";
                }
              ];
            };

            home.activation.importSequoiaCert = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
              run ${sq} --batch --quiet cert import "${pubkeyFile}" >/dev/null
              fpr=$(${gpg} --show-keys --with-colons "${pubkeyFile}" | grep -m1 '^fpr:' | cut -d: -f10)
              run ${sq} --batch --quiet pki link add --cert "$fpr" --all
            '';
          }
        )
      ];
    };

  flake.nixosModules.encryption =
    { pkgs, ... }:
    {
      imports = [ self.commonModules.encryption ];

      environment.systemPackages = [ pkgs.ccid ];

      services.pcscd.enable = true;
      programs.gnupg.agent = {
        enable = true;
        enableSSHSupport = true;
      };
      environment.etc."gnupg/scdaemon.conf".text = ''
        disable-ccid
      '';
    };
}
