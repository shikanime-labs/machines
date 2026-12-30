{ lib, ... }:

rec {
  a2aTargets =
    { hostName, hosts, ... }:
    let
      self = lib.findFirst (peer: isSelf hostName peer) null hosts;
      hubs = builtins.filter isHub hosts;
      workers = builtins.filter isWorker hosts;
      workstations = builtins.filter isWorkstation hosts;
    in
    if self != null && isHub self then
      workers ++ withoutSelf hostName hubs
    else if self != null && isWorker self then
      withoutSelf hostName workers ++ withoutSelf hostName hubs
    else
      withoutSelf hostName workstations ++ withoutSelf hostName hubs;
  hubTrust =
    { hostName, hosts, ... }:
    let
      self = lib.findFirst (peer: isSelf hostName peer) null hosts;
    in
    lib.optionals (self != null && isHub self) (
      withoutSelf hostName (builtins.filter isWorkstation hosts)
    );
  isHub = peer: peer.role == "hub";
  isSelf = hostName: peer: peer.hostName == hostName;
  isWorker = peer: peer.role == "worker";
  isWorkstation = peer: peer.role == "workstation";
  mkHermesA2aAgent =
    {
      capabilities,
      hostName,
      url ? "https://${hostName}.taila659a.ts.net:9900",
      ...
    }:
    {
      inherit capabilities url;
      auth = {
        token = "\${env:A2A_OWN_TOKEN}";
        type = "bearer";
      };
    };
  mkHermesA2aAgents =
    targets:
    builtins.listToAttrs (map (peer: lib.nameValuePair peer.hostName (mkHermesA2aAgent peer)) targets);
  mkHermesA2aPeerToken =
    { peer, placeholder, ... }: "${peer.hostName}:${placeholder.${mkSopsA2aTokenName peer.hostName}}";
  mkHermesA2aSettings = { a2aTargets, otherPeers, ... }: {
    a2a_agents = mkHermesA2aAgents a2aTargets;
    bot_peers = mkHermesBotPeers otherPeers;
    platforms.a2a.enabled = true;
  };
  mkHermesBotPeers =
    targets:
    builtins.listToAttrs (
      map (
        peer: lib.nameValuePair peer.hostName { url = "https://${peer.hostName}.taila659a.ts.net:8642"; }
      ) targets
    );
  mkHermesEnv = { owner, templates }: [
    (mkSopsEnvPath {
      inherit owner templates;
      name = "hermes-agent-inference";
    })
  ];
  mkHermesEnvTemplates =
    { owner, placeholder }:
    mkSopsEnvTemplates {
      inherit owner;
      contents.hermes-agent-inference = ''
        INFERENCE_API_KEY=${placeholder."hermes-agent-inference-api-key"}
      '';
    };
  mkHermesGatewayEnv =
    { owner, templates }:
    map (name: mkSopsEnvPath { inherit name owner templates; }) [
      "hermes-agent"
      "hermes-agent-a2a"
      "hermes-agent-desktop"
      "hermes-agent-github"
      "hermes-agent-peer"
    ];
  mkHermesGatewayEnvTemplates =
    {
      hostName,
      hosts,
      owner,
      placeholder,
    }:
    mkSopsA2aTemplates {
      inherit hostName owner placeholder;
      a2aTargets = a2aTargets { inherit hostName hosts; };
      hubTrust = hubTrust { inherit hostName hosts; };
      otherPeers = otherPeers { inherit hostName hosts; };
    }
    // mkHermesEnvTemplates { inherit owner placeholder; }
    // mkSopsEnvTemplates {
      inherit owner;
      contents = {
        hermes-agent-desktop = ''
          HERMES_DASHBOARD_SESSION_TOKEN=${placeholder."hermes-agent-desktop-token"}
        '';
        hermes-agent-github = ''
          GITHUB_TOKEN=${placeholder."hermes-agent-github-token"}
        '';
      };
    };
  mkSopsA2aApiKeyName = peer: "hermes-agent-api-server-key-${peer}";
  mkSopsA2aSecrets =
    {
      hosts,
      restartUnits ? [ ],
      sopsFile,
      ...
    }:
    let
      secret =
        name:
        lib.nameValuePair name (
          { }
          // lib.optionalAttrs (sopsFile != null) { inherit sopsFile; }
          // lib.optionalAttrs (restartUnits != [ ]) { inherit restartUnits; }
        );
    in
    builtins.listToAttrs (
      map (peer: secret (mkSopsA2aTokenName peer.hostName)) hosts
      ++ map (peer: secret (mkSopsA2aApiKeyName peer.hostName)) hosts
    );
  mkSopsA2aTemplates =
    {
      a2aTargets,
      hostName,
      hubTrust,
      otherPeers,
      owner,
      placeholder,
      ...
    }:
    let
      mkHermesA2aPeerTokens =
        peers:
        lib.concatStringsSep "," (
          map (peer: mkHermesA2aPeerToken { inherit peer placeholder; }) (lib.unique peers)
        );
      mkHermesA2aTrustedPeers = peers: lib.concatStringsSep "," (map (p: p.hostName) (lib.unique peers));
      mkHermesPeerKeyEnvs =
        peers:
        lib.concatStringsSep "\n" (
          map (
            peer:
            "HERMES_PEER_${lib.toUpper peer.hostName}_KEY=${placeholder.${mkSopsA2aApiKeyName peer.hostName}}"
          ) peers
        );
    in
    mkSopsEnvTemplates {
      inherit owner;
      contents = {
        hermes-agent = ''
          API_SERVER_ENABLED=true
          API_SERVER_KEY=${placeholder.${mkSopsA2aApiKeyName hostName}}
        '';
        hermes-agent-a2a = ''
          A2A_PORT=9900
          A2A_AGENT_NAME=${hostName}
          A2A_OWN_TOKEN=${placeholder.${mkSopsA2aTokenName hostName}}
          A2A_PEER_TOKENS=${mkHermesA2aPeerTokens otherPeers}
          A2A_TRUSTED_PEERS=${mkHermesA2aTrustedPeers (a2aTargets ++ hubTrust)}
        '';
        hermes-agent-peer = toString (mkHermesPeerKeyEnvs otherPeers);
      };
    };
  mkSopsA2aTokenName = peer: "hermes-agent-a2a-token-${peer}";
  mkSopsEnvName = { name, owner }: "${name}-${owner}-env";
  mkSopsEnvPath =
    {
      name,
      owner,
      templates,
    }:
    templates.${mkSopsEnvName { inherit name owner; }}.path;
  mkSopsEnvTemplates =
    { contents, owner }:
    lib.mapAttrs' (
      name: content: lib.nameValuePair (mkSopsEnvName { inherit name owner; }) { inherit content owner; }
    ) contents;
  mkSopsGatewaySecrets =
    {
      restartUnits ? [ ],
      sopsFile,
    }:
    builtins.listToAttrs (
      map
        (
          name:
          lib.nameValuePair name (
            { }
            // lib.optionalAttrs (sopsFile != null) { inherit sopsFile; }
            // lib.optionalAttrs (restartUnits != [ ]) { inherit restartUnits; }
          )
        )
        [
          "hermes-agent-desktop-token"
          "hermes-agent-inference-api-key"
          "hermes-agent-github-token"
        ]
    );
  otherPeers = { hostName, hosts, ... }: withoutSelf hostName hosts;
  withoutSelf = hostName: builtins.filter (peer: !isSelf hostName peer);
}
