{ inputs, ... }:
{
  flake.commonModules.agents =
    {
      pkgs,
      lib,
      latestPkgs,
      hostName,
      ...
    }:
    let
      # Drops the rule that every reply to a code change must report the checks it ran. Links the
      # built package and rewrites only the bundle, so omp isn't rebuilt.
      omp = pkgs.runCommand "omp-${latestPkgs.omp.version}" { meta.mainProgram = "omp"; } ''
        cp -rs ${latestPkgs.omp}/. $out
        chmod -R u+w $out
        cli=$out/lib/omp/packages/coding-agent/dist/cli.js
        rm $cli
        substitute ${latestPkgs.omp}/lib/omp/packages/coding-agent/dist/cli.js $cli \
          --replace-fail ${lib.escapeShellArg "\n- A reply to a code change MUST name the checks you ran after your last edit, and their results. None? You are not done: run them, then reply."} ""
        rm $out/bin/omp
        substitute ${latestPkgs.omp}/bin/omp $out/bin/omp --replace-fail ${latestPkgs.omp} $out
        chmod +x $out/bin/omp
      '';
    in
    {
      environment.systemPackages = [
        latestPkgs.antigravity-cli
        latestPkgs.claude-code
        latestPkgs.codex
        inputs.autolith.packages.${pkgs.stdenv.hostPlatform.system}.default
        omp
      ];

      home-manager.sharedModules = [
        {
          home.file.".omp/agent/agents/reviewer-secondary.md".source =
            pkgs.runCommand "reviewer-secondary.md" { }
              ''
                substitute \
                  ${latestPkgs.omp.src}/packages/coding-agent/src/prompts/agents/reviewer.md \
                  "$out" \
                  --replace-fail 'name: reviewer' 'name: reviewer-secondary' \
                  --replace-fail 'model: "@slow"' 'model: openai-codex/gpt-6.2-astra:high'
              '';
          home.file.".omp/agent/SYSTEM_TEMPLATE.md".source = pkgs.runCommand "omp-system-template.md" { } ''
            substitute ${latestPkgs.omp.src}/packages/coding-agent/src/prompts/system/system-prompt.md "$out" \
              --replace-fail '⁂ Runtime' ${lib.escapeShellArg "⁂ Runtime\n# Host\nHostname: ${hostName}"}
          '';
          home.file.".omp/agent/skills/socratic-tutor".source =
            "${inputs.janestreet-agent-skills}/socratic-tutor";
        }
        (
          { config, ... }:
          lib.mkIf (config.programs ? rex && config.programs.rex.enable) {
            home.file.".omp/agent/skills/rex/SKILL.md".source = pkgs.runCommand "omp-rex-skill" { } ''
              export HOME="$TMPDIR"
              rex=${config.programs.rex.package}/bin/rex
              # Keep the header of Rex's installed skill, but replace its stub body with the full guide
              $rex --autostart=false skill setup --agent pi > /dev/null
              sed -n '1,/^---$/p' "$HOME/.agents/skills/rex/SKILL.md" > "$out"
              $rex --autostart=false skill show >> "$out"
            '';
          }
        )
      ];
    };
}
