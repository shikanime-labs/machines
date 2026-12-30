{
  name = "longhorn";
  nodes.machine = { pkgs, ... }: {
    imports = [ ../modules/nixos/knix ];
    environment.systemPackages = with pkgs; [
      e2fsprogs
      tgt
    ];
    networking.hosts."127.0.0.1" = [ "nfs" ];
    security.sudo.wheelNeedsPassword = false;
    services = {
      knix.role = "agent";
      nfs.server = {
        enable = true;
        exports = "/export *(rw,fsid=0,insecure,no_root_squash,no_subtree_check)";
      };
    };
    systemd = {
      services.tgtd = {
        serviceConfig.ExecStart = "${pkgs.tgt}/bin/tgtd -f";
        wantedBy = [ "multi-user.target" ];
      };
      tmpfiles.rules = [ "d /export" ];
    };
    users.users.alice = {
      extraGroups = [ "wheel" ];
      isNormalUser = true;
    };
    virtualisation.memorySize = 2048;
  };
  testScript = { nodes, ... }: ''
    nsenter = "${nodes.machine.nixpkgs.pkgs.util-linux}/bin/nsenter"
    env = "${nodes.machine.nixpkgs.pkgs.coreutils}/bin/env"
    container_path = "/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
    target = "iqn.2019-10.io.longhorn:test"

    def host(command, stdin=None):
        pipe = f"printf %s {stdin} | " if stdin else ""
        return machine.succeed(
            f"{pipe}{env} -i PATH={container_path} {nsenter} "
            f"--mount=/proc/1/ns/mnt --net=/proc/1/ns/net --ipc=/proc/1/ns/ipc {command}"
        )

    machine.wait_for_unit("multi-user.target")

    with subtest("An old link to the system programs is replaced"):
        machine.succeed("rm /usr/local/bin && ln -s /run/current-system/sw/bin/ /usr/local/bin")
        machine.fail("su - alice -c 'PATH=/usr/local/bin:$PATH sudo -n true'")
        machine.succeed("systemd-tmpfiles --create")
        programs = machine.succeed("ls /usr/local/bin").split()
        assert programs == ["cryptsetup", "dmsetup", "fstrim", "iscsiadm", "mount", "umount"], programs

    with subtest("sudo works with /usr/local/bin first in PATH"):
        machine.succeed("su - alice -c 'PATH=/usr/local/bin:$PATH sudo -n true'")

    with subtest("A volume attaches over iSCSI, mounts, trims and detaches"):
        machine.wait_until_succeeds("tgtadm --lld iscsi --op show --mode target")
        machine.succeed(
            "truncate -s 256M /root/volume",
            f"tgtadm --lld iscsi --op new --mode target --tid 1 -T {target}",
            "tgtadm --lld iscsi --op new --mode logicalunit --tid 1 --lun 1 -b /root/volume",
            "tgtadm --lld iscsi --op update --mode logicalunit --tid 1 --lun 1 --params thin_provisioning=1",
            "tgtadm --lld iscsi --op bind --mode target --tid 1 -I ALL",
        )
        host("iscsiadm -m discovery -t sendtargets -p 127.0.0.1")
        host(f"iscsiadm -m node -T {target} -p 127.0.0.1 --login")
        device = f"/dev/disk/by-path/ip-127.0.0.1:3260-iscsi-{target}-lun-1"
        machine.wait_until_succeeds(f"test -b {device}")
        host("iscsiadm -m session --rescan")
        machine.succeed(f"mkfs.ext4 {device}", "mkdir -p /mnt/volume")
        host(f"mount {device} /mnt/volume")
        machine.succeed("touch /mnt/volume/file")
        host("fstrim /mnt/volume")
        host("umount -l /mnt/volume")

    with subtest("An encrypted volume opens and closes"):
        machine.wait_until_succeeds("! grep -q /mnt/volume /proc/mounts")
        host(f"cryptsetup -q luksFormat --type luks2 --pbkdf pbkdf2 {device} -d -", stdin="secret")
        host(f"cryptsetup luksOpen {device} volume -d -", stdin="secret")
        host("cryptsetup status volume")
        host("cryptsetup resize volume -d -", stdin="secret")
        host("cryptsetup luksClose volume")
        host(f"cryptsetup luksOpen {device} volume -d -", stdin="secret")
        host("dmsetup remove --force --deferred volume")
        host(f"iscsiadm -m node -T {target} -p 127.0.0.1 --logout")
        host(f"iscsiadm -m node -T {target} -p 127.0.0.1 -o delete")

    with subtest("A shared volume mounts over NFS"):
        machine.wait_for_unit("nfs-server.service")
        machine.succeed("mkdir -p /mnt/shared")
        host("mount -t nfs -o vers=4.1 nfs:/ /mnt/shared")
        machine.succeed("touch /mnt/shared/file && test -e /export/file")
        host("umount /mnt/shared")
  '';
}
