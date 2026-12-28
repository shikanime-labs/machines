{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  accent = optionalString (config.catppuccin.accent != "mauve") " (${config.catppuccin.accent})";
in
{
  programs.zed-editor = {
    enable = true;
    userSettings = {
      agent = {
        default_model = {
          enable_thinking = true;
          model = "hermes-agent";
          provider = "Hermes Agent";
        };
      };
      agent_servers = {
        "Hermes Agent" = {
          args = [ "acp" ];
          command = "hermes";
          type = "custom";
        };
      };
      helix_mode = true;
      icon_theme = mkForce {
        dark = mkForce "Catppuccin Frappé";
        light = mkForce "Catppuccin Latte";
        mode = "system";
      };
      language_models = {
        openai_compatible = {
          "Hermes Agent" = {
            api_url = "http://localhost:8642/v1";
            available_models = [
              {
                capabilities = {
                  chat_completions = true;
                  images = true;
                  parallel_tool_calls = true;
                  prompt_cache_key = true;
                  tools = true;
                };
                max_completion_tokens = 200000;
                max_output_tokens = 32000;
                max_tokens = 200000;
                name = "hermes-agent";
              }
            ];
          };
        };
      };
      relative_line_numbers = "enabled";
      telemetry = {
        diagnostics = false;
        metrics = false;
      };
      terminal.shell.with_arguments = {
        args = [
          "-c"
          "${getExe pkgs.nushell}"
        ];
        program = "${getExe pkgs.zsh}";
      };
      theme = {
        dark = mkForce "Catppuccin Frappé${accent}";
        light = mkForce "Catppuccin Latte${accent}";
        mode = "system";
      };
      vim_mode = true;
    };
  };
}
