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
    {
      environment.systemPackages = [
        latestPkgs.antigravity-cli
        latestPkgs.claude-code
        latestPkgs.codex
        inputs.autolith.packages.${pkgs.stdenv.hostPlatform.system}.default
        latestPkgs.omp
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
      ];
    };
}
