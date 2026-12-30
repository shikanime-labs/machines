_: {
  hosts = [
    {
      capabilities = [
        "build"
        "build-x86"
        "k8s-follower"
      ];
      hostName = "ashira";
      machineType = "beelink-eq14";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILxxDA8yBStWRl43qL15IvnKrLRW9Y2KlRAtEnxm4n3X";
      role = "worker";
    }
    {
      capabilities = [
        "command"
        "workstation"
      ];
      hostName = "automata";
      machineType = "kubernetes";
      role = "hub";
      url = "https://a2a.automata.i.shikanime.studio";
    }
    {
      capabilities = [
        "build"
        "build-arm"
        "k8s-node"
      ];
      hostName = "fushi";
      machineType = "rpi-4";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILrDoPfjV+jRuGXdsc+TlgaL/+eO9pPqav6SG+tl1nPC";
      role = "worker";
    }
    {
      capabilities = [
        "command"
        "workstation"
      ];
      hostName = "ishtar";
      machineType = "razer-blade-17";
      role = "workstation";
    }
    {
      capabilities = [
        "build-x86"
        "k8s-node"
      ];
      hostName = "kirvesh";
      machineType = "minisforum-um880-plus";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPpQBvmX6mQYcBb/vxPM0CD8Mq4hdi4TbwFYlV2k/d4J";
      role = "worker";
    }
    {
      capabilities = [
        "build-x86"
        "k8s-node"
      ];
      hostName = "krensha";
      machineType = "minisforum-um880-plus";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAID06YlCXQ+cWuncvRRq4dIP20GWLI6eigP2HqI98LPOY";
      role = "worker";
    }
    {
      capabilities = [
        "build-x86"
        "k8s-node"
      ];
      hostName = "kushira";
      machineType = "minisforum-ms-s1";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGFPJ7GiWGH7MpJDlRz2Y+38U9AMnWELE/h7oGO6ec4K";
      role = "worker";
    }
    {
      capabilities = [
        "build"
        "build-x86"
        "k8s-leader"
      ];
      hostName = "manash";
      machineType = "beelink-eq14";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDW8I5803nYCNIKmzXBgfVDYpOJvYH0jg8ht5Djr72eL";
      role = "worker";
    }
    {
      capabilities = [
        "build"
        "build-arm"
        "k8s-node"
      ];
      hostName = "minish";
      machineType = "rpi-4";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFWXSOEAx3pEzeoaqKV4gCCEVK3do+f2oJWlL++lGA/N";
      role = "worker";
    }
    {
      capabilities = [
        "build"
        "build-x86"
        "k8s-follower"
      ];
      hostName = "nalsha";
      machineType = "beelink-eq14";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGAFFXlS4bbJnvo2CaPdKPHX2EFyrfF/KHfcwsVgOffE";
      role = "worker";
    }
    {
      capabilities = [
        "build"
        "build-arm"
        "k8s-node"
      ];
      hostName = "nemishi";
      machineType = "rpi-5";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICBOdB8OJb/vSIqr00aI0m0Lg5ftQQKwby7VB9h+Rozh";
      role = "worker";
    }
    {
      capabilities = [
        "graphical"
        "media"
        "nvidia"
        "k8s-leader"
      ];
      hostName = "nixtar";
      machineType = "razer-blade-17";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICcKKPtgEbbRsCsnDME9fmIeJqSxdu2ZmhEb0mXEt1eD";
      role = "workstation";
    }
    {
      capabilities = [
        "build-x86"
        "k8s-node"
      ];
      hostName = "tulvash";
      machineType = "minisforum-um880-plus";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAPmUq15/ijqOATcV2xdO4H8z8+D4zLGIiulSJXgkKTB";
      role = "worker";
    }
    {
      capabilities = [
        "build-x86"
        "k8s-node"
      ];
      hostName = "sashina";
      machineType = "minisforum-ms-s1";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIII1QSdrWGafRNTuyBxRhm8NNLG+37Zfk3+i42sUbEB3";
      role = "worker";
    }
    {
      capabilities = [
        "command"
        "workstation"
        "darwin"
      ];
      hostName = "telsha";
      machineType = "apple-m4-mac-mini";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILmwLQTOTFjUWdmuvCvWP4/gULGZRNvBQEytBpSj79ig";
      role = "workstation";
    }
  ];
  services = [
    {
      hostName = "copyparty.i.shikanime.studio";
      publicKey = "ecdsa-sha2-nistp384 AAAAE2VjZHNhLXNoYTItbmlzdHAzODQAAAAIbmlzdHAzODQAAABhBP0d2WVQk5GJZv8IojLWaIdsreRl8sxZR140jAXd7yNrJM5GSJQhxk4Ro85tnXDSYTzddS3CuQv8RWoJJy3A0ZhOu2IN/6XGTEofdN4bzIw0dTZ8GogOXAy54x554go5hQ==";
    }
    {
      hostName = "forgejo.i.shikanime.studio";
      publicKey = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQDV2H0fsRkSObaGCWEobbfBxhNEMHXRzPhv0D/dv8UmrjkvNaLp75XcmKf/ue4qtIo8rirMeisU0NH076fi9j94EaZlSB9FKhtvYHBnkO+yySdu0YdeKpS7qEM8j0Pkd7Momv4fDJwPDwwu4LN5ukj8rEqZtKF2VET8C3JyPbarECKy+2XSu02qIbZB18B9JzFBpfGmOjjXPvhpjYSjPVMReWC3n3d39ZdbVhP4rzDDquvIyii0bkHBd1anY/JimlRGxaUypDlG/tizAtIxyqWQBXRCHNOVHi4roAgsH+ehKyMLfL9kOlroUOkkg404cLICXqsLIqk2bFAY29E6Ww2tO++EFdO8pdXwU9krfpPGXpFMxpQtIqR0Y6E34v52g91S2WJyL58FSU/CXiUaznq1AInG3BCkbM/Di3beEg7zFTngK56CaHftxApj2Td/pMueH6GXe/flinCsHOa11PRr/a+WQvFh6oIVj7E82ylTMA/He3ZO/s9cOdwJEIttpafxcbUVtU5Mc/ch8nJWcJqRJNKKsYIYcQ2mOTln5DF/jYsavJwOTX2j6cYnhEiipW67orFLCZxPYtAJJ3yrCgJCi7l6jeXjR4cLz8rc0sf/hbJEXY+MTWsYNdzG06Pi1y9OwGpg/TtEmWfaUouEUVqC3dvv+Sq4oTuqGGIQlihIQQ==";
    }
    {
      hostName = "github.com";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";
    }
  ];
}
