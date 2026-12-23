{ lib, ... }:

rec {
  mkHostname = hostName: "${hostName}.taila659a.ts.net";

  mkBuildMachine =
    { hostName, machineType, ... }:
    {
      hostName = mkHostname hostName;
      sshUser = "builder";
      protocol = "ssh-ng";
    }
    // (
      if builtins.match "rpi-.*" machineType != null then
        {
          system = "aarch64-linux";
          maxJobs = 2;
          speedFactor = 1;
          supportedFeatures = [ "nixos-test" ];
          mandatoryFeatures = [ ];
        }
      else
        {
          system = "x86_64-linux";
          maxJobs = 4;
          speedFactor = 2;
          supportedFeatures = [
            "nixos-test"
            "benchmark"
            "big-parallel"
            "kvm"
          ];
          mandatoryFeatures = [ ];
        }
    );

  mkBuildMachines =
    { hostName, hosts, ... }:
    builtins.filter (machine: mkHostname hostName != machine.hostName) (
      map mkBuildMachine (
        builtins.filter (
          host:
          host.machineType == "beelink-eq14"
          || host.machineType == "minisforum-ms-s1"
          || host.machineType == "minisforum-um880-plus"
          || host.machineType == "razer-blade-17"
          || builtins.match "rpi-.*" host.machineType != null
        ) hosts
      )
    );

  mkSshKnownHosts =
    { hostName, hosts, ... }:
    lib.mapAttrs' (name: publicKey: lib.nameValuePair (mkHostname name) publicKey) (
      lib.filterAttrs (peer: _publicKey: peer != hostName) (
        builtins.listToAttrs (
          map (host: lib.nameValuePair host.hostName host.publicKey) (
            builtins.filter (host: host ? publicKey) hosts
          )
        )
      )
    );
}
