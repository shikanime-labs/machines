{
  boot.kernel.sysctl = {
    "net.ipv4.conf.br0.rp_filter" = 0;
    "net.ipv6.conf.br0.accept_ra" = 2;
    "net.ipv6.conf.br0.accept_ra_defrtr" = 0;
    "net.ipv6.conf.br0.accept_ra_mtu" = 1;
    "net.ipv6.conf.br0.accept_ra_pinfo" = 1;
    "net.ipv6.conf.br0.accept_redirects" = 0;
    "net.ipv6.conf.br0.autoconf" = 1;
  };
  networking = {
    # Ingress filtering on the cluster bridge.
    firewall = {
      # IPv6 egress is constrained to local, link-local, and ULA prefixes that
      # the cluster uses. Global IPv6 traffic is rejected unless explicitly
      # allowed elsewhere. DNS is the one carve-out: kernel RA processing and
      # DHCPv6 can register the ISP's global-scope resolver in the host
      # resolver, and hostNetwork pods (node-local-dns) inherit it verbatim —
      # if that resolver is unreachable under the blanket reject, external
      # name resolution dies on the node and takes cluster DNS with it.
      # Neighbour discovery must pass too: the router asks for the node's address
      # from its own global one, and drops the DNS answer if the reply is rejected.
      extraCommands = ''
        ip6tables -A OUTPUT -o br0 -d ::1/128 -j ACCEPT
        ip6tables -A OUTPUT -o br0 -d fe80::/10 -j ACCEPT
        ip6tables -A OUTPUT -o br0 -d fc00::/7 -j ACCEPT
        ip6tables -A OUTPUT -o br0 -d fd00::/108 -j ACCEPT
        ip6tables -A OUTPUT -o br0 -d fd01::/108 -j ACCEPT
        ip6tables -A OUTPUT -o br0 -d 2000::/3 -p udp --dport 53 -j ACCEPT
        ip6tables -A OUTPUT -o br0 -p icmpv6 --icmpv6-type neighbour-solicitation -j ACCEPT
        ip6tables -A OUTPUT -o br0 -p icmpv6 --icmpv6-type neighbour-advertisement -j ACCEPT
        ip6tables -A OUTPUT -o br0 -d 2000::/3 -j REJECT --reject-with icmp6-addr-unreachable
        iptables -I INPUT -i br+ -j ACCEPT
        ip6tables -I INPUT -i br+ -j ACCEPT
        iptables -I FORWARD -i br+ -j ACCEPT
        ip6tables -I FORWARD -i br+ -j ACCEPT
      '';
      extraStopCommands = ''
        ip6tables -D OUTPUT -o br0 -d 2000::/3 -p udp --dport 53 -j ACCEPT 2>/dev/null || true
        ip6tables -D OUTPUT -o br0 -d ::1/128 -j ACCEPT 2>/dev/null || true
        ip6tables -D OUTPUT -o br0 -d fe80::/10 -j ACCEPT 2>/dev/null || true
        ip6tables -D OUTPUT -o br0 -d fc00::/7 -j ACCEPT 2>/dev/null || true
        ip6tables -D OUTPUT -o br0 -d fd00::/108 -j ACCEPT 2>/dev/null || true
        ip6tables -D OUTPUT -o br0 -d fd01::/108 -j ACCEPT 2>/dev/null || true
        ip6tables -D OUTPUT -o br0 -p icmpv6 --icmpv6-type neighbour-solicitation -j ACCEPT 2>/dev/null || true
        ip6tables -D OUTPUT -o br0 -p icmpv6 --icmpv6-type neighbour-advertisement -j ACCEPT 2>/dev/null || true
        ip6tables -D OUTPUT -o br0 -d 2000::/3 -j REJECT --reject-with icmp6-addr-unreachable 2>/dev/null || true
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
}
