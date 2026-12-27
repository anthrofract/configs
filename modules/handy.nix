{ self, inputs, ... }:
{
  flake.nixosModules.handy = {
    home-manager.sharedModules = [
      (
        { pkgs, ... }:
        let
          # Handy skips wtype for its paste keys when the session looks like KDE, which the
          # Hyprland session does, and falls back to dotool, which takes ~0.7s per paste.
          # Under Plasma, wtype fails and Handy still falls back to dotool.
          # Handy doesn't benefit from CUDA, so use stock nixpkgs (without cudaSupport) to get cached onnxruntime and handy builds
          handyPkg = inputs.nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system}.handy;

          handy = pkgs.symlinkJoin {
            name = "handy";
            paths = [ handyPkg ];
            nativeBuildInputs = [ pkgs.makeWrapper ];
            postBuild = ''
              wrapProgram "$out/bin/handy" \
                --set XDG_CURRENT_DESKTOP Hyprland \
                --unset KDE_SESSION_VERSION
            '';
          };
        in
        {
          home.packages = [ handy ];

          systemd.user.services.handy = {
            Unit = {
              Description = "Handy speech to text";
              PartOf = [ "graphical-session.target" ];
              # Wait for the tray host so the icon registers
              After = [
                "graphical-session.target"
                "tray.target"
              ];
            };
            Service = {
              ExecStart = "${handy}/bin/handy --start-hidden";
              Restart = "on-failure";
            };
            Install.WantedBy = [ "graphical-session.target" ];
          };
        }
      )
    ];
  };

  flake.darwinModules.handy =
    { pkgs, ... }:
    {
      imports = [ self.commonModules.configs-repo ];

      environment.systemPackages = [
        (
          (pkgs.handy.override {
            # microsoft-gsl tests fail with -Werror on newer clang (NixOS/nixpkgs#607742)
            onnxruntime = pkgs.onnxruntime.override {
              microsoft-gsl = pkgs.microsoft-gsl.overrideAttrs { doCheck = false; };
            };
          }).overrideAttrs
          (old: {
            # This test reads the host's mute state using osascript
            checkFlags = old.checkFlags ++ [
              "--skip=managers::audio::tests::coreaudio_mute_reads_the_same_switch_as_applescript"
            ];
          })
        )
      ];

      home-manager.sharedModules = [
        (
          { config, ... }:
          {
            home.file."Library/Application Support/com.pais.handy/settings_store.json".source =
              config.lib.file.mkOutOfStoreSymlink "${config.configsRepo}/home/.local/share/com.pais.handy/settings_store.json";
          }
        )
      ];
    };
}
