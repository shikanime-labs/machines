# Fleet a2a peer mesh: shared topology and pure generators, nixpkgs-lib style.
# Callers supply hostName and lib; content generators take the values they
# render (sopsFile, placeholder) as explicit arguments.
{
  hostName,
  lib,
}:
let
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

  mkSelfExcludedPeers = peers: builtins.filter (p: p.name != hostName) peers;

  clusterMesh = mkSelfExcludedPeers clusterPeers;
  meshPeers = mkSelfExcludedPeers (
    builtins.filter (p: builtins.all (h: h.name != p.name) hubPeers) workstationPeers
  );
  isClusterPeer = builtins.any (p: p.name == hostName) clusterPeers;
  isHub = builtins.any (p: p.name == hostName) hubPeers;
  hubUplink = if isHub then mkSelfExcludedPeers hubPeers else hubPeers;

  mkA2aTokenSecretName = peer: "hermes-agent-a2a-token-${peer}";

  mkPeerApiServerKeyName = peer: "hermes-agent-api-server-key-${peer}";

  mkA2aPeerToken = placeholder: peer: "${peer.name}:${placeholder.${mkA2aTokenSecretName peer.name}}";

  mkA2aAgent =
    {
      name,
      capabilities,
      url ? "http://${name}.taila659a.ts.net:9900",
    }:
    {
      inherit capabilities url;
      auth = {
        type = "bearer";
        token = "\${env:A2A_OWN_TOKEN}";
      };
    };
in
rec {
  inherit
    clusterPeers
    workstationPeers
    hubPeers
    peers
    mkA2aTokenSecretName
    mkPeerApiServerKeyName
    ;

  otherPeers = mkSelfExcludedPeers peers;

  a2aTargets =
    if isClusterPeer then
      clusterMesh ++ hubUplink
    else if isHub then
      clusterPeers ++ hubUplink
    else
      meshPeers ++ mkSelfExcludedPeers hubPeers;

  hubTrust = lib.optionals isHub (mkSelfExcludedPeers workstationPeers);

  mkA2aSecrets =
    { sopsFile }:
    builtins.listToAttrs (
      map (peer: lib.nameValuePair (mkA2aTokenSecretName peer.name) { inherit sopsFile; }) peers
      ++ map (peer: lib.nameValuePair (mkPeerApiServerKeyName peer.name) { inherit sopsFile; }) peers
    );

  mkA2aTemplates =
    {
      hostName,
      placeholder,
      otherPeers,
      a2aTargets,
      hubTrust,
    }:
    let
      mkA2aPeerTokens =
        peers: lib.concatStringsSep "," (map (mkA2aPeerToken placeholder) (lib.unique peers));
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
    {
      a2aTargets,
      otherPeers,
    }:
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
