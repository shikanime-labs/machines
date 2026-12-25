_:

{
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
      capabilities = [ "command" ];
      hostName = "catbox";
      machineType = "qemu";
      role = "worker";
    }
    {
      capabilities = [
        "build"
        "build-arm"
        "k8s-node"
      ];
      hostName = "fushi";
      machineType = "rpi-4";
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
      role = "workstation";
    }
  ];
}
