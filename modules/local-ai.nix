{ config, ... }:
let
  userName = config.secrets.identities.personal.userName;
  modelsDir = "/home/${userName}/models";
  modelDir = "${modelsDir}/qwen4-35b-a3b-heretic-v3";
  model = "qwen4-heretic-v3";
  port = 9931;
in
{
  flake.nixosModules.local-ai =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      services.llama-cpp = {
        enable = true;
        settings = {
          inherit port;
          cors-origins = "localhost";
          offline = true;
          no-ui = true;
          models-max = 1;
          models-preset = pkgs.writeText "local-ai.ini" ''
            version = 1

            [${model}]
            model = ${modelDir}/Qwen4-35B-A3B-Uncensored-Heretic-v3-UD-IQ4_XS-00001-of-00002.gguf
            load-on-startup = false
            sleep-idle-seconds = 300
            ctx-size = 262144
            parallel = 1
            fit-target = 2048
            load-mode = mmap
            lazy-mode = on
            flash-attn = on
            cache-type-k = q8_0
            cache-type-v = q8_0
            cache-prompt = true
            spec-type = draft-mtp
            spec-draft-n-max = 2
            jinja = true
            temp = 1.0
            top-p = 0.95
            top-k = 20
            min-p = 0
          '';
        };
      };

      systemd.services.llama-cpp.serviceConfig = {
        ProtectHome = lib.mkForce "tmpfs";
        BindReadOnlyPaths = [ modelDir ];
        IPAddressDeny = "any";
        IPAddressAllow = "localhost";
      };

      services.comfyui = {
        enable = true;
        dataDir = "${modelsDir}/comfyui";
        listen = [ "127.0.0.1" ];
        extraArgs = [
          "--offline"
          "--disable-metadata"
        ];
      };

      systemd.services.comfyui = {
        wantedBy = lib.mkForce [ ];
        environment.HOME = config.services.comfyui.dataDir;
        serviceConfig = {
          # Keep workflows and outputs owned by the user who manages the model directory
          User = lib.mkForce userName;
          Group = lib.mkForce config.users.users.${userName}.group;
          IPAddressDeny = "any";
          IPAddressAllow = "localhost";
        };
      };

      home-manager.sharedModules = [
        {
          programs.nushell.shellAliases.qwen = "omp --offline --model llama.cpp/${model}";
        }
      ];
    };
}
