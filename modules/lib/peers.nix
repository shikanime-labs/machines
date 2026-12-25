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
      hostName,
      capabilities,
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
    { placeholder, peer, ... }: "${peer.hostName}:${placeholder.${mkSopsA2aTokenName peer.hostName}}";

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

  mkSopsA2aApiKeyName = peer: "hermes-agent-api-server-key-${peer}";

  mkSopsA2aSecrets =
    {
      restartUnits ? [ ],
      sopsFile,
      hosts,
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
      hostName,
      owner ? null,
      otherPeers,
      a2aTargets,
      hubTrust,
      placeholder,
      ...
    }:
    let
      ownerAttrs = if owner == null then { } else { inherit owner; };
      mkHermesA2aPeerTokens =
        peers:
        lib.concatStringsSep "," (
          map (peer: mkHermesA2aPeerToken { inherit placeholder peer; }) (lib.unique peers)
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
    {
      hermes-agent-a2a-env = {
        content = ''
          A2A_PORT=9900
          A2A_AGENT_NAME=${hostName}
          A2A_OWN_TOKEN=${placeholder.${mkSopsA2aTokenName hostName}}
          A2A_PEER_TOKENS=${mkHermesA2aPeerTokens otherPeers}
          A2A_TRUSTED_PEERS=${mkHermesA2aTrustedPeers (a2aTargets ++ hubTrust)}
        '';
      }
      // ownerAttrs;
      hermes-agent-env = {
        content = ''
          API_SERVER_ENABLED=true
          API_SERVER_KEY=${placeholder.${mkSopsA2aApiKeyName hostName}}
        '';
      }
      // ownerAttrs;
      hermes-agent-peer-keys-env = {
        content = toString (mkHermesPeerKeyEnvs otherPeers);
      }
      // ownerAttrs;
    };

  mkSopsA2aTokenName = peer: "hermes-agent-a2a-token-${peer}";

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
          "github-token"
          "hermes-agent-desktop-token"
          "hermes-agent-sks-api-key"
        ]
    );

  mkSopsGatewayTemplates =
    {
      owner ? null,
      placeholder,
    }:
    let
      ownerAttrs = lib.optionalAttrs (owner != null) { inherit owner; };
    in
    {
      github-hosts = {
        content = ''
          github.com:
            oauth_token: ${placeholder."github-token"}
        '';
      }
      // ownerAttrs;
      hermes-agent-desktop-token-env = {
        content = ''
          HERMES_DASHBOARD_SESSION_TOKEN=${placeholder."hermes-agent-desktop-token"}
        '';
      }
      // ownerAttrs;
      hermes-agent-providers-env = {
        content = ''
          SKS_API_KEY=${placeholder."hermes-agent-sks-api-key"}
          GITHUB_TOKEN=${placeholder."github-token"}
        '';
      }
      // ownerAttrs;
    };

  otherPeers = { hostName, hosts, ... }: withoutSelf hostName hosts;
  withoutSelf = hostName: builtins.filter (peer: !isSelf hostName peer);
}
