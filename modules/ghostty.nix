{ ... }:
{
  flake.commonModules.ghostty =
    { pkgs, latestPkgs, ... }:
    let
      inherit (pkgs.stdenv.hostPlatform) isDarwin;
      ghosttyPackage = if isDarwin then latestPkgs.ghostty-bin else latestPkgs.ghostty;
      cursorGlow = builtins.toFile "cursor-glow.glsl" ''
        // Ghostty defaults to native blending on macOS and linear-corrected on Linux
        const bool nativeBlending = ${pkgs.lib.boolToString isDarwin};

        vec3 srgbToLinear(vec3 color) {
            return mix(color / 12.92, pow((color + 0.055) / 1.055, vec3(2.4)),
                       step(vec3(0.04045), color));
        }

        vec3 linearToSrgb(vec3 color) {
            return mix(color * 12.92, 1.055 * pow(color, vec3(1.0 / 2.4)) - 0.055,
                       step(vec3(0.0031308), color));
        }

        vec2 center(vec4 cursor) {
            return cursor.xy + cursor.zw * vec2(0.5, -0.5);
        }

        void mainImage(out vec4 fragColor, in vec2 fragCoord) {
            fragColor = texture(iChannel0, fragCoord / iResolution.xy);
            float age = (iTime - iTimeCursorChange) / 0.3;
            if (iFocus == 0 || iCursorVisible == 0 || iPreviousCursor.w == 0.0 || age >= 1.0) {
                return;
            }

            vec2 origin = center(iCurrentCursor);
            vec2 previous = center(iPreviousCursor);
            vec2 size = max(iCurrentCursor.zw, iPreviousCursor.zw);
            float cell = max(size.x, size.y);
            if (abs(origin.y - previous.y) <= 2.0 * size.y &&
                abs(iCurrentCursor.x - iPreviousCursor.x) <= 2.0 * cell) {
                return;
            }

            vec2 offset = abs(fragCoord - origin) - iCurrentCursor.zw * 0.5;
            float dist = length(max(offset, 0.0));
            if (dist == 0.0) {
                return;
            }

            // Give pane switches the same glow as a word jump
            float travel = min(distance(origin, previous), 4.0 * cell);
            float fade = smoothstep(0.0, dist, travel * pow(1.0 - age, 3.0));
            float scale = iResolution.y * 0.001;
            float glow = smoothstep(0.0, dist + scale, 2.0 * scale);
            float weight = fade * glow;
            float coverage = weight * (2.0 - glow);
            if (coverage < 0.5 / 255.0) {
                return;
            }

            // Rex writes premultiplied linear values to an 8-bit overlay tagged as sRGB
            vec3 color = srgbToLinear(iCurrentCursorColor.rgb);
            vec3 edge = srgbToLinear(iCurrentCursorColor.rgb * 0.6);
            vec3 halo = weight * (color + (1.0 - glow) * edge);
            vec4 overlay = roundEven(vec4(halo, coverage) * 255.0) / 255.0;

            vec3 base = nativeBlending ? fragColor.rgb : linearToSrgb(fragColor.rgb);
            vec3 result = overlay.rgb + (1.0 - overlay.a) * base;
            fragColor.rgb = nativeBlending ? result : srgbToLinear(result);
        }
      '';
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
                custom-shader = cursorGlow;
                font-family = "JetBrains Mono NL";
                font-size = lib.mkDefault 12;
                font-style-bold = "ExtraBold";
                font-style-bold-italic = "ExtraBold Italic";
                initial-command = lib.mkDefault "${pkgs.nushell}/bin/nu -il -c 'if (tmux has-session | complete).exit_code == 0 { tmux attach } else { sesh open configs }'";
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
