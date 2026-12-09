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
                # custom-shader = "${./ghostty/cursor-smear.glsl}";
                font-family = "JetBrains Mono NL";
                font-size = lib.mkDefault 13;
                font-style-bold = "ExtraBold";
                font-style-bold-italic = "ExtraBold Italic";
                initial-command = lib.mkDefault "${pkgs.nushell}/bin/nu -il -c \"~/projects/sesh/default/target/release/sesh open configs\"";
                maximize = true;
                mouse-scroll-multiplier = 1;
                quit-after-last-window-closed = true;
                theme = "GruvboxDarkHardCVD";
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
              # GruvboxDarkHard with brighter reds and green, yellow, and cyan separated for red-green colorblindness
              themes.GruvboxDarkHardCVD = {
                background = "#161616";
                foreground = "#ebdbb2";
                cursor-color = "#ebdbb2";
                cursor-text = "#161616";
                selection-background = "#665c54";
                selection-foreground = "#ebdbb2";
                palette = [
                  "0=#161616"
                  "1=#cf4a40"
                  "2=#75a255"
                  "3=#f1b63e"
                  "4=#458588"
                  "5=#b16286"
                  "6=#44b6b9"
                  "7=#a89984"
                  "8=#928374"
                  "9=#ff643b"
                  "10=#a1be6c"
                  "11=#ffd25b"
                  "12=#83a598"
                  "13=#d3869b"
                  "14=#60d3d6"
                  "15=#ebdbb2"
                ];
              };
            };
          }
        )
      ];
    };
}
