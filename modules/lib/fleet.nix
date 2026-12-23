rec {
  hosts = [
    {
      capabilities = [
        "build"
        "build-x86"
        "k8s-follower"
      ];
      machineType = "beelink-eq14";
      hostName = "ashira";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILxxDA8yBStWRl43qL15IvnKrLRW9Y2KlRAtEnxm4n3X";
      role = "worker";
    }
    {
      capabilities = [
        "command"
        "workstation"
      ];
      machineType = "qemu";
      hostName = "automata";
      role = "hub";
      url = "https://a2a.automata.i.shikanime.studio";
    }
    {
      capabilities = [
        "build"
        "build-arm"
        "k8s-node"
      ];
      machineType = "rpi-4";
      hostName = "fushi";
      role = "worker";
    }
    {
      capabilities = [
        "command"
        "workstation"
      ];
      machineType = "razer-blade-17";
      hostName = "ishtar";
      role = "workstation";
    }
    {
      capabilities = [
        "build-x86"
        "k8s-node"
      ];
      machineType = "minisforum-um880-plus";
      hostName = "kirvesh";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPpQBvmX6mQYcBb/vxPM0CD8Mq4hdi4TbwFYlV2k/d4J";
      role = "worker";
    }
    {
      capabilities = [
        "build-x86"
        "k8s-node"
      ];
      machineType = "minisforum-um880-plus";
      hostName = "krensha";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAID06YlCXQ+cWuncvRRq4dIP20GWLI6eigP2HqI98LPOY";
      role = "worker";
    }
    {
      capabilities = [
        "build-x86"
        "k8s-node"
      ];
      machineType = "minisforum-ms-s1";
      hostName = "kushira";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGFPJ7GiWGH7MpJDlRz2Y+38U9AMnWELE/h7oGO6ec4K";
      role = "worker";
    }
    {
      capabilities = [
        "build"
        "build-x86"
        "k8s-leader"
      ];
      machineType = "beelink-eq14";
      hostName = "manash";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDW8I5803nYCNIKmzXBgfVDYpOJvYH0jg8ht5Djr72eL";
      role = "worker";
    }
    {
      capabilities = [
        "build"
        "build-arm"
        "k8s-node"
      ];
      machineType = "rpi-4";
      hostName = "minish";
      role = "worker";
    }
    {
      capabilities = [
        "build"
        "build-x86"
        "k8s-follower"
      ];
      machineType = "beelink-eq14";
      hostName = "nalsha";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGAFFXlS4bbJnvo2CaPdKPHX2EFyrfF/KHfcwsVgOffE";
      role = "worker";
    }
    {
      capabilities = [
        "build"
        "build-arm"
        "k8s-node"
      ];
      machineType = "rpi-5";
      hostName = "nemishi";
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
      machineType = "razer-blade-17";
      hostName = "nixtar";
      role = "workstation";
    }
    {
      capabilities = [
        "build-x86"
        "k8s-node"
      ];
      machineType = "minisforum-um880-plus";
      hostName = "tulvash";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAPmUq15/ijqOATcV2xdO4H8z8+D4zLGIiulSJXgkKTB";
      role = "worker";
    }
    {
      capabilities = [
        "build-x86"
        "k8s-node"
      ];
      machineType = "minisforum-ms-s1";
      hostName = "sashina";
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIII1QSdrWGafRNTuyBxRhm8NNLG+37Zfk3+i42sUbEB3";
      role = "worker";
    }
    {
      capabilities = [
        "command"
        "workstation"
        "darwin"
      ];
      machineType = "apple-m4-mac-mini";
      hostName = "telsha";
      role = "workstation";
    }
  ];
}
