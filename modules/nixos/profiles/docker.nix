{ pkgs, ... }:

let
  json = pkgs.formats.json { };
  toml = pkgs.formats.toml { };

  containerdConfig = toml.generate "docker.toml" {
    plugins."io.containerd.cri.v1.runtime".containerd.runtimes.docker = {
      cgroup_writable = true;
      options.SystemdCgroup = true;
      runtime_type = "io.containerd.runc.v2";
    };
  };
in
{
  systemd = {
    services.rke2-agent.restartTriggers = [ containerdConfig ];
    tmpfiles.settings = {
      containerd."/var/lib/rancher/rke2/agent/etc/containerd/config-v3.toml.d/docker.toml"."L+".argument =
        "${containerdConfig}";
      seccomp."/var/lib/kubelet/seccomp/docker.json"."L+".argument = "${json.generate "docker.json" (
        import ../../lib/seccomp.nix {
          syscalls = [
            {
              action = "SCMP_ACT_ALLOW";
              names = [
                "chroot"
                "clone"
                "clone3"
                "fsconfig"
                "fsmount"
                "fsopen"
                "fspick"
                "keyctl"
                "mount"
                "mount_setattr"
                "move_mount"
                "open_tree"
                "pivot_root"
                "setdomainname"
                "sethostname"
                "setns"
                "umount"
                "umount2"
                "unshare"
              ];
            }
          ];
        }
      )}";
    };
  };
}
