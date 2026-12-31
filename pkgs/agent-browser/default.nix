{ agent-browser, stdenv }:

if stdenv.hostPlatform.isLinux && stdenv.hostPlatform.isAarch64 then
  agent-browser.overrideAttrs (previousAttrs: {
    patches = (previousAttrs.patches or [ ]) ++ [ ./install-ca-cert-linux-arm64.patch ];
  })
else
  agent-browser
