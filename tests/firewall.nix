{ hostPkgs, lib, ... }:

{
  globalTimeout = 600;
  name = "firewall";
  nodes =
    let
      common = { pkgs, ... }: { environment.systemPackages = [ pkgs.socat ]; };
    in
    {
      agent = {
        imports = [
          ../modules/nixos/knix
          common
        ];
        services.knix = {
          addons.flux.enable = false;
          enable = true;
          interface = "eth1";
          role = "agent";
          serverAddr = "https://server:9345";
          tokenFile = "/run/token";
        };
        systemd.services.rke2-agent.enable = false;
      };
      outside = {
        imports = [ common ];
        networking.firewall.enable = false;
      };
      server = {
        imports = [
          ../modules/nixos/knix
          common
        ];
        services.knix = {
          addons.flux.enable = false;
          enable = true;
          interface = "eth1";
        };
        systemd.services = {
          rke2-longhorn-default-disks-config.enable = false;
          rke2-server.enable = false;
        };
      };
    };
  testScript =
    { nodes, ... }:
    let
      sysctls = hostPkgs.writers.writeJSON "sysctls.json" (
        lib.mapAttrs (_name: toString) (
          lib.filterAttrs (_name: value: value != null) nodes.server.boot.kernel.sysctl
        )
      );
    in
    ''
      import json

      outside_ipv6 = "${nodes.outside.networking.primaryIPv6Address}"
      server_ipv6 = "${nodes.server.networking.primaryIPv6Address}"

      def listen(machine, address, port):
          machine.succeed(f"systemd-run socat {address}-LISTEN:{port},fork,reuseaddr PIPE")
          machine.wait_until_succeeds(f"ss -Hltun | grep -q ':{port} '", timeout=30)

      def answers(source, address):
          status, _ = source.execute(f"echo hello | socat -t 2 -T 2 - '{address}' | grep hello")
          return status == 0

      def check_ports(machine, opened, closed):
          for port in opened + closed:
              listen(machine, "TCP4", port)
              assert answers(machine, f"TCP4:127.0.0.1:{port}"), f"{port} doesn't listen on {machine.name}"
          reachable = [
              port for port in opened + closed
              if answers(outside, f"TCP4:{machine.name}:{port},connect-timeout=2")
          ]
          assert reachable == opened, reachable

      start_all()
      for machine in [agent, outside, server]:
          machine.wait_for_unit("multi-user.target")

      with subtest("Every kernel setting is applied"):
          with open("${sysctls}") as file:
              expected = json.load(file)
          actual = {name: server.succeed(f"sysctl -n {name}").split() for name in expected}
          wrong = {
              name: (actual[name], value)
              for name, value in expected.items()
              if actual[name][:len(value.split())] != value.split()
          }
          assert not wrong, wrong

      with subtest("A server opens its cluster ports only"):
          check_ports(server, [2379, 2380, 2381, 6443, 9099, 9345, 10250, 30000, 32767], [8000, 10249])

      with subtest("An agent keeps the control plane ports closed"):
          check_ports(agent, [9099, 10250, 30000, 32767], [2379, 2380, 2381, 6443, 8000, 9345, 10249])

      with subtest("Outgoing IPv6 to the internet reaches DNS only"):
          listen(outside, "UDP6", 53)
          listen(outside, "TCP6", 443)
          assert answers(outside, f"TCP6:[{outside_ipv6}]:443")
          assert answers(server, f"UDP6:[{outside_ipv6}]:53")
          assert not answers(server, f"TCP6:[{outside_ipv6}]:443,connect-timeout=2")

      with subtest("The router can resolve a node's address"):
          outside.succeed("ip -6 neigh flush dev eth1")
          outside.execute(f"ping -c 1 -W 2 {server_ipv6}")
          outside.succeed(f"ip -6 neigh show {server_ipv6} dev eth1 | grep -q lladdr")

      with subtest("Reloading the firewall doesn't repeat its rules"):
          rules = server.succeed("ip6tables -S OUTPUT")
          server.succeed("systemctl reload firewall")
          assert server.succeed("ip6tables -S OUTPUT") == rules
    '';
}
