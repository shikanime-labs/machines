{
  imports = [
    ./cluster.nix
    ./distributed.nix
    ./server.nix
    ./wifi.nix
    ../users/builder.nix
  ];
  networking = {
    firewall = {
      extraCommands = ''
        iptables -A nixos-fw -i br+ -s 10.244.0.0/16 -j nixos-fw-accept
        ip6tables -A nixos-fw -i br+ -s fd00::/56 -j nixos-fw-accept
        iptables -I FORWARD -i br+ -j ACCEPT
        ip6tables -I FORWARD -i br+ -j ACCEPT
      '';
      extraStopCommands = ''
        iptables -D INPUT -i br+ -j ACCEPT 2>/dev/null || true
        ip6tables -D INPUT -i br+ -j ACCEPT 2>/dev/null || true
        iptables -D FORWARD -i br+ -j ACCEPT 2>/dev/null || true
        ip6tables -D FORWARD -i br+ -j ACCEPT 2>/dev/null || true
      '';
    };
    interfaces.br0 = {
      tempAddress = "disabled";
      wakeOnLan.enable = true;
    };
  };
  services = {
    comin = {
      buildTimeout = 10800;
      enable = true;
      evalTimeout = 3600;
      exporter.listen_address = "127.0.0.1";
      remotes = [
        {
          branches.testing.name = "";
          name = "github";
          poller.period = 600;
          url = "https://github.com/shikanime-labs/machines.git";
        }
        {
          branches.testing.name = "";
          name = "forgejo";
          url = "https://forgejo.i.shikanime.studio/shikanime-labs/machines.git";
        }
      ];
    };
    knix = {
      canal.backend = "host-gw";
      # Bridge interface — flannel, firewall, and sysctl rules all target br0.
      # Bonded on Beelink (bond0 -> br0), single-NIC on RPi (end0 -> br0).
      interface = "br0";
    };
  };
}
