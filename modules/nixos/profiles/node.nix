{
  imports = [
    ./cluster.nix
    ./distributed.nix
    ./network.nix
    ./server.nix
    ./wifi.nix
    ../users/builder.nix
  ];
  services.comin = {
    buildTimeout = 10800;
    enable = true;
    evalTimeout = 3600;
    exporter.listen_address = "127.0.0.1";
    remotes = [
      {
        branches = {
          main.name = "release-unstable";
          testing.name = "";
        };
        name = "github";
        poller.period = 600;
        url = "https://github.com/shikanime-labs/machines.git";
      }
      {
        branches = {
          main.name = "release-unstable";
          testing.name = "";
        };
        name = "forgejo";
        url = "https://forgejo.i.shikanime.studio/shikanime-labs/machines.git";
      }
    ];
  };
}
