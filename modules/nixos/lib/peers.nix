{ lib, ... }:

rec {
  mkA2aAgent =
    {
      name,
      capabilities,
      url ? "https://${name}.taila659a.ts.net:9900",
      ...
    }:
    {
      inherit capabilities url;
      auth = {
        type = "bearer";
        token = "\${env:A2A_OWN_TOKEN}";
      };
    };

  mkSelfExcludedPeers = { hostName, peerList, ... }: builtins.filter (p: p.name != hostName) peerList;

  mkIsClusterPeer =
    { hostName, clusterPeers, ... }: builtins.any (p: p.name == hostName) clusterPeers;

  mkIsHub = { hostName, hubPeers, ... }: builtins.any (p: p.name == hostName) hubPeers;

  mkClusterMesh =
    { hostName, clusterPeers, ... }:
    mkSelfExcludedPeers {
      inherit hostName;
      peerList = clusterPeers;
    };

  mkMeshPeers =
    {
      hostName,
      hubPeers,
      workstationPeers,
      ...
    }:
    mkSelfExcludedPeers {
      inherit hostName;
      peerList = builtins.filter (p: builtins.all (h: h.name != p.name) hubPeers) workstationPeers;
    };

  mkHubUplink =
    { hostName, hubPeers, ... }:
    if mkIsHub { inherit hostName hubPeers; } then
      mkSelfExcludedPeers {
        inherit hostName;
        peerList = hubPeers;
      }
    else
      hubPeers;

  mkOtherPeers =
    { hostName, peers, ... }:
    mkSelfExcludedPeers {
      inherit hostName;
      peerList = peers;
    };

  mkA2aTargets =
    {
      hostName,
      clusterPeers,
      workstationPeers,
      hubPeers,
      ...
    }:
    if mkIsClusterPeer { inherit hostName clusterPeers; } then
      mkClusterMesh { inherit hostName clusterPeers; } ++ mkHubUplink { inherit hostName hubPeers; }
    else if mkIsHub { inherit hostName hubPeers; } then
      clusterPeers ++ mkHubUplink { inherit hostName hubPeers; }
    else
      mkMeshPeers { inherit hostName hubPeers workstationPeers; }
      ++ mkSelfExcludedPeers {
        inherit hostName;
        peerList = hubPeers;
      };

  mkHubTrust =
    {
      hostName,
      hubPeers,
      workstationPeers,
      ...
    }:
    lib.optionals (mkIsHub { inherit hostName hubPeers; }) (mkSelfExcludedPeers {
      inherit hostName;
      peerList = workstationPeers;
    });

  mkA2aSettings = { a2aTargets, otherPeers, ... }: {
    platforms.a2a.enabled = true;
    a2a_agents = mkA2aAgents a2aTargets;
    bot_peers = mkBotPeers otherPeers;
  };

  mkA2aAgents =
    targets: builtins.listToAttrs (map (peer: lib.nameValuePair peer.name (mkA2aAgent peer)) targets);

  mkBotPeers =
    targets:
    builtins.listToAttrs (
      map (
        peer: lib.nameValuePair peer.name { url = "https://${peer.name}.taila659a.ts.net:8642"; }
      ) targets
    );
}
