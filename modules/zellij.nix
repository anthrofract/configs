{ ... }:
{
  flake.commonModules.zellij = {
    home-manager.sharedModules = [
      (
        { lib, ... }:
        {
          programs.zellij = {
            enable = true;
            settings.terminal = {
              font = "JetBrains Mono NL";
              font_bold = "JetBrains Mono NL ExtraBold";
              font_bold_italic = "JetBrains Mono NL ExtraBold";
              font_size = lib.mkDefault 13;
              copy_keys = [
                "Ctrl Shift c"
                "Super c"
              ];
              paste_keys = [
                "Ctrl Shift v"
                "Shift Insert"
                "Super v"
              ];
              zoom_in_keys = [
                "Ctrl ="
                "Ctrl +"
                "Ctrl Shift +"
                "Super ="
              ];
              zoom_out_keys = [
                "Ctrl -"
                "Ctrl Shift _"
                "Super -"
              ];
              # GruvboxDarkHardCVD
              theme = {
                foreground = "#ebdbb2";
                background = "#161616";
                cursor = "#ebdbb2";
                black = "#161616";
                red = "#cf4a40";
                green = "#75a255";
                yellow = "#f1b63e";
                blue = "#458588";
                magenta = "#b16286";
                cyan = "#44b6b9";
                white = "#a89984";
                bright_black = "#928374";
                bright_red = "#ff643b";
                bright_green = "#a1be6c";
                bright_yellow = "#ffd25b";
                bright_blue = "#83a598";
                bright_magenta = "#d3869b";
                bright_cyan = "#60d3d6";
                bright_white = "#ebdbb2";
              };
            };
          };
        }
      )
    ];
  };
}
