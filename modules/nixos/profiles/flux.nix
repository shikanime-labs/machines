{
  services.rke2.autoDeployCharts = {
    flux = {
      createNamespace = true;
      extraFieldDefinitions.spec.failurePolicy = "abort";
      hash = "sha256-A7ojoUGwSKt+Vi+kFFroNroUxrJzHdLdbrYidHgg8gs=";
      name = "flux-instance";
      repo = "oci://ghcr.io/controlplaneio-fluxcd/charts/flux-instance";
      targetNamespace = "flux-system";
      version = "0.46.0";
    };
    flux-operator = {
      createNamespace = true;
      extraFieldDefinitions.spec.failurePolicy = "abort";
      hash = "sha256-gt8bZ5oLw05lbUXGTzf6NBppAVuuKl9L9LH4jeROpkM=";
      name = "flux-operator";
      repo = "oci://ghcr.io/controlplaneio-fluxcd/charts/flux-operator";
      targetNamespace = "flux-system";
      version = "0.46.0";
    };
  };
}
