{ inputs, lib, ... }:
{
  perSystem =
    { system, ... }:
    lib.optionalAttrs (system == "x86_64-linux") {
      packages.rex-rune = inputs.rex-rune.packages.${system}.default.overrideAttrs (old: {
        # Let sesh switch sessions immediately after Enter
        patches = (old.patches or [ ]) ++ [ ./rex-rune-session-select.patch ];
      });
    };
}
