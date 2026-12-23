{ inputs, ... }:

{
  perSystem =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      devenv.shells.default = {
        imports = [
          inputs.devlib.devenvModules.git
          inputs.devlib.devenvModules.nix
          inputs.devlib.devenvModules.opentofu
          inputs.devlib.devenvModules.shell
          inputs.devlib.devenvModules.shikanime
          inputs.identities.devenvModules.default
        ];
        identities = {
          enable = true;
          nixtar.enable = true;
          telsha.enable = true;
        };

        github = {
          settings.workflows = {
            integration = {
              jobs.skaffold = {
                needs = [ "nix" ];
                secrets.CACHIX_AUTH_TOKEN = "\${{ secrets.CACHIX_AUTH_TOKEN }}";
              };
              on.workflow_call.secrets.CACHIX_AUTH_TOKEN.required = lib.mkDefault true;
            };

            release = {
              jobs.skaffold = {
                needs = [ "nix" ];
                secrets.CACHIX_AUTH_TOKEN = "\${{ secrets.CACHIX_AUTH_TOKEN }}";
              };
              on.workflow_call.secrets.CACHIX_AUTH_TOKEN.required = lib.mkDefault true;
            };

            skaffold.on.workflow_call.secrets.CACHIX_AUTH_TOKEN.required = lib.mkDefault true;
          };

          workflows.skaffold = {
            enable = true;
            settings.setup-nix = {
              cachix-auth-token = "\${{ secrets.CACHIX_AUTH_TOKEN }}";
              extra-platforms = "arm64";
            };
          };
        };

        packages =
          with pkgs;
          [
            age
            skaffold
            inputs.wharf.packages.${pkgs.system}.default
          ]
          ++ lib.optional stdenv.hostPlatform.isLinux nixos-facter;

        sops = {
          enable = true;
          settings.creation_rules =
            let
              ashira = [ "age1mel902ydxqv4yh798t5en336am9zwykapy8rtfvq4yprzr79t5wqzxe8ph" ];
              nixtar = [ "age16tla3k0j70er5q526nrt6kqzzw7ds62dazlsknjxuhp7q4yq3ydqhxv8gy" ];
              fushi = [ "age1fm9p4r5mug9rwk9puz7enpqap5xcrqeku6wp7atsajher559hads5wg03y" ];
              ishtar = [ "age1m2z62rwhkldycej2ljggv9zfgp79xzzhdvkv7z8ajfhkrepxyvxsr3pgea" ];
              manash = [ "age1f4yuh4j3gqafjduusfpxz3na9xtwth9s6gznq043mfex0zglp5jqkkdm64" ];
              minish = [ "age1a4y27yc3tarlju7vg0lugnvs933wmk4hnw0udrn4499mts04qd0qvu7c3u" ];
              nalsha = [ "age1evzl6xw2n96l2xyy7jed3zlv6d4jpmytp47rpp39pjju08tep4mqqa2au5" ];
              nemishi = [ "age100a2hcnme4ms38zpmwdl4thtngtx8hlcx5suy5ggrum0jud57u3q5m4faw" ];
              telsha = [ "age1eak84xcr44yfqsg843rfu2xajxsyvjwh67a630htpnd0scy7yu5szjfh8d" ];
              sashina = [ "age1jlcz9e0gznqzc6a3l3x0cu76l7v9vmwjuf489lxwncvgll7g8v0sjwa50d" ];
              kushira = [ "age1c6g7vw6zn6mnjxxwyhpjl5usv5crwlj54fhe9djqgu2yzh5u2amsa6tu3v" ];
              krensha = [ "age1t7cpsjvxpmumytcy2s3uwsyqw76xu9sjxzdwccnl46d80r5fm9msqrttxl" ];
              kirvesh = [ "age1s04jts35dq6xws7czxz7mamppdfszhft8p7h75ufpkm6zzvws3xsnkaqy9" ];
              tulvash = [ "age1kx4u2pletaeycqxph9jtelrgfr0ykc3y8e7gcvl07c33lqd32c2qtx5rkn" ];

              automata = [ "age1etnd6hnt6776vqsnadny72t55whnlav8xp8e7rx3fd4lz7ms8dfsjsrnul" ];
              hermesUser = [ "age1tqvj3mczqkknanvapxvxy8n56ek6p4a0awekhvfknnaz0aq6lyssyp63p8" ];
              nishirUser = [ "age1gw9kq2eyd4md0w8zsedm0vmqkzhzfs2jqyc3kmzlfqg9vdngtpass3hhtx" ];
              shikanimeUser = [ "age1vn5a6cluts3ul6ssyfajewyr58htmlqlvfjryd6y9kpjsyvk93cq5p5y73" ];

              operatorUsers = [
                "age1yzt4anyy6maj8z5heykam54s359gy7jadx8v3ke6vsjzzdlp0yjqm7pm28"
                "age15q0p74hfmaytga0a3akyedvf8k9fl7kltc9232qs99d8ewdqeu3sq3zqa2"
                "age1y5d3pplv57ys3ryxnttenqec3a4k7ge9zs4x4l7vrclcq0xegclq9yrchp"
                "age1n5vcq3yuhj7c2fyn20xc8xe5e0lyqyefawaa3uqxsdhfd8lssghqwq5wtt"
                "age1u08wvuxrg5d4l0ac04jwyxy9647cuehj9spsxkvgwafngjtunacq2rk9a9"
                "age1nj7vhvrqj9hvqc72lapy7m0qfvrw87kpn3vhym2ln6tmqc3huc2szr0y99"
                "age1ym333vjgl8atclgxau2alugt2j4agl4yachawygdq4nnewuxjcuqu6ullw"
                "age1vm6rs34qztgkn095n5gjjyezx2yn8k7yz8s5cu0q2v7kcejetsnq9u7ha2"
                "age1j06hm00uxqynnc3gpzdzju8rr6e320gcp246rusuxjs2aeukjprssgdgy3"
                "age1q5406vkjstzpr5xvawsc2maz45dhlwuq4xxefujjm8n6gtam3yysy75qqj"
              ];

              nishir = ashira ++ manash ++ nalsha ++ sashina ++ kushira ++ krensha ++ kirvesh ++ tulvash;

              kishar = fushi ++ minish ++ nemishi;

              workstations = ishtar ++ nixtar ++ telsha;

              identities =
                config.devenv.shells.default.identities.nixtar.ageKeys
                ++ config.devenv.shells.default.identities.telsha.ageKeys;
            in
            [
              {
                path_regex = "secrets/ashira.enc.yaml";
                age = ashira ++ identities;
              }
              {
                path_regex = "secrets/builder.enc.yaml";
                age = identities ++ kishar ++ nishir ++ workstations;
              }
              {
                path_regex = "secrets/fushi.enc.yaml";
                age = fushi ++ identities;
              }
              {
                path_regex = "secrets/machine.enc.yaml";
                age = automata ++ hermesUser ++ identities ++ kishar ++ nishir ++ workstations;
              }
              {
                path_regex = "secrets/manash.enc.yaml";
                age = identities ++ manash;
              }
              {
                path_regex = "secrets/minish.enc.yaml";
                age = identities ++ minish;
              }
              {
                path_regex = "secrets/nalsha.enc.yaml";
                age = identities ++ nalsha;
              }
              {
                path_regex = "secrets/nemishi.enc.yaml";
                age = identities ++ nemishi;
              }
              {
                path_regex = "secrets/automata.enc.yaml";
                age = automata ++ identities ++ operatorUsers;
              }
              {
                path_regex = "secrets/nixtar.enc.yaml";
                age = nixtar ++ identities;
              }
              {
                path_regex = "secrets/nishir.enc.yaml";
                age = identities ++ nishir ++ nishirUser;
              }
              {
                path_regex = "secrets/shikanime.enc.yaml";
                age = identities ++ shikanimeUser;
              }
              {
                path_regex = "secrets/sashina.enc.yaml";
                age = identities ++ sashina;
              }
              {
                path_regex = "secrets/kishar.enc.yaml";
                age = kishar ++ identities;
              }
              {
                path_regex = "secrets/kushira.enc.yaml";
                age = identities ++ kushira;
              }
              {
                path_regex = "secrets/tulvash.enc.yaml";
                age = tulvash ++ identities;
              }
              {
                path_regex = "secrets/kirvesh.enc.yaml";
                age = kirvesh ++ identities;
              }
              {
                path_regex = "secrets/krensha.enc.yaml";
                age = krensha ++ identities;
              }
              {
                path_regex = "secrets/telsha.enc.yaml";
                age = identities ++ telsha;
              }
              {
                path_regex = "secrets/wifi.enc.yaml";
                age = identities ++ kishar ++ nishir;
              }
            ];
        };

      };
    };
}
