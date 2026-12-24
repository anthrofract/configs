{ config, ... }:
let
  userName = config.secrets.identities.personal.userName;
  modelsDir = "/home/${userName}/models";
  qwenDir = "${modelsDir}/qwen4-35b-a3b-heretic-v3";
  glimmerDir = "${modelsDir}/muse-glimmer-1.5-30b-abliterated";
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
          port = 9931;
          cors-origins = "localhost";
          offline = true;
          no-ui = true;
          models-max = 1;
          models-preset = pkgs.writeText "local-ai.ini" ''
            version = 1

            [*]
            load-on-startup = false
            sleep-idle-seconds = 300
            ctx-size = 262144
            parallel = 1
            load-mode = mmap
            lazy-mode = on
            flash-attn = on
            cache-type-k = q8_0
            cache-type-v = q8_0
            cache-prompt = true
            jinja = true
            temp = 1.0
            top-p = 0.95
            min-p = 0

            [qwen4-heretic-v3]
            model = ${qwenDir}/Qwen4-35B-A3B-Uncensored-Heretic-v3-UD-IQ4_XS-00001-of-00002.gguf
            fit-target = 2048
            spec-type = draft-mtp
            spec-draft-n-max = 2
            top-k = 20

            [glimmer-1.5-abliterated]
            model = ${glimmerDir}/Muse-Glimmer-1.5-30B-Abliterated-INT4-Q4_K.gguf
            # llama.cpp fits the main model without accounting for the DFlash drafter
            fit-target = 3072
            ubatch-size = 128
            model-draft = ${glimmerDir}/dflash-Muse-Glimmer-1.5-30B-INT4-Q4_K.gguf
            spec-type = draft-dflash
            spec-draft-n-max = 15
            top-k = 64
          '';
        };
      };

      systemd.services.llama-cpp.serviceConfig = {
        ProtectHome = lib.mkForce "tmpfs";
        BindReadOnlyPaths = [
          qwenDir
          glimmerDir
        ];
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
          programs.nushell.shellAliases.ompl = "omp --config ~/.omp/local.yml";
        }
      ];
    };
}
