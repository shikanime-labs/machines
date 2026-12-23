{
  imports = [
    ../../../../modules/darwin/profiles/distributed.nix
    ../../../../modules/darwin/profiles/workstation.nix
    ../../../../modules/darwin/users/shikanimedeva.nix
  ];

  networking.hostName = "telsha";

  sops = {
    age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
    defaultSopsFile = ../../../../secrets/telsha.enc.yaml;
    defaultSopsFormat = "yaml";
  };

  system.primaryUser = "shikanimedeva";
}
