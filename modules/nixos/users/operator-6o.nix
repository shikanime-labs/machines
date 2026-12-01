{
  machine.hermes.operator = "operator-6o";

  users.users.operator-6o = {
    isSystemUser = true;
    group = "hermes";
    home = "/var/lib/hermes";
    createHome = true;
    linger = true;
    subUidRanges = [
      {
        startUid = 196608;
        count = 65536;
      }
    ];
    subGidRanges = [
      {
        startGid = 196608;
        count = 65536;
      }
    ];
    extraGroups = [
      "adm"
      "systemd-journal"
    ];
  };

  home-manager.users.operator-6o.imports = [
    ../../home/ai.nix
    ../../home/automata.nix
  ];
}
