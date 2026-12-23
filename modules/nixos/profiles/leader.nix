{ config, ... }:

{
  imports = [ ./machine.nix ];

  services = {
    knix.enable = true;

    tailscale.serve.enable = config.services.tailscale.serve.services != { };
  };
}
