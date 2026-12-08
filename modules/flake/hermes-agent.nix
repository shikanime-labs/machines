inputs: system: {
  services.hermes-agent = {
    extraPlugins = [
      inputs.self.packages.${system}.hermes-plugin-hermes-mobile-app-connector
      inputs.self.packages.${system}.hermes-plugin-honcho
      inputs.self.packages.${system}.hermes-plugin-lcm
      inputs.self.packages.${system}.hermes-plugin-memory-wiki
      inputs.self.packages.${system}.hermes-plugin-ponytail
    ];
    package = inputs.self.packages.${system}.hermes-agent;
  };
}
