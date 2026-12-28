{ buildHermesOfficialPlugin }:

buildHermesOfficialPlugin {
  # Hermes imports every packaged plugin while it looks for model providers. That
  # is too early for the gateway modules this one needs.
  postPatch = ''
    sed -i '/^from \./d' __init__.py
    substituteInPlace __init__.py --replace-fail \
      '    note_installed_legacy_plugins()' \
      '    from .device import register as _register_device
        from .legacy import note_installed_legacy_plugins, standing_aside_for_legacy_push
        from .push import register as _register_push

        note_installed_legacy_plugins()'
  '';
  name = "hermes-mobile-app-connector";
  version = "2.0.5";
}
