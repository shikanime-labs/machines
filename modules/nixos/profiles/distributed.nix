{ config, lib, ... }:

with lib;

let
  mkHostname = hostName: "${hostName}.taila659a.ts.net";

  mkBeelinkBuildMachine = hostName: {
    hostName = mkHostname hostName;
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

  mkRpiBuildMachine = hostName: {
    hostName = mkHostname hostName;
    sshUser = "builder";
    system = "aarch64-linux";
    protocol = "ssh-ng";
    maxJobs = 2;
    speedFactor = 1;
    supportedFeatures = [ "nixos-test" ];
    mandatoryFeatures = [ ];
  };

  mkBuildMachines =
    machines:
    let
      selfHostname = mkHostname config.networking.hostName;
    in
    builtins.filter (m: selfHostname != m.hostName) machines;

  mkSshKnownHost = { hostName, publicKey }: { "${mkHostname hostName}".publicKey = publicKey; };

  mkSshKnownHosts =
    knownHostsList:
    let
      selfHostname = mkHostname config.networking.hostName;
      mergedHosts = mergeAttrsList knownHostsList;
    in
    filterAttrs (name: _value: selfHostname != name) mergedHosts;
in
{
  nix = {
    buildMachines = mkBuildMachines [
      (mkBeelinkBuildMachine "ashira")
      (mkBeelinkBuildMachine "kushira")
      (mkBeelinkBuildMachine "manash")
      (mkBeelinkBuildMachine "nalsha")
      (mkBeelinkBuildMachine "sashina")
      (mkRpiBuildMachine "nemishi")
    ];

    distributedBuilds = true;

    settings = {
      trusted-users = [ "builder" ];
      builders-use-substitutes = true;
      connect-timeout = 15;
    };
  };

  programs.ssh.extraConfig = ''
    Host *.taila659a.ts.net
      KexAlgorithms mlkem768x25519-sha256,sntrup761x25519-sha512@openssh.com
      ServerAliveInterval 30
      ServerAliveCountMax 3
      ConnectTimeout 15
  '';

  programs.ssh.knownHosts = mkSshKnownHosts [
    (mkSshKnownHost {
      hostName = "manash";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDW8I5803nYCNIKmzXBgfVDYpOJvYH0jg8ht5Djr72eL";
    })
    (mkSshKnownHost {
      hostName = "ashira";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILxxDA8yBStWRl43qL15IvnKrLRW9Y2KlRAtEnxm4n3X";
    })
    (mkSshKnownHost {
      hostName = "nalsha";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGAFFXlS4bbJnvo2CaPdKPHX2EFyrfF/KHfcwsVgOffE";
    })
    (mkSshKnownHost {
      hostName = "kushira";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGFPJ7GiWGH7MpJDlRz2Y+38U9AMnWELE/h7oGO6ec4K";
    })
    (mkSshKnownHost {
      hostName = "sashina";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIII1QSdrWGafRNTuyBxRhm8NNLG+37Zfk3+i42sUbEB3";
    })
    (mkSshKnownHost {
      hostName = "nemishi";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMI8EVS3FKiS1aISQPsqZnU2ZiF21x0l0+393me+sFyU";
    })
  ];
}
