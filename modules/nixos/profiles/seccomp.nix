{
  systemd.tmpfiles.settings.seccomp."/var/lib/kubelet/seccomp/browser.json"."L+".argument = "${
    ./seccomp/browser.json
  }";
}
