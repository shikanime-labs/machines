{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  json = pkgs.formats.json { };
  monitoring = pkgs.callPackage ../../lib/monitoring.nix { };
  toml = pkgs.formats.toml { };
in
{
  services = {
    rke2 = mkIf (config.services.rke2.role == "server") {
      autoDeployCharts.flux.values.instance = {
        cluster.networkPolicy = true;
        distribution = {
          registry = "ghcr.io/fluxcd";
          version = "2.8.8";
        };
        kustomize.patches = [
          {
            patch = builtins.toJSON [
              {
                op = "add";
                path = "/spec/decryption";
                value = {
                  provider = "sops";
                  secretRef.name = "sops-age";
                };
              }
            ];
            target.kind = "Kustomization";
          }
        ];
        sync = {
          interval = "1m";
          kind = "GitRepository";
          path = "clusters/nishir/overlays/tailnet";
          ref = "refs/heads/main";
          url = "https://github.com/shikanime-labs/manifests.git";
        };
      };
      extraFlags = [
        "--control-plane-resource-requests=kube-apiserver-memory=3Gi"
        "--etcd-s3"
        "--etcd-s3-config-secret=rke2-etcd-snapshot-s3-config"
      ];
      manifests.rke2-coredns-config.content = {
        apiVersion = "helm.cattle.io/v1";
        kind = "HelmChartConfig";
        metadata = {
          name = "rke2-coredns";
          namespace = "kube-system";
        };
        spec.valuesContent = builtins.toJSON {
          nodelocal = {
            enabled = true;
            extraClusterDomains = [
              "ts.net"
              "i.shikanime.studio"
            ];
          };
          prometheus.service.enabled = true;
          servers = [
            {
              plugins = [
                { name = "errors"; }
                {
                  configBlock = "lameduck 10s";
                  name = "health";
                }
                { name = "ready"; }
                {
                  configBlock = ''
                    pods insecure
                    fallthrough in-addr.arpa ip6.arpa
                    ttl 30
                  '';
                  name = "kubernetes";
                  parameters = "in-addr.arpa ip6.arpa";
                }
                {
                  name = "prometheus";
                  parameters = "0.0.0.0:9153";
                }
                {
                  name = "forward";
                  parameters = ". /etc/resolv.conf";
                }
                {
                  name = "cache";
                  parameters = 30;
                }
                { name = "loop"; }
                { name = "reload"; }
                { name = "loadbalance"; }
              ];
              port = 53;
              zones = [
                {
                  use_tcp = true;
                  zone = ".";
                }
              ];
            }
            {
              plugins = [
                { name = "errors"; }
                {
                  configBlock = ''
                    match \.i\.shikanime\.studio\.taila659a\.ts\.net\.$
                    rcode NXDOMAIN
                    fallthrough
                  '';
                  name = "template";
                  parameters = "ANY ANY";
                }
                {
                  configBlock = ''
                    success 1024
                    denial 1024
                    serve_stale 10m
                    prefetch 1 1m 10%
                  '';
                  name = "cache";
                  parameters = 30;
                }
                {
                  name = "kubernetes";
                  parameters = "cluster.local";
                }
                {
                  configBlock = ''
                    max_fails 3
                    expire 10m
                    health_check 5s
                  '';
                  name = "forward";
                  parameters = ". 10.96.99.99";
                }
                { name = "loop"; }
              ];
              port = 53;
              zones = [ { zone = "ts.net"; } ];
            }
            {
              plugins = [
                { name = "errors"; }
                {
                  name = "rewrite";
                  parameters = "name exact accounts.i.shikanime.studio authelia.envoy-gateway-system.svc.cluster.local";
                }
                {
                  name = "rewrite";
                  parameters = "name regex ^((a2a|api)\\.)?automata\\.i\\.shikanime\\.studio\\.$ hermes-agent.envoy-gateway-system.svc.cluster.local answer auto";
                }
                {
                  name = "rewrite";
                  parameters = "name exact dns.i.shikanime.studio blocky.envoy-gateway-system.svc.cluster.local";
                }
                {
                  name = "rewrite";
                  parameters = "name exact flux.i.shikanime.studio flux-operator.envoy-gateway-system.svc.cluster.local";
                }
                {
                  name = "rewrite";
                  parameters = "name exact logs.i.shikanime.studio victoria-logs.envoy-gateway-system.svc.cluster.local";
                }
                {
                  name = "rewrite";
                  parameters = "name exact metrics.i.shikanime.studio grafana.envoy-gateway-system.svc.cluster.local";
                }
                {
                  name = "rewrite";
                  parameters = "name regex ^(media\\.discord\\.)?matrix\\.i\\.shikanime\\.studio\\.$ synapse.envoy-gateway-system.svc.cluster.local answer auto";
                }
                {
                  name = "rewrite";
                  parameters = "name regex ^(copyparty|forgejo|gitea-mirror|grafana|inference|lldap|qbittorrent|syncthing)\\.i\\.shikanime\\.studio\\.$ {1}.envoy-gateway-system.svc.cluster.local answer auto";
                }
                {
                  name = "rewrite";
                  parameters = "name regex ^[a-z0-9-]+(\\.matrix)?\\.i\\.shikanime\\.studio\\.$ nishir.envoy-gateway-system.svc.cluster.local answer auto";
                }
                {
                  name = "cache";
                  parameters = 30;
                }
                {
                  name = "kubernetes";
                  parameters = "cluster.local";
                }
                {
                  name = "forward";
                  parameters = ". /etc/resolv.conf";
                }
                { name = "loop"; }
              ];
              port = 53;
              zones = [ { zone = "i.shikanime.studio"; } ];
            }
          ];
        };
      };
    };
    tailscale.serve.services.nishir = {
      advertised = true;
      endpoints = {
        "tcp:6443" = "tcp://127.0.0.1:6443";
        "tcp:9345" = "tcp://127.0.0.1:9345";
      };
    };
    vmagent.prometheusConfig.scrape_configs =
      let
        labels = {
          cluster = "nishir";
          hostName = config.networking.hostName;
        };
      in
      [
        (monitoring.mkCominScrapeConfig labels)
        (monitoring.mkNodeScrapeConfig labels)
      ];
  };
  sops = {
    secrets = {
      etcd-s3-access-key = mkIf (config.services.rke2.role == "server") {
        restartUnits = [ "systemd-tmpfiles-setup.service" ];
        sopsFile = ../../../secrets/clusters/nishir/server.enc.yaml;
      };
      etcd-s3-bucket = mkIf (config.services.rke2.role == "server") {
        restartUnits = [ "systemd-tmpfiles-setup.service" ];
        sopsFile = ../../../secrets/clusters/nishir/server.enc.yaml;
      };
      etcd-s3-endpoint = mkIf (config.services.rke2.role == "server") {
        restartUnits = [ "systemd-tmpfiles-setup.service" ];
        sopsFile = ../../../secrets/clusters/nishir/server.enc.yaml;
      };
      etcd-s3-region = mkIf (config.services.rke2.role == "server") {
        restartUnits = [ "systemd-tmpfiles-setup.service" ];
        sopsFile = ../../../secrets/clusters/nishir/server.enc.yaml;
      };
      etcd-s3-secret-key = mkIf (config.services.rke2.role == "server") {
        restartUnits = [ "systemd-tmpfiles-setup.service" ];
        sopsFile = ../../../secrets/clusters/nishir/server.enc.yaml;
      };
      flux-age-key = mkIf (config.services.rke2.role == "server") {
        sopsFile = ../../../secrets/clusters/nishir/server.enc.yaml;
      };
      flux-operator-web-client-secret = mkIf (config.services.rke2.role == "server") {
        sopsFile = ../../../secrets/clusters/nishir/server.enc.yaml;
      };
      rke2-token.sopsFile = ../../../secrets/clusters/nishir/node.enc.yaml;
    };
    templates."rke2-etcd-snapshot-s3-config.json" = mkIf (config.services.rke2.role == "server") {
      file = json.generate "rke2-etcd-snapshot-s3-config.json" {
        apiVersion = "v1";
        kind = "Secret";
        metadata = {
          name = "rke2-etcd-snapshot-s3-config";
          namespace = "kube-system";
        };
        stringData = {
          etcd-s3-access-key = config.sops.placeholder.etcd-s3-access-key;
          etcd-s3-bucket = config.sops.placeholder.etcd-s3-bucket;
          etcd-s3-endpoint = config.sops.placeholder.etcd-s3-endpoint;
          etcd-s3-region = config.sops.placeholder.etcd-s3-region;
          etcd-s3-secret-key = config.sops.placeholder.etcd-s3-secret-key;
        };
        type = "etcd.k3s.cattle.io/s3-config-secret";
      };
    };
  };
  systemd.tmpfiles = {
    rules = mkIf (config.services.rke2.role == "server") [
      "L+ /var/lib/rancher/rke2/server/manifests/rke2-etcd-snapshot-s3-config.json - - - - ${
        config.sops.templates."rke2-etcd-snapshot-s3-config.json".path
      }"
    ];
    settings = {
      containerd."/var/lib/rancher/rke2/agent/etc/containerd/config-v3.toml.d/docker.toml"."L+".argument =
        "${toml.generate "docker.toml" {
          plugins."io.containerd.cri.v1.runtime".containerd.runtimes.docker = {
            cgroup_writable = true;
            options.SystemdCgroup = true;
            runtime_type = "io.containerd.runc.v2";
          };
        }}";
      seccomp = {
        "/var/lib/kubelet/seccomp/browser.json"."L+".argument = "${json.generate "browser.json" {
          architectures = [
            "SCMP_ARCH_X86_64"
            "SCMP_ARCH_X86"
            "SCMP_ARCH_X32"
          ];
          defaultAction = "SCMP_ACT_ERRNO";
          syscalls = [
            {
              action = "SCMP_ACT_ALLOW";
              names = [
                "accept"
                "accept4"
                "access"
                "adjtimex"
                "alarm"
                "bind"
                "brk"
                "cachestat"
                "capget"
                "capset"
                "chdir"
                "chmod"
                "chown"
                "chown32"
                "clock_adjtime"
                "clock_adjtime64"
                "clock_getres"
                "clock_getres_time64"
                "clock_gettime"
                "clock_gettime64"
                "clock_nanosleep"
                "clock_nanosleep_time64"
                "close"
                "close_range"
                "connect"
                "copy_file_range"
                "creat"
                "dup"
                "dup2"
                "dup3"
                "epoll_create"
                "epoll_create1"
                "epoll_ctl"
                "epoll_ctl_old"
                "epoll_pwait"
                "epoll_pwait2"
                "epoll_wait"
                "epoll_wait_old"
                "eventfd"
                "eventfd2"
                "execve"
                "execveat"
                "exit"
                "exit_group"
                "faccessat"
                "faccessat2"
                "fadvise64"
                "fadvise64_64"
                "fallocate"
                "fanotify_mark"
                "fchdir"
                "fchmod"
                "fchmodat"
                "fchmodat2"
                "fchown"
                "fchown32"
                "fchownat"
                "fcntl"
                "fcntl64"
                "fdatasync"
                "fgetxattr"
                "flistxattr"
                "flock"
                "fork"
                "fremovexattr"
                "fsetxattr"
                "fstat"
                "fstat64"
                "fstatat64"
                "fstatfs"
                "fstatfs64"
                "fsync"
                "ftruncate"
                "ftruncate64"
                "futex"
                "futex_requeue"
                "futex_time64"
                "futex_wait"
                "futex_waitv"
                "futex_wake"
                "futimesat"
                "getcpu"
                "getcwd"
                "getdents"
                "getdents64"
                "getegid"
                "getegid32"
                "geteuid"
                "geteuid32"
                "getgid"
                "getgid32"
                "getgroups"
                "getgroups32"
                "getitimer"
                "getpeername"
                "getpgid"
                "getpgrp"
                "getpid"
                "getppid"
                "getpriority"
                "getrandom"
                "getresgid"
                "getresgid32"
                "getresuid"
                "getresuid32"
                "getrlimit"
                "get_robust_list"
                "getrusage"
                "getsid"
                "getsockname"
                "getsockopt"
                "get_thread_area"
                "gettid"
                "gettimeofday"
                "getuid"
                "getuid32"
                "getxattr"
                "getxattrat"
                "inotify_add_watch"
                "inotify_init"
                "inotify_init1"
                "inotify_rm_watch"
                "io_cancel"
                "ioctl"
                "io_destroy"
                "io_getevents"
                "io_pgetevents"
                "io_pgetevents_time64"
                "ioprio_get"
                "ioprio_set"
                "io_setup"
                "io_submit"
                "ipc"
                "kill"
                "landlock_add_rule"
                "landlock_create_ruleset"
                "landlock_restrict_self"
                "lchown"
                "lchown32"
                "lgetxattr"
                "link"
                "linkat"
                "listen"
                "listmount"
                "listxattr"
                "listxattrat"
                "llistxattr"
                "_llseek"
                "lremovexattr"
                "lseek"
                "lsetxattr"
                "lsm_get_self_attr"
                "lsm_list_modules"
                "lsm_set_self_attr"
                "lstat"
                "lstat64"
                "madvise"
                "membarrier"
                "memfd_create"
                "memfd_secret"
                "mincore"
                "mkdir"
                "mkdirat"
                "mknod"
                "mknodat"
                "mlock"
                "mlock2"
                "mlockall"
                "map_shadow_stack"
                "mmap"
                "mmap2"
                "mprotect"
                "mq_getsetattr"
                "mq_notify"
                "mq_open"
                "mq_timedreceive"
                "mq_timedreceive_time64"
                "mq_timedsend"
                "mq_timedsend_time64"
                "mq_unlink"
                "mremap"
                "mseal"
                "msgctl"
                "msgget"
                "msgrcv"
                "msgsnd"
                "msync"
                "munlock"
                "munlockall"
                "munmap"
                "name_to_handle_at"
                "nanosleep"
                "newfstatat"
                "_newselect"
                "open"
                "openat"
                "openat2"
                "pause"
                "pidfd_open"
                "pidfd_send_signal"
                "pipe"
                "pipe2"
                "pkey_alloc"
                "pkey_free"
                "pkey_mprotect"
                "poll"
                "ppoll"
                "ppoll_time64"
                "prctl"
                "pread64"
                "preadv"
                "preadv2"
                "prlimit64"
                "process_mrelease"
                "pselect6"
                "pselect6_time64"
                "pwrite64"
                "pwritev"
                "pwritev2"
                "read"
                "readahead"
                "readlink"
                "readlinkat"
                "readv"
                "recv"
                "recvfrom"
                "recvmmsg"
                "recvmmsg_time64"
                "recvmsg"
                "remap_file_pages"
                "removexattr"
                "removexattrat"
                "rename"
                "renameat"
                "renameat2"
                "restart_syscall"
                "rmdir"
                "rseq"
                "rt_sigaction"
                "rt_sigpending"
                "rt_sigprocmask"
                "rt_sigqueueinfo"
                "rt_sigreturn"
                "rt_sigsuspend"
                "rt_sigtimedwait"
                "rt_sigtimedwait_time64"
                "rt_tgsigqueueinfo"
                "sched_getaffinity"
                "sched_getattr"
                "sched_getparam"
                "sched_get_priority_max"
                "sched_get_priority_min"
                "sched_getscheduler"
                "sched_rr_get_interval"
                "sched_rr_get_interval_time64"
                "sched_setaffinity"
                "sched_setattr"
                "sched_setparam"
                "sched_setscheduler"
                "sched_yield"
                "seccomp"
                "select"
                "semctl"
                "semget"
                "semop"
                "semtimedop"
                "semtimedop_time64"
                "send"
                "sendfile"
                "sendfile64"
                "sendmmsg"
                "sendmsg"
                "sendto"
                "setfsgid"
                "setfsgid32"
                "setfsuid"
                "setfsuid32"
                "setgid"
                "setgid32"
                "setgroups"
                "setgroups32"
                "setitimer"
                "setpgid"
                "setpriority"
                "setregid"
                "setregid32"
                "setresgid"
                "setresgid32"
                "setresuid"
                "setresuid32"
                "setreuid"
                "setreuid32"
                "setrlimit"
                "set_robust_list"
                "setsid"
                "setsockopt"
                "set_thread_area"
                "set_tid_address"
                "setuid"
                "setuid32"
                "setxattr"
                "setxattrat"
                "shmat"
                "shmctl"
                "shmdt"
                "shmget"
                "shutdown"
                "sigaltstack"
                "signalfd"
                "signalfd4"
                "sigprocmask"
                "sigreturn"
                "socketcall"
                "socketpair"
                "splice"
                "stat"
                "stat64"
                "statfs"
                "statfs64"
                "statmount"
                "statx"
                "symlink"
                "symlinkat"
                "sync"
                "sync_file_range"
                "syncfs"
                "sysinfo"
                "tee"
                "tgkill"
                "time"
                "timer_create"
                "timer_delete"
                "timer_getoverrun"
                "timer_gettime"
                "timer_gettime64"
                "timer_settime"
                "timer_settime64"
                "timerfd_create"
                "timerfd_gettime"
                "timerfd_gettime64"
                "timerfd_settime"
                "timerfd_settime64"
                "times"
                "tkill"
                "truncate"
                "truncate64"
                "ugetrlimit"
                "umask"
                "uname"
                "unlink"
                "unlinkat"
                "uretprobe"
                "utime"
                "utimensat"
                "utimensat_time64"
                "utimes"
                "vfork"
                "vmsplice"
                "wait4"
                "waitid"
                "waitpid"
                "write"
                "writev"
              ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_LT";
                  value = 38;
                }
              ];
              names = [
                "socket"
              ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 39;
                }
              ];
              names = [
                "socket"
              ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 41;
                }
              ];
              names = [
                "socket"
              ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 42;
                }
              ];
              names = [
                "socket"
              ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 43;
                }
              ];
              names = [
                "socket"
              ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 44;
                }
              ];
              names = [
                "socket"
              ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 45;
                }
              ];
              names = [
                "socket"
              ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 0;
                }
              ];
              names = [
                "personality"
              ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 8;
                }
              ];
              names = [
                "personality"
              ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 131072;
                }
              ];
              names = [
                "personality"
              ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 131080;
                }
              ];
              names = [
                "personality"
              ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 4294967295;
                }
              ];
              names = [
                "personality"
              ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              names = [
                "process_vm_readv"
                "process_vm_writev"
                "ptrace"
              ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              names = [
                "arch_prctl"
                "modify_ldt"
              ];
            }
            {
              action = "SCMP_ACT_ERRNO";
              errnoRet = 38;
              names = [
                "clone3"
              ];
            }
            # Hermes mounts a writable layer over /nix in a mount namespace of its own.
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_MASKED_EQ";
                  value = 234881024;
                }
              ];
              names = [
                "clone"
                "unshare"
              ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              names = [
                "mount"
              ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              names = [
                "chroot"
              ];
            }
          ];
        }}";
        "/var/lib/kubelet/seccomp/docker.json"."L+".argument = "${json.generate "docker.json" {
          architectures = [
            "SCMP_ARCH_X86_64"
            "SCMP_ARCH_X86"
            "SCMP_ARCH_X32"
          ];
          defaultAction = "SCMP_ACT_ERRNO";
          syscalls = [
            {
              action = "SCMP_ACT_ALLOW";
              names = [
                "_llseek"
                "_newselect"
                "accept"
                "accept4"
                "access"
                "adjtimex"
                "alarm"
                "bind"
                "brk"
                "cachestat"
                "capget"
                "capset"
                "chdir"
                "chmod"
                "chown"
                "chown32"
                "chroot"
                "clock_adjtime"
                "clock_adjtime64"
                "clock_getres"
                "clock_getres_time64"
                "clock_gettime"
                "clock_gettime64"
                "clock_nanosleep"
                "clock_nanosleep_time64"
                "clone"
                "clone3"
                "close"
                "close_range"
                "connect"
                "copy_file_range"
                "creat"
                "dup"
                "dup2"
                "dup3"
                "epoll_create"
                "epoll_create1"
                "epoll_ctl"
                "epoll_ctl_old"
                "epoll_pwait"
                "epoll_pwait2"
                "epoll_wait"
                "epoll_wait_old"
                "eventfd"
                "eventfd2"
                "execve"
                "execveat"
                "exit"
                "exit_group"
                "faccessat"
                "faccessat2"
                "fadvise64"
                "fadvise64_64"
                "fallocate"
                "fanotify_mark"
                "fchdir"
                "fchmod"
                "fchmodat"
                "fchmodat2"
                "fchown"
                "fchown32"
                "fchownat"
                "fcntl"
                "fcntl64"
                "fdatasync"
                "fgetxattr"
                "flistxattr"
                "flock"
                "fork"
                "fremovexattr"
                "fsconfig"
                "fsetxattr"
                "fsmount"
                "fsopen"
                "fspick"
                "fstat"
                "fstat64"
                "fstatat64"
                "fstatfs"
                "fstatfs64"
                "fsync"
                "ftruncate"
                "ftruncate64"
                "futex"
                "futex_requeue"
                "futex_time64"
                "futex_wait"
                "futex_waitv"
                "futex_wake"
                "futimesat"
                "get_robust_list"
                "get_thread_area"
                "getcpu"
                "getcwd"
                "getdents"
                "getdents64"
                "getegid"
                "getegid32"
                "geteuid"
                "geteuid32"
                "getgid"
                "getgid32"
                "getgroups"
                "getgroups32"
                "getitimer"
                "getpeername"
                "getpgid"
                "getpgrp"
                "getpid"
                "getppid"
                "getpriority"
                "getrandom"
                "getresgid"
                "getresgid32"
                "getresuid"
                "getresuid32"
                "getrlimit"
                "getrusage"
                "getsid"
                "getsockname"
                "getsockopt"
                "gettid"
                "gettimeofday"
                "getuid"
                "getuid32"
                "getxattr"
                "getxattrat"
                "inotify_add_watch"
                "inotify_init"
                "inotify_init1"
                "inotify_rm_watch"
                "io_cancel"
                "io_destroy"
                "io_getevents"
                "io_pgetevents"
                "io_pgetevents_time64"
                "io_setup"
                "io_submit"
                "ioctl"
                "ioprio_get"
                "ioprio_set"
                "ipc"
                "keyctl"
                "kill"
                "landlock_add_rule"
                "landlock_create_ruleset"
                "landlock_restrict_self"
                "lchown"
                "lchown32"
                "lgetxattr"
                "link"
                "linkat"
                "listen"
                "listmount"
                "listxattr"
                "listxattrat"
                "llistxattr"
                "lremovexattr"
                "lseek"
                "lsetxattr"
                "lsm_get_self_attr"
                "lsm_list_modules"
                "lsm_set_self_attr"
                "lstat"
                "lstat64"
                "madvise"
                "map_shadow_stack"
                "membarrier"
                "memfd_create"
                "memfd_secret"
                "mincore"
                "mkdir"
                "mkdirat"
                "mknod"
                "mknodat"
                "mlock"
                "mlock2"
                "mlockall"
                "mmap"
                "mmap2"
                "mount"
                "mount_setattr"
                "move_mount"
                "mprotect"
                "mq_getsetattr"
                "mq_notify"
                "mq_open"
                "mq_timedreceive"
                "mq_timedreceive_time64"
                "mq_timedsend"
                "mq_timedsend_time64"
                "mq_unlink"
                "mremap"
                "mseal"
                "msgctl"
                "msgget"
                "msgrcv"
                "msgsnd"
                "msync"
                "munlock"
                "munlockall"
                "munmap"
                "name_to_handle_at"
                "nanosleep"
                "newfstatat"
                "open"
                "open_tree"
                "openat"
                "openat2"
                "pause"
                "pidfd_open"
                "pidfd_send_signal"
                "pipe"
                "pipe2"
                "pivot_root"
                "pkey_alloc"
                "pkey_free"
                "pkey_mprotect"
                "poll"
                "ppoll"
                "ppoll_time64"
                "prctl"
                "pread64"
                "preadv"
                "preadv2"
                "prlimit64"
                "process_mrelease"
                "pselect6"
                "pselect6_time64"
                "pwrite64"
                "pwritev"
                "pwritev2"
                "read"
                "readahead"
                "readlink"
                "readlinkat"
                "readv"
                "recv"
                "recvfrom"
                "recvmmsg"
                "recvmmsg_time64"
                "recvmsg"
                "remap_file_pages"
                "removexattr"
                "removexattrat"
                "rename"
                "renameat"
                "renameat2"
                "restart_syscall"
                "rmdir"
                "rseq"
                "rt_sigaction"
                "rt_sigpending"
                "rt_sigprocmask"
                "rt_sigqueueinfo"
                "rt_sigreturn"
                "rt_sigsuspend"
                "rt_sigtimedwait"
                "rt_sigtimedwait_time64"
                "rt_tgsigqueueinfo"
                "sched_get_priority_max"
                "sched_get_priority_min"
                "sched_getaffinity"
                "sched_getattr"
                "sched_getparam"
                "sched_getscheduler"
                "sched_rr_get_interval"
                "sched_rr_get_interval_time64"
                "sched_setaffinity"
                "sched_setattr"
                "sched_setparam"
                "sched_setscheduler"
                "sched_yield"
                "seccomp"
                "select"
                "semctl"
                "semget"
                "semop"
                "semtimedop"
                "semtimedop_time64"
                "send"
                "sendfile"
                "sendfile64"
                "sendmmsg"
                "sendmsg"
                "sendto"
                "set_robust_list"
                "set_thread_area"
                "set_tid_address"
                "setdomainname"
                "setfsgid"
                "setfsgid32"
                "setfsuid"
                "setfsuid32"
                "setgid"
                "setgid32"
                "setgroups"
                "setgroups32"
                "sethostname"
                "setitimer"
                "setns"
                "setpgid"
                "setpriority"
                "setregid"
                "setregid32"
                "setresgid"
                "setresgid32"
                "setresuid"
                "setresuid32"
                "setreuid"
                "setreuid32"
                "setrlimit"
                "setsid"
                "setsockopt"
                "setuid"
                "setuid32"
                "setxattr"
                "setxattrat"
                "shmat"
                "shmctl"
                "shmdt"
                "shmget"
                "shutdown"
                "sigaltstack"
                "signalfd"
                "signalfd4"
                "sigprocmask"
                "sigreturn"
                "socketcall"
                "socketpair"
                "splice"
                "stat"
                "stat64"
                "statfs"
                "statfs64"
                "statmount"
                "statx"
                "symlink"
                "symlinkat"
                "sync"
                "sync_file_range"
                "syncfs"
                "sysinfo"
                "tee"
                "tgkill"
                "time"
                "timer_create"
                "timer_delete"
                "timer_getoverrun"
                "timer_gettime"
                "timer_gettime64"
                "timer_settime"
                "timer_settime64"
                "timerfd_create"
                "timerfd_gettime"
                "timerfd_gettime64"
                "timerfd_settime"
                "timerfd_settime64"
                "times"
                "tkill"
                "truncate"
                "truncate64"
                "ugetrlimit"
                "umask"
                "umount"
                "umount2"
                "uname"
                "unlink"
                "unlinkat"
                "unshare"
                "uretprobe"
                "utime"
                "utimensat"
                "utimensat_time64"
                "utimes"
                "vfork"
                "vmsplice"
                "wait4"
                "waitid"
                "waitpid"
                "write"
                "writev"
              ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_LT";
                  value = 38;
                }
              ];
              names = [ "socket" ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 39;
                }
              ];
              names = [ "socket" ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 41;
                }
              ];
              names = [ "socket" ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 42;
                }
              ];
              names = [ "socket" ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 43;
                }
              ];
              names = [ "socket" ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 44;
                }
              ];
              names = [ "socket" ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 45;
                }
              ];
              names = [ "socket" ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 0;
                }
              ];
              names = [ "personality" ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 8;
                }
              ];
              names = [ "personality" ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 131072;
                }
              ];
              names = [ "personality" ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 131080;
                }
              ];
              names = [ "personality" ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_EQ";
                  value = 4294967295;
                }
              ];
              names = [ "personality" ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              names = [
                "process_vm_readv"
                "process_vm_writev"
                "ptrace"
              ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              names = [
                "arch_prctl"
                "modify_ldt"
              ];
            }
          ];
        }}";
      };
    };
  };
}
