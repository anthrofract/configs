{ ... }:
{
  flake.commonModules.ghostty =
    { pkgs, latestPkgs, ... }:
    let
      ghosttyPackage =
        if pkgs.stdenv.hostPlatform.isDarwin then latestPkgs.ghostty-bin else latestPkgs.ghostty;
    in
    {
      environment.systemPackages = [ ghosttyPackage.terminfo ];

      home-manager.sharedModules = [
        (
          { lib, ... }:
          {
            programs.ghostty = {
              enable = true;
              package = ghosttyPackage;
              enableNushellIntegration = true;
              settings = {
                confirm-close-surface = false;
                cursor-color = "#ffffff";
                # custom-shader = "${./ghostty/cursor-smear.glsl}";
                font-family = "JetBrains Mono NL";
                font-size = lib.mkDefault 13;
                font-style-bold = "ExtraBold";
                font-style-bold-italic = "ExtraBold Italic";
                initial-command = lib.mkDefault "${pkgs.nushell}/bin/nu -il -c \"~/projects/sesh/default/target/release/sesh open configs\"";
                maximize = true;
                mouse-scroll-multiplier = 1;
                quit-after-last-window-closed = true;
                theme = "Dimidium";
                window-padding-balance = false;
                window-padding-color = "extend-always";
                window-padding-x = 2;
                window-padding-y = "2,0";
                keybind = [
                  "super+-=decrease_font_size:1"
                  "super+==increase_font_size:1"
                  "super+c=copy_to_clipboard"
                  "super+v=paste_from_clipboard"
                  ''super+left=text:\x08''
                  ''super+down=text:\x0a''
                  ''super+up=text:\x0b''
                  ''super+right=text:\x0c''
                  ''super+\=text:\x1c''
                  ''super+s=text:\x1bS''
                ];
              };
            };
          }
        )
      ];
    };
}
