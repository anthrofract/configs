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
              # Dimidium with a white cursor
              theme = {
                foreground = "#bab7b6";
                background = "#141414";
                cursor = "#ffffff";
                black = "#000000";
                red = "#cf494c";
                green = "#60b442";
                yellow = "#db9c11";
                blue = "#0575d8";
                magenta = "#af5ed2";
                cyan = "#1db6bb";
                white = "#bab7b6";
                bright_black = "#817e7e";
                bright_red = "#ff643b";
                bright_green = "#37e57b";
                bright_yellow = "#fccd1a";
                bright_blue = "#688dfd";
                bright_magenta = "#ed6fe9";
                bright_cyan = "#32e0fb";
                bright_white = "#dee3e4";
              };
            };
          };
        }
      )
    ];
  };
}
