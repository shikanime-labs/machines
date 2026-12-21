{
  lib,
  lld,
  rustPlatform,
}:

rustPlatform.buildRustPackage {
  pname = "inference-normalize";
  version = "0.1.0";
  src = lib.sourceByRegex ./. [
    "Cargo\.(toml|lock)"
    "src"
    "src/.*\.rs"
  ];
  cargoLock.lockFile = ./Cargo.lock;
  # nixpkgs rustc links the wasm cdylib with a system lld instead of its bundled one.
  nativeBuildInputs = [ lld ];

  # The host rustc ships the wasm32-unknown-unknown std, so no cross stdenv is needed:
  # only the target flag changes and the build phase replaces the hook that pins the host one.
  buildPhase = ''
    runHook preBuild
    cargo build --release --offline --target wasm32-unknown-unknown
    runHook postBuild
  '';

  # The wasm test binary cannot execute, so the hook's cargo test is replaced by a
  # native run of the same tests.
  checkPhase = ''
    runHook preCheck
    cargo test --offline
    runHook postCheck
  '';

  installPhase = ''
    runHook preInstall
    install -Dm444 target/wasm32-unknown-unknown/release/inference_normalize.wasm $out/plugin.wasm
    runHook postInstall
  '';

  meta = {
    description = "Envoy proxy-wasm filter normalizing inference traffic: strips replayed reasoning fields from chat completion requests and maps out-of-credit errors to 402";
    license = lib.licenses.asl20;
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
}
