{ self, inputs, ... }:
{
  flake.commonModules.agents =
    { pkgs, latestPkgs, ... }:
    {
      imports = [ self.commonModules.omp ];

      environment.systemPackages = [
        latestPkgs.antigravity-cli
        latestPkgs.claude-code
        latestPkgs.codex
        inputs.autolith.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];
    };

  flake.commonModules.omp =
    {
      pkgs,
      lib,
      hostName,
      ...
    }:
    {
      imports = [ inputs.omp.nixosModules.default ];

      programs.omp = {
        enable = true;
        # Drops the rule that every reply to a code change must report the checks it ran
        package = inputs.omp.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs {
          postPatch = ''
            substituteInPlace packages/coding-agent/src/prompts/system/project-prompt.md \
              --replace-fail ${lib.escapeShellArg "\n- A reply to a code change MUST name the checks you ran after your last edit, and their results. None? You are not done: run them, then reply."} ""
          '';
        };
      };

      home-manager.sharedModules = [
        (
          let
            mkReviewer =
              name: model:
              pkgs.runCommand "${name}.md" { } ''
                substitute \
                  ${inputs.omp}/packages/coding-agent/src/prompts/agents/reviewer.md \
                  "$out" \
                  --replace-fail 'name: reviewer' 'name: ${name}' \
                  --replace-fail 'model: "@slow"' 'model: ${model}'
              '';
          in
          {
            home.file.".omp/agent/agents/reviewer-secondary.md".source =
              mkReviewer "reviewer-secondary" "anthropic/claude-fable-5-2:high";
            home.file.".omp/agent/agents/reviewer-tertiary.md".source =
              mkReviewer "reviewer-tertiary" "google-ai-ultra/gemini-4-neon:high";
            home.file.".omp/agent/SYSTEM_TEMPLATE.md".source = pkgs.runCommand "omp-system-template.md" { } ''
              substitute ${inputs.omp}/packages/coding-agent/src/prompts/system/system-prompt.md "$out" \
                --replace-fail '⁂ Runtime' ${lib.escapeShellArg "⁂ Runtime\n# Host\nHostname: ${hostName}"}
            '';
            home.file.".omp/agent/skills/socratic-tutor".source =
              "${inputs.janestreet-agent-skills}/socratic-tutor";
          }
        )
        # Commented out for now since we don't use Rex
        # (
        #   { config, ... }:
        #   lib.mkIf (config.programs ? rex && config.programs.rex.enable) {
        #     home.file.".omp/agent/skills/rex/SKILL.md".source = pkgs.runCommand "omp-rex-skill" { } ''
        #       export HOME="$TMPDIR"
        #       rex=${config.programs.rex.package}/bin/rex
        #       # Keep the header of Rex's installed skill, but replace its stub body with the full guide
        #       $rex --autostart=false skill setup --agent pi > /dev/null
        #       sed -n '1,/^---$/p' "$HOME/.agents/skills/rex/SKILL.md" > "$out"
        #       $rex --autostart=false skill show >> "$out"
        #     '';
        #   }
        # )
      ];
    };
}
