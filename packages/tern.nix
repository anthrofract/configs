{ lib, ... }:
{
  perSystem =
    { pkgs, system, ... }:
    let
      version = "0.9.60";
      platforms = {
        aarch64-darwin = {
          suffix = "macos-arm64.dmg";
          hash = "sha256-4TIvHGxZD/58Fwy+Hpaf0ETxg0QfqYFg3R1mySnxyrQ=";
        };
        x86_64-linux = {
          suffix = "linux-x86_64.tar.gz";
          hash = "sha256-Jzs1ZJH9xisy/3FwinHS3EpyoiSDLVa58CcD3A0+pVM=";
        };
      };
      platform = platforms.${system};

      darwin = {
        nativeBuildInputs = [ pkgs._7zz ];
        unpackPhase = ''
          runHook preUnpack
          7zz x "$src" Tern/Tern.app
          runHook postUnpack
        '';
        sourceRoot = "Tern";

        # Preserve the bundle's code signature
        dontFixup = true;

        installPhase = ''
          runHook preInstall
          mkdir -p "$out/Applications" "$out/bin"
          cp -R Tern.app "$out/Applications/"
          ln -s "$out/Applications/Tern.app/Contents/MacOS/tern" "$out/bin/tern"
          runHook postInstall
        '';
      };

      linux = {
        nativeBuildInputs = [ pkgs.autoPatchelfHook ];
        buildInputs = [ pkgs.stdenv.cc.cc.lib ];

        # Tern loads these libraries at runtime
        runtimeDependencies = map lib.getLib [
          pkgs.libglvnd
          pkgs.libpulseaudio
          pkgs.libxcb
          pkgs.libxkbcommon
          pkgs.pam
          pkgs.pipewire
          pkgs.vulkan-loader
          pkgs.wayland
          pkgs.webkitgtk_4_1
        ];

        installPhase = ''
          runHook preInstall
          install -Dm755 tern "$out/bin/tern"
          runHook postInstall
        '';

        # Generate Tern's desktop entries and icons after autoPatchelf
        postPhases = [ "registerPhase" ];
        registerPhase = ''
          HOME="$TMPDIR" XDG_DATA_HOME="$out/share" "$out/bin/tern" register
        '';
      };
    in
    {
      packages.tern = pkgs.stdenvNoCC.mkDerivation (
        {
          pname = "tern";
          inherit version;

          src = pkgs.fetchurl {
            url = "https://dl.stencil.so/builds/tern/20261217-102127-ce4a63c/Tern-${version}-${platform.suffix}";
            inherit (platform) hash;
          };

          meta = {
            description = "Tern terminal emulator";
            mainProgram = "tern";
            sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
            platforms = lib.attrNames platforms;
          };
        }
        // (if pkgs.stdenv.hostPlatform.isDarwin then darwin else linux)
      );
    };
}
