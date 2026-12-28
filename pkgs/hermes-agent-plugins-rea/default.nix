{ buildHermesOfficialPlugin }:

buildHermesOfficialPlugin {
  # The plugin has no Python code.
  postPatch = ''
    cp ${./register.py} __init__.py
  '';
  name = "rea";
  version = "0.4.1";
}
