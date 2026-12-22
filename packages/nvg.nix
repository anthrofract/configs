{ lib, self, ... }:
{
  perSystem =
    { pkgs, system, ... }:
    lib.optionalAttrs (system == "x86_64-linux") {
      packages.nvg = pkgs.stdenvNoCC.mkDerivation (finalAttrs: {
        pname = "nvg";
        version = "1.1.3";

        src = pkgs.fetchFromGitHub {
          owner = "heppu";
          repo = "nvg";
          tag = "v${finalAttrs.version}";
          hash = "sha256-bkqRwW2uql2w5hfvY+rclFhmO7ECy1qfgwl5hcroOas=";
        };

        nativeBuildInputs = [ pkgs.zig_0_15 ];

        meta = {
          description = "Directional focus across windows, tmux panes and Neovim splits";
          homepage = "https://github.com/heppu/nvg";
          license = lib.licenses.mit;
          mainProgram = "nvg";
          platforms = [ system ];
        };
      });
    };

  flake.nixosModules.nvg =
    { pkgs, ... }:
    {
      environment.systemPackages = [ self.packages.${pkgs.stdenv.hostPlatform.system}.nvg ];

      # Match Home Manager's tmux socket directory when nvg runs outside a shell
      home-manager.sharedModules = [
        {
          xdg.configFile."uwsm/env".text = ''
            export TMUX_TMPDIR="$XDG_RUNTIME_DIR"
          '';
        }
      ];
    };
}
