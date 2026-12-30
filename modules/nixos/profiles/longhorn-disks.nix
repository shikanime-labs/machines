{
  config,
  lib,
  pkgs,
  utils,
  ...
}:

with lib;

let
  longhorn-default-disks = pkgs.writers.writeRustBin "longhorn-default-disks" { } ''
    use std::{
        env,
        error::Error,
        fs,
        process::{Command, Stdio},
    };

    fn last_line(program: &str, args: &[&str]) -> Result<Option<String>, Box<dyn Error>> {
        let output = Command::new(program)
            .args(args)
            .stderr(Stdio::null())
            .output()
            .map_err(|error| format!("{program}: {error}"))?;
        let stdout = String::from_utf8(output.stdout)?;
        Ok(stdout.lines().last().map(|line| line.trim().to_owned()))
    }

    fn mount_field(mount: &str, field: &str) -> Result<Option<String>, Box<dyn Error>> {
        last_line("findmnt", &["-nbo", field, "--mountpoint", mount])
    }

    fn disk(mount: &str, setting: String) -> Result<String, Box<dyn Error>> {
        let path = format!("{mount}/longhorn/");
        fs::create_dir_all(&path)?;
        Ok(format!(
            r#"{{"path":{path:?},"allowScheduling":true,{setting}}}"#
        ))
    }

    fn main() -> Result<(), Box<dyn Error>> {
        let args: Vec<String> = env::args().skip(1).collect();
        let [node, mount_root, reserved_percent] = args.as_slice() else {
            return Err("usage: longhorn-default-disks NODE MOUNT_ROOT RESERVED_PERCENT".into());
        };
        let reserved_percent: u64 = reserved_percent.parse()?;
        let mut disks = Vec::new();

        let default_mount = "/var/lib/longhorn/";
        if let Some(size) = mount_field(default_mount, "SIZE")? {
            let reserved = size.parse::<u64>()? * reserved_percent / 100;
            disks.push(disk(
                default_mount,
                format!(r#""storageReserved":{reserved}"#),
            )?);
        }

        let mut mounts = Vec::new();
        if let Ok(entries) = fs::read_dir(mount_root) {
            for entry in entries {
                let name = entry?.file_name().into_string().map_err(|name| {
                    format!("mount point is not valid UTF-8: {}", name.to_string_lossy())
                })?;
                if !name.starts_with('.') {
                    mounts.push(format!("{mount_root}/{name}"));
                }
            }
        }
        mounts.sort();

        for mount in &mounts {
            let Some(source) = mount_field(mount, "SOURCE")? else {
                continue;
            };
            let tag = match last_line("lsblk", &["-ndo", "ROTA", &source])?.as_deref() {
                None | Some("") => continue,
                Some("1") => "nearline",
                Some(_) => "standard",
            };
            disks.push(disk(mount, format!(r#""tags":["{tag}"]"#))?);
        }

        let annotation = format!(
            "node.longhorn.io/default-disks-config=[{}]",
            disks.join(",")
        );
        let status = Command::new("kubectl")
            .args(["annotate", "node", node, &annotation, "--overwrite"])
            .status()
            .map_err(|error| format!("kubectl: {error}"))?;
        if !status.success() {
            return Err(format!("kubectl annotate failed: {status}").into());
        }
        Ok(())
    }
  '';
in
{
  systemd.services.rke2-longhorn-default-disks-config = {
    after = [ "rke2-server.service" ];
    description = "Apply Longhorn default-disks-config annotation";
    environment.KUBECONFIG = "/etc/rancher/rke2/rke2.yaml";
    path = with pkgs; [
      kubectl
      util-linux
    ];
    preStart = ''
      until ${pkgs.kubectl}/bin/kubectl get node ${config.networking.hostName} >/dev/null 2>&1; do
        sleep 1
      done
    '';
    serviceConfig = {
      ExecStart = utils.escapeSystemdExecArgs [
        (getExe longhorn-default-disks)
        config.networking.hostName
        "/mnt"
        "30"
      ];
      Type = "oneshot";
    };
    wantedBy = [ "multi-user.target" ];
    wants = [ "rke2-server.service" ];
  };
}
