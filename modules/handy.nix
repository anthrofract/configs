{
  flake.nixosModules.handy = {
    home-manager.sharedModules = [
      (
        { pkgs, ... }:
        let
          # Handy skips wtype for its paste keys when the session looks like KDE, which the
          # Hyprland session does, and falls back to dotool, which takes ~0.7s per paste.
          # Under Plasma, wtype fails and Handy still falls back to dotool.
          handy = pkgs.symlinkJoin {
            name = "handy";
            paths = [ pkgs.handy ];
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
}
