let
  mkA2aTokenSecretName = peer: "hermes-agent-a2a-token-${peer}";

  mkPeerApiServerKeyName = peer: "hermes-agent-api-server-key-${peer}";

  mkA2aPeerToken = { placeholder, peer, ... }: "${peer.name}:${placeholder.${mkA2aTokenSecretName peer.name}}";

  mkA2aAgent =
    { name, capabilities, url ? "http://${name}.taila659a.ts.net:9900", ... }:
    {
      inherit capabilities url;
      auth = {
        type = "bearer";
        token = "\${env:A2A_OWN_TOKEN}";
      };
    };
in
rec {
  clusterPeers = [
    {
      name = "ashira";
      capabilities = [
        "build"
        "build-x86"
        "k8s-follower"
      ];
    }
    {
      name = "fushi";
      capabilities = [
        "build"
        "build-arm"
        "k8s-node"
      ];
    }
    {
      name = "kushira";
      capabilities = [
        "build-x86"
        "k8s-node"
      ];
    }
    {
      name = "manash";
      capabilities = [
        "build"
        "build-x86"
        "k8s-leader"
      ];
    }
    {
      name = "minish";
      capabilities = [
        "build"
        "build-arm"
        "k8s-node"
      ];
    }
    {
      name = "nalsha";
      capabilities = [
        "build"
        "build-x86"
        "k8s-follower"
      ];
    }
    {
      name = "nemishi";
      capabilities = [
        "build"
        "build-arm"
        "k8s-node"
      ];
    }
    {
      name = "sashina";
      capabilities = [
        "build-x86"
        "k8s-node"
      ];
    }
  ];

  workstationPeers = [
    {
      name = "automata";
      capabilities = [
        "command"
        "workstation"
      ];
    }
    {
      name = "nixtar";
      capabilities = [
        "graphical"
        "media"
        "nvidia"
        "k8s-leader"
      ];
      url = "https://nixtar.taila659a.ts.net:9900";
    }
    {
      name = "telsha";
      capabilities = [
        "command"
        "workstation"
        "darwin"
      ];
    }
    {
      name = "ishtar";
      capabilities = [
        "command"
        "workstation"
      ];
    }
  ];

  hubPeers = [
    {
      name = "automata";
      capabilities = [
        "command"
        "workstation"
      ];
      url = "https://a2a.automata.i.shikanime.studio";
    }
  ];

  peers = clusterPeers ++ workstationPeers;

  inherit mkA2aTokenSecretName mkPeerApiServerKeyName;

  mkSelfExcludedPeers = { hostName, peerList, ... }: builtins.filter (p: p.name != hostName) peerList;

  mkIsClusterPeer = { hostName, clusterPeers, ... }: builtins.any (p: p.name == hostName) clusterPeers;

  mkIsHub = { hostName, hubPeers, ... }: builtins.any (p: p.name == hostName) hubPeers;

  mkClusterMesh = { hostName, clusterPeers, ... }: mkSelfExcludedPeers { inherit hostName; peerList = clusterPeers; };

  mkMeshPeers =
    { hostName, hubPeers, workstationPeers, ... }:
    mkSelfExcludedPeers {
      inherit hostName;
      peerList = builtins.filter (p: builtins.all (h: h.name != p.name) hubPeers) workstationPeers;
    };

  mkHubUplink =
    { hostName, hubPeers, ... }:
    if mkIsHub { inherit hostName hubPeers; } then
      mkSelfExcludedPeers { inherit hostName; peerList = hubPeers; }
    else
      hubPeers;

  mkOtherPeers = { hostName, peers, ... }: mkSelfExcludedPeers { inherit hostName; peerList = peers; };

  mkA2aTargets =
    { hostName, clusterPeers, workstationPeers, hubPeers, ... }:
    if mkIsClusterPeer { inherit hostName clusterPeers; } then
      mkClusterMesh { inherit hostName clusterPeers; } ++ mkHubUplink { inherit hostName hubPeers; }
    else if mkIsHub { inherit hostName hubPeers; } then
      clusterPeers ++ mkHubUplink { inherit hostName hubPeers; }
    else
      mkMeshPeers { inherit hostName hubPeers workstationPeers; }
      ++ mkSelfExcludedPeers { inherit hostName; peerList = hubPeers; };

  mkHubTrust =
    { lib, hostName, hubPeers, workstationPeers, ... }:
    lib.optionals (mkIsHub { inherit hostName hubPeers; }) (
      mkSelfExcludedPeers { inherit hostName; peerList = workstationPeers; }
    );

  mkA2aSecrets =
    { lib, sopsFile, peers, ... }:
    builtins.listToAttrs (
      map (peer: lib.nameValuePair (mkA2aTokenSecretName peer.name) { inherit sopsFile; }) peers
      ++ map (peer: lib.nameValuePair (mkPeerApiServerKeyName peer.name) { inherit sopsFile; }) peers
    );

  mkA2aTemplates =
    { lib, hostName, placeholder, otherPeers, a2aTargets, hubTrust, ... }:
    let
      mkA2aPeerTokens =
        peers: lib.concatStringsSep "," (map (peer: mkA2aPeerToken { inherit placeholder peer; }) (lib.unique peers));
      mkA2aTrustedPeers = peers: lib.concatStringsSep "," (map (p: p.name) (lib.unique peers));
      mkPeerKeyEnvs =
        peers:
        lib.concatStringsSep "\n" (
          map (
            peer: "HERMES_PEER_${lib.toUpper peer.name}_KEY=${placeholder.${mkPeerApiServerKeyName peer.name}}"
          ) peers
        );
    in
    {
      hermes-agent-env = {
        content = ''
          API_SERVER_ENABLED=true
          API_SERVER_KEY=${placeholder.${mkPeerApiServerKeyName hostName}}
        '';
      };
      hermes-agent-peer-keys-env = {
        content = toString (mkPeerKeyEnvs otherPeers);
      };
      hermes-agent-a2a-env = {
        content = ''
          A2A_PORT=9900
          A2A_AGENT_NAME=${hostName}
          A2A_OWN_TOKEN=${placeholder.${mkA2aTokenSecretName hostName}}
          A2A_PEER_TOKENS=${mkA2aPeerTokens otherPeers}
          A2A_TRUSTED_PEERS=${mkA2aTrustedPeers (a2aTargets ++ hubTrust)}
        '';
      };
    };

  mkA2aSettings =
    { lib, a2aTargets, otherPeers, ... }:
    let
      mkA2aAgents =
        targets: builtins.listToAttrs (map (peer: lib.nameValuePair peer.name (mkA2aAgent peer)) targets);
      mkBotPeers =
        targets:
        builtins.listToAttrs (
          map (
            peer: lib.nameValuePair peer.name { url = "http://${peer.name}.taila659a.ts.net:8642"; }
          ) targets
        );
    in
    {
      platforms.a2a.enabled = true;
      a2a_agents = mkA2aAgents a2aTargets;
      bot_peers = mkBotPeers otherPeers;
    };
}
