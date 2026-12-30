{ lib, modules, ... }:

let
  mkNode =
    profile:
    { config, pkgs, ... }:
    let
      secrets =
        pkgs.runCommand "secrets"
          {
            nativeBuildInputs = with pkgs; [
              age
              sops
            ];
            passAsFile = [ "values" ];
            values = builtins.toJSON (
              lib.mapAttrs' (name: secret: lib.nameValuePair secret.key "fake-${name}") config.sops.secrets
            );
          }
          ''
            mkdir $out
            age-keygen -o $out/key
            sops encrypt --age "$(age-keygen -y $out/key)" --input-type json --output-type yaml "$valuesPath" > $out/secrets.yaml
          '';
    in
    {
      imports = modules ++ [
        ../modules/nixos/profiles/nishir.nix
        profile
      ];
      config = {
        networking = {
          bridges.br0.interfaces = [ "eth1" ];
          useNetworkd = true;
        };
        sops = {
          age = {
            keyFile = "/run/secrets-key";
            sshKeyPaths = [ ];
          };
          validateSopsFiles = false;
        };
        system.activationScripts = {
          secretsKey = "install -m 0400 ${secrets}/key /run/secrets-key";
          setupSecrets.deps = [ "secretsKey" ];
          setupSecretsForUsers.deps = [ "secretsKey" ];
        };
        systemd.services = {
          rke2-agent.enable = false;
          rke2-longhorn-default-disks-config.enable = false;
          rke2-server.enable = false;
        };
        users = {
          groups.wpa_supplicant = { };
          users.wpa_supplicant = {
            group = "wpa_supplicant";
            isSystemUser = true;
          };
        };
        virtualisation = {
          interfaces.eth1.vlan = 1;
          memorySize = 2048;
          vlans = [ ];
        };
      };
      options.sops.secrets = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule { config.sopsFile = lib.mkForce "${secrets}/secrets.yaml"; }
        );
      };
    };
in
{
  globalTimeout = 600;
  name = "node";
  nodes = {
    agent = {
      imports = [ (mkNode ../modules/nixos/profiles/agent.nix) ];
      services.knix.serverAddr = "https://192.168.1.1:9345";
    };
    server.imports = [ (mkNode ../modules/nixos/profiles/leader.nix) ];
  };
  testScript =
    { nodes, ... }:
    let
      secretNames =
        node:
        builtins.toJSON (builtins.attrNames (lib.filterAttrs (_: s: !s.neededForUsers) node.sops.secrets));
    in
    ''
      import json

      services = [
          "avahi-daemon",
          "comin",
          "fail2ban",
          "home-manager-commander",
          "prometheus-node-exporter",
          "prometheus-process-exporter",
          "prometheus-smartctl-exporter",
          "prometheus-systemd-exporter",
          "sshd",
          "tailscaled",
          "vmagent",
          "watchdogd",
      ]
      needs_internet = {"systemd-journal-upload.service", "tailscaled-autoconnect.service"}

      start_all()
      for machine in [agent, server]:
          with subtest(f"The services of {machine.name} run"):
              for service in services:
                  machine.wait_for_unit(f"{service}.service", timeout=180)
              units = json.loads(machine.succeed("systemctl list-units --failed --output=json"))
              failed = {unit["unit"] for unit in units} - needs_internet
              assert not failed, failed
              missing = machine.execute("journalctl -b --no-pager | grep 'command not found'")[1]
              assert not missing, missing

          with subtest(f"Prometheus can scrape {machine.name}"):
              def scraped(_last):
                  answer = json.loads(machine.succeed("curl -sSf http://127.0.0.1:8429/api/v1/targets"))
                  targets = [
                      target for target in answer["data"]["activeTargets"]
                      if target["labels"]["job"] not in {"kube-etcd", "kube-proxy"}
                  ]
                  return bool(targets) and all(target["health"] == "up" for target in targets)

              retry(scraped)

          with subtest(f"{machine.name} refuses passwords over SSH"):
              _, output = machine.execute(
                  "ssh -o StrictHostKeyChecking=no -o PubkeyAuthentication=no commander@127.0.0.1 true 2>&1"
              )
              assert "Permission denied (publickey)" in output, output

      with subtest("Each role gets its own secrets only"):
          for machine, expected in [
              (agent, ${secretNames nodes.agent}),
              (server, ${secretNames nodes.server}),
          ]:
              actual = machine.succeed("find -L /run/secrets -type f -printf '%P\\n'").split()
              actual = [name for name in actual if not name.startswith("rendered/")]
              assert sorted(actual) == sorted(expected), actual
              machine.fail("su commander -c 'cat /run/secrets/rke2-token'")
          agent.fail("test -e /run/secrets/flux-age-key")

      with subtest("The server hands its secrets to RKE2"):
          manifests = server.succeed("ls /var/lib/rancher/rke2/server/manifests/*.json").split()
          rendered = [json.loads(server.succeed(f"cat {path}")) for path in manifests]
          names = sorted(manifest["metadata"]["name"] for manifest in rendered if manifest["kind"] == "Secret")
          assert names == ["flux-operator-web", "rke2-etcd-snapshot-s3-config", "sops-age"], names
          agent.fail("ls /var/lib/rancher/rke2/server/manifests/*.json")
    '';
}
