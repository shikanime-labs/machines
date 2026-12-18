{ lib, ... }:

rec {
  mkHostname = name: "${name}.taila659a.ts.net";

  mkBeelinkBuildMachine = name: {
    hostName = mkHostname name;
    sshUser = "builder";
    system = "x86_64-linux";
    protocol = "ssh-ng";
    maxJobs = 4;
    speedFactor = 2;
    supportedFeatures = [
      "nixos-test"
      "benchmark"
      "big-parallel"
      "kvm"
    ];
    mandatoryFeatures = [ ];
  };

  mkRpiBuildMachine = name: {
    hostName = mkHostname name;
    sshUser = "builder";
    system = "aarch64-linux";
    protocol = "ssh-ng";
    maxJobs = 2;
    speedFactor = 1;
    supportedFeatures = [ "nixos-test" ];
    mandatoryFeatures = [ ];
  };

  mkBuildMachines =
    {
      hostName,
      beelinkHosts,
      rpiHosts,
      ...
    }:
    let
      machines = map mkBeelinkBuildMachine beelinkHosts ++ map mkRpiBuildMachine rpiHosts;
    in
    builtins.filter (m: mkHostname hostName != m.hostName) machines;

  mkKnownHosts =
    { hostName, knownHosts, ... }:
    lib.mapAttrs' (name: publicKey: lib.nameValuePair (mkHostname name) publicKey) (
      lib.filterAttrs (name: _publicKey: mkHostname hostName != mkHostname name) knownHosts
    );
}
