{ hostPkgs, ... }:

let
  image = hostPkgs.dockerTools.buildLayeredImage {
    config.Cmd = [
      "${hostPkgs.socat}/bin/socat"
      "TCP4-LISTEN:8000,fork"
      "SYSTEM:echo $NODE_NAME"
    ];
    contents = [
      hostPkgs.bash
      hostPkgs.coreutils
      hostPkgs.socat
    ];
    name = "test.local/hello";
    tag = "local";
  };
  hello = hostPkgs.writers.writeJSON "hello.json" {
    apiVersion = "apps/v1";
    kind = "DaemonSet";
    metadata.name = "hello";
    spec = {
      selector.matchLabels.app = "hello";
      template = {
        metadata.labels.app = "hello";
        spec.containers = [
          {
            env = [
              {
                name = "NODE_NAME";
                valueFrom.fieldRef.fieldPath = "spec.nodeName";
              }
            ];
            image = "test.local/hello:local";
            imagePullPolicy = "Never";
            name = "hello";
            securityContext = {
              allowPrivilegeEscalation = false;
              capabilities.drop = [ "ALL" ];
              runAsNonRoot = true;
              runAsUser = 1000;
              seccompProfile.type = "RuntimeDefault";
            };
          }
        ];
      };
    };
  };
  mkNode = ipv6: { config, ... }: {
    imports = [
      ../modules/nixos/profiles/longhorn.nix
      ../modules/nixos/profiles/rke2.nix
    ];
    networking = {
      firewall.trustedInterfaces = [ "eth1" ];
      interfaces.eth1.ipv6.addresses = [
        {
          address = ipv6;
          prefixLength = 64;
        }
      ];
    };
    services.rke2 = {
      images = with config.services.rke2.package; [
        image
        images-canal-linux-amd64-tar-zst
        images-core-linux-amd64-tar-zst
        images-multus-linux-amd64-tar-zst
      ];
      nodeIP = "${config.networking.primaryIPAddress},${ipv6}";
      tokenFile = "${hostPkgs.writeText "token" "test-token"}";
    };
    virtualisation = {
      cores = 2;
      diskSize = 12288;
    };
  };
in
{
  globalTimeout = 1200;
  name = "cluster";
  nodes = {
    agent = { nodes, ... }: {
      imports = [ (mkNode "fd42::1") ];
      services.rke2 = {
        role = "agent";
        serverAddr = "https://${nodes.server.networking.primaryIPAddress}:9345";
      };
      virtualisation.memorySize = 3072;
    };
    server = { pkgs, ... }: {
      imports = [
        (mkNode "fd42::2")
        ../modules/nixos/profiles/control-plane.nix
      ];
      environment = {
        sessionVariables.KUBECONFIG = "/etc/rancher/rke2/rke2.yaml";
        systemPackages = with pkgs; [
          kubectl
          xfsprogs
        ];
      };
      services.rke2.manifests.rke2-canal-config.content = {
        apiVersion = "helm.cattle.io/v1";
        kind = "HelmChartConfig";
        metadata = {
          name = "rke2-canal";
          namespace = "kube-system";
        };
        spec.valuesContent = builtins.toJSON {
          flannel = {
            backend = "host-gw";
            iface = "eth1";
          };
        };
      };
      virtualisation = {
        emptyDiskImages = [
          1024
          2048
        ];
        fileSystems = {
          "/mnt/data" = {
            autoFormat = true;
            device = "/dev/vdb";
            fsType = "ext4";
          };
          "/var/lib/longhorn" = {
            autoFormat = true;
            device = "/dev/vdc";
            fsType = "ext4";
          };
        };
        memorySize = 6144;
      };
    };
  };
  testScript = ''
    import json
    import os

    def get(resource):
        return json.loads(server.succeed(f"kubectl get -o json {resource}"))

    start_all()
    server.wait_for_unit("rke2-server.service", timeout=300)
    agent.wait_for_unit("rke2-agent.service", timeout=300)

    with subtest("Both nodes become ready"):
        server.wait_until_succeeds("kubectl get node agent server", timeout=300)
        server.succeed("kubectl wait --for=condition=Ready --timeout=300s node/agent node/server")

    with subtest("Longhorn knows the server's disks"):
        server.wait_until_succeeds("kubectl get node server -o yaml | grep default-disks-config", timeout=120)
        metadata = get("node server")["metadata"]
        assert metadata["labels"]["node.longhorn.io/create-default-disk"] == "config", metadata
        size = int(server.succeed("findmnt -nbo SIZE /var/lib/longhorn"))
        disks = json.loads(metadata["annotations"]["node.longhorn.io/default-disks-config"])
        paths = [os.path.normpath(disk["path"]) for disk in disks]
        assert paths == ["/var/lib/longhorn/longhorn", "/mnt/data/longhorn"], disks
        assert disks[0]["storageReserved"] == size * 30 // 100, disks
        assert disks[1]["tags"] in (["nearline"], ["standard"]), disks

    with subtest("Pods reach each other across the nodes"):
        server.succeed("kubectl apply -f ${hello}")
        server.succeed("kubectl rollout status --timeout=120s daemonset/hello")
        pods = get("pods -l app=hello")["items"]
        assert len(pods) == 2, pods
        for pod in pods:
            node = pod["spec"]["nodeName"]
            address = pod["status"]["podIP"]
            for source in pods:
                name = source["metadata"]["name"]
                answer = server.succeed(f"kubectl exec {name} -- socat -T 10 -u TCP4:{address}:8000 -")
                assert answer.strip() == node, answer

    with subtest("The metrics Prometheus scrapes are served"):
        server.succeed("curl -sSf http://127.0.0.1:2381/metrics | grep ^etcd_server_has_leader")
        server.succeed("curl -sSf http://127.0.0.1:10249/metrics | grep ^kubeproxy_")

    with subtest("Secrets are encrypted and requests are audited"):
        server.succeed("rke2 secrets-encrypt status | grep 'Encryption Status: Enabled'")
        server.succeed("grep -q '\"level\":\"Metadata\"' /var/lib/rancher/rke2/server/logs/audit.log")

    with subtest("Flux and the chart settings are handed to RKE2"):
        for name in ["flux", "flux-operator"]:
            chart = get(f"-n kube-system helmchart {name}")["spec"]
            assert chart["targetNamespace"] == "flux-system", chart
            assert chart["failurePolicy"] == "abort", chart
        for name in ["rke2-canal", "rke2-multus", "rke2-snapshot-controller"]:
            get(f"-n kube-system helmchartconfig {name}")
        server.succeed("kubectl -n kube-system rollout status --timeout=300s daemonset/rke2-canal")
        server.succeed("kubectl -n kube-system rollout status --timeout=300s daemonset/rke2-multus")
        server.succeed("kubectl -n kube-system rollout status --timeout=300s deployment/rke2-coredns-rke2-coredns")
  '';
}
