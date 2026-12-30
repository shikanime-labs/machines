{
  imports = [
    ../../../../modules/darwin/profiles/distributed.nix
    ../../../../modules/darwin/profiles/workstation.nix
    ../../../../modules/darwin/users/shikanimedeva.nix
  ];

  networking.hostName = "telsha";

  sops = {
    defaultSopsFile = ../../../../secrets/hosts/telsha.enc.yaml;
    defaultSopsFormat = "yaml";
  };

  system.primaryUser = "shikanimedeva";
}
