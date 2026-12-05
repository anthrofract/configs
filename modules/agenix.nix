{ inputs, ... }:
{
  flake.nixosModules.agenix.imports = [ inputs.agenix.nixosModules.default ];
  flake.darwinModules.agenix.imports = [ inputs.agenix.darwinModules.default ];
}
