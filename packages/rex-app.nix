{ inputs, lib, ... }:
{
  perSystem =
    { pkgs, system, ... }:
    lib.optionalAttrs (system == "aarch64-darwin") {
      packages.rex-app = pkgs.stdenvNoCC.mkDerivation (finalAttrs: {
        pname = "rex-app";
        version = "1.0.0";
        build = "2275";

        src = pkgs.fetchurl {
          url = "https://blob.superlogical.com/public/rex-app/stable-arm64/Rex-${finalAttrs.version}-${finalAttrs.build}.dmg";
          hash = "sha256-w0t06YzNvrMYlFU08jy0kzDZpFo+xNfl1x9dsSR5q2I=";
        };

        nativeBuildInputs = [ pkgs._7zz ];
        # The image's /Applications link is absolute, which 7zz refuses to extract without -snld
        unpackPhase = ''
          runHook preUnpack
          7zz x -snld "$src"
          runHook postUnpack
        '';
        sourceRoot = "Rex";

        # Any change to the signed bundle stops macOS from launching it
        dontFixup = true;

        installPhase = ''
          runHook preInstall

          mkdir -p "$out/Applications"
          cp -R Rex.app "$out/Applications/"

          rex="$out/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"
          mkdir -p "$out/bin"
          ln -s "$rex" "$out/bin/rex"
          ln -s "$rex" "$out/bin/rex-open"
          for name in x/xterm-rex 78/xterm-rex r/rex 72/rex; do
            install -Dm644 ${inputs.rex}/xterm-rex.bin "$out/share/terminfo/$name"
          done
          install -Dm644 ${inputs.rex}/50-rex.conf "$out/share/rex/ssh_config.d/50-rex.conf"

          runHook postInstall
        '';

        meta = {
          description = "The multiplexer for all work";
          homepage = "https://superlogical.com/rex";
          sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
          platforms = [ "aarch64-darwin" ];
        };
      });
    };
}
