{ buildHermesOfficialPlugin }:

buildHermesOfficialPlugin {
  # Hermes recognizes a packaged model provider by this name in its source.
  postPatch = ''
    substituteInPlace __init__.py \
      --replace-fail 'from providers import register_provider' \
        'from providers import ProviderProfile, register_provider'
  '';
  name = "google";
  version = "1.2.2";
}
