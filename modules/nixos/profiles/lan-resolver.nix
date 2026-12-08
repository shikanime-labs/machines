{ config, lib, ... }:

let
  cfg = config.lan.resolver;
in
{
  options.lan.resolver = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = lib.optional (
      config.networking.defaultGateway != null
    ) config.networking.defaultGateway.address;
    description = "DNS servers pinned on br0; router-advertised resolvers are ignored.";
  };

  config.systemd.network.networks."40-br0" = {
    dns = cfg;
    ipv6AcceptRAConfig.UseDNS = false;
  };
}
