{ lib, ... }:
{
  perSystem =
    { pkgs, system, ... }:
    let
      version = "1.0.1";
      platforms = {
        aarch64-darwin = {
          suffix = "macos-arm64.dmg";
          hash = "sha256-NJRyPiUbo5OqH5PDf58fC0Sxp8SHnZmr4Y6jXsICKo4=";
        };
        x86_64-linux = {
          suffix = "linux-x86_64.tar.gz";
          hash = "sha256-qfRVenGzHYBBJRl0kqe/fIhLm3tZ7EF+lfrjcYFf23E=";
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
            url = "https://dl.stencil.so/builds/tern/20261220-234644-5803524/Tern-${version}-${platform.suffix}";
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
