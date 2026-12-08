# Distributed-build fleet inventory: pure machine and known-host generators.
# Callers supply hostName and lib; no module system.
{
  hostName,
  lib,
}:
let
  mkHostname = name: "${name}.taila659a.ts.net";

  beelinkHosts = [
    "ashira"
    "kushira"
    "manash"
    "nalsha"
    "sashina"
  ];
  rpiHosts = [ "nemishi" ];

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

  knownHosts = {
    manash = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDW8I5803nYCNIKmzXBgfVDYpOJvYH0jg8ht5Djr72eL";
    ashira = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILxxDA8yBStWRl43qL15IvnKrLRW9Y2KlRAtEnxm4n3X";
    nalsha = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGAFFXlS4bbJnvo2CaPdKPHX2EFyrfF/KHfcwsVgOffE";
    kushira = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGFPJ7GiWGH7MpJDlRz2Y+38U9AMnWELE/h7oGO6ec4K";
    sashina = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIII1QSdrWGafRNTuyBxRhm8NNLG+37Zfk3+i42sUbEB3";
    nemishi = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMI8EVS3FKiS1aISQPsqZnU2ZiF21x0l0+393me+sFyU";
  };

  selfHostname = mkHostname hostName;
in
{
  inherit mkHostname selfHostname;

  buildMachines =
    let
      machines = map mkBeelinkBuildMachine beelinkHosts ++ map mkRpiBuildMachine rpiHosts;
    in
    builtins.filter (m: selfHostname != m.hostName) machines;

  knownHosts = lib.filterAttrs (name: _publicKey: selfHostname != mkHostname name) knownHosts;
}
