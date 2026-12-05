{ inputs, ... }:
{
  # Agenix decrypts with the host's SSH host key by default; secrets/agenix-rules.nix lists the recipients
  flake.nixosModules.agenix.imports = [ inputs.agenix.nixosModules.default ];
  flake.darwinModules.agenix.imports = [ inputs.agenix.darwinModules.default ];
}
