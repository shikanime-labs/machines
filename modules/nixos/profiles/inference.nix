{ config, pkgs, ... }:

{
  programs.gamemode.settings.custom = {
    end = "${pkgs.systemd}/bin/systemctl --no-ask-password start llama-cpp.service";
    start = "${pkgs.systemd}/bin/systemctl --no-ask-password stop llama-cpp.service";
  };

  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (
        action.id == "org.freedesktop.systemd1.manage-units" &&
        action.lookup("unit") == "llama-cpp.service" &&
        subject.isInGroup("gamemode")
      ) {
        return polkit.Result.YES;
      }
    });
  '';

  services = {
    llama-cpp = {
      enable = true;
      package = pkgs.llama-cpp-vulkan;
      settings = {
        alias = "qwen/qwen4-35b-a3b";
        cache-type-k = "q8_0";
        cache-type-v = "q8_0";
        cpu-moe = true;
        ctx-size = 131072;
        hf-repo = "unsloth/Qwen4-35B-A3B-GGUF:UD-IQ4_XS";
        no-mmproj-offload = true;
        ubatch-size = 2048;
      };
    };

    tailscale.serve = {
      enable = true;
      services.nishir-mesh.endpoints."tcp:80" =
        "http://127.0.0.1:${toString config.services.llama-cpp.settings.port}";
    };
  };

  systemd.services.tailscale-serve.serviceConfig = {
    Restart = "on-failure";
    RestartSec = "5s";
  };
}
