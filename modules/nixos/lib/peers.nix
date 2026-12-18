{ lib, ... }:

rec {
  mkA2aTokenSecretName = peer: "hermes-agent-a2a-token-${peer}";

  mkPeerApiServerKeyName = peer: "hermes-agent-api-server-key-${peer}";

  mkA2aPeerToken =
    { peerA2aTokenPlaceholders, peer, ... }: "${peer.name}:${peerA2aTokenPlaceholders.${peer.name}}";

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

  mkA2aSecrets =
    { sopsFile, peers, ... }:
    builtins.listToAttrs (
      map (peer: lib.nameValuePair (mkA2aTokenSecretName peer.name) { inherit sopsFile; }) peers
      ++ map (peer: lib.nameValuePair (mkPeerApiServerKeyName peer.name) { inherit sopsFile; }) peers
    );

  mkA2aTemplates =
    {
      hostName,
      owner ? null,
      apiServerKeyPlaceholder,
      a2aTokenPlaceholder,
      peerA2aTokenPlaceholders,
      peerApiServerKeyPlaceholders,
      otherPeers,
      a2aTargets,
      hubTrust,
      ...
    }:
    let
      ownerAttrs = if owner == null then { } else { inherit owner; };
      mkA2aPeerTokens =
        peers:
        lib.concatStringsSep "," (
          map (peer: mkA2aPeerToken { inherit peerA2aTokenPlaceholders peer; }) (lib.unique peers)
        );
      mkA2aTrustedPeers = peers: lib.concatStringsSep "," (map (p: p.name) (lib.unique peers));
      mkPeerKeyEnvs =
        peers:
        lib.concatStringsSep "\n" (
          map (
            peer: "HERMES_PEER_${lib.toUpper peer.name}_KEY=${peerApiServerKeyPlaceholders.${peer.name}}"
          ) peers
        );
    in
    {
      hermes-agent-env = {
        content = ''
          API_SERVER_ENABLED=true
          API_SERVER_KEY=${apiServerKeyPlaceholder}
        '';
      }
      // ownerAttrs;
      hermes-agent-peer-keys-env = {
        content = toString (mkPeerKeyEnvs otherPeers);
      }
      // ownerAttrs;
      hermes-agent-a2a-env = {
        content = ''
          A2A_PORT=9900
          A2A_AGENT_NAME=${hostName}
          A2A_OWN_TOKEN=${a2aTokenPlaceholder}
          A2A_PEER_TOKENS=${mkA2aPeerTokens otherPeers}
          A2A_TRUSTED_PEERS=${mkA2aTrustedPeers (a2aTargets ++ hubTrust)}
        '';
      }
      // ownerAttrs;
    };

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
