{ inputs, ... }: {
  perSystem = { lib, pkgs, ... }: {
    devenv.shells.default = {
      imports = [
        inputs.devlib.devenvModules.alchemy
        inputs.devlib.devenvModules.git
        inputs.devlib.devenvModules.nix
        inputs.devlib.devenvModules.shell
      ];
      # Pin prek to the last release whose installer writes hook shim files.
      # prek 0.6.1 only registers hook configs via git's config-backend, which
      # the devenv git-hooks verifier rejects: no hook files are created.
      overlays = [
        (final: prev: {
          prek = prev.prek.overrideAttrs (_old: {
            cargoHash = "sha256-qpZQ9aSB2WB6XyHw/57w4BYKNwZ8l2InLyw6bwji3YI=";
            src = final.fetchFromGitHub {
              hash = "sha256-Y26lBMUNaBKRdjHjfuYDBkVSRA5N/cCmIbCJKdynp0E=";
              owner = "j178";
              repo = "prek";
              tag = "v0.5.11";
            };
            version = "0.5.11";
          });
        })
      ];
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
            kaltashar = [ "age139fcg32lmhxupnz5wjex44jur7v7wzf9rttp2grnjmxhukck5dmqsd9zj5" ];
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
            hermesUser = [ "age1tqvj3mczqkknanvapxvxy8n56ek6p4a0awekhvfknnaz0aq6lyssyp63p8" ];
            operatorUsers = [
              "age15q0p74hfmaytga0a3akyedvf8k9fl7kltc9232qs99d8ewdqeu3sq3zqa2"
              "age1y5d3pplv57ys3ryxnttenqec3a4k7ge9zs4x4l7vrclcq0xegclq9yrchp"
              "age1n5vcq3yuhj7c2fyn20xc8xe5e0lyqyefawaa3uqxsdhfd8lssghqwq5wtt"
              "age1u08wvuxrg5d4l0ac04jwyxy9647cuehj9spsxkvgwafngjtunacq2rk9a9"
              "age1nj7vhvrqj9hvqc72lapy7m0qfvrw87kpn3vhym2ln6tmqc3huc2szr0y99"
              "age1ym333vjgl8atclgxau2alugt2j4agl4yachawygdq4nnewuxjcuqu6ullw"
              "age1vm6rs34qztgkn095n5gjjyezx2yn8k7yz8s5cu0q2v7kcejetsnq9u7ha2"
              "age1j06hm00uxqynnc3gpzdzju8rr6e320gcp246rusuxjs2aeukjprssgdgy3"
              "age1q5406vkjstzpr5xvawsc2maz45dhlwuq4xxefujjm8n6gtam3yysy75qqj"
              "age1kk6e3c3knr8swmxpuy2r2ykhhlfapy7meg56r5rp5ufjtu3ztuqs443rvu"
              "age1ydqa8g8gs53zf3dstvv6xfvwkznfkgl4mu3p6xxhyrzgujyyd5psz4v2ud"
              "age1wywjeq6q09yvu4nv73xqq7yhgefejg6csy9dnehrylssfv4nzcrsutu8x4"
            ];
            shikanimeUser = [ "age1vn5a6cluts3ul6ssyfajewyr58htmlqlvfjryd6y9kpjsyvk93cq5p5y73" ];
            nishir = ashira ++ manash ++ nalsha ++ sashina ++ kushira ++ krensha ++ kirvesh ++ tulvash;
            kishar = fushi ++ minish ++ nemishi;
            nishirServers = ashira ++ manash ++ nalsha;
            workstations = kaltashar ++ ishtar ++ nixtar ++ telsha;
            identities = [
              "age1um232l0h8wn9mtha2qf4f4mnf7ucjayvf5qxjvynatmasg8qg5mshekvjl"
              "age1pwl9yz4k4255a4h8qz7lafce8wxhsul0cnqwmr8528fqgujlfshshv3z3g"
            ];
          in
          [
            {
              age = identities ++ shikanimeUser;
              path_regex = "secrets/alchemy.enc.yaml";
            }
            {
              age = kishar ++ identities;
              path_regex = "secrets/clusters/kishar/node.enc.yaml";
            }
            {
              age = identities ++ kishar;
              path_regex = "secrets/clusters/kishar/server.enc.yaml";
            }
            {
              age = identities ++ nishir ++ shikanimeUser;
              path_regex = "secrets/clusters/nishir/node.enc.yaml";
            }
            {
              age = identities ++ nishirServers;
              path_regex = "secrets/clusters/nishir/server.enc.yaml";
            }
            {
              age = ashira ++ identities;
              path_regex = "secrets/hosts/ashira.enc.yaml";
            }
            {
              age = fushi ++ identities;
              path_regex = "secrets/hosts/fushi.enc.yaml";
            }
            {
              age = kirvesh ++ identities;
              path_regex = "secrets/hosts/kirvesh.enc.yaml";
            }
            {
              age = krensha ++ identities;
              path_regex = "secrets/hosts/krensha.enc.yaml";
            }
            {
              age = identities ++ kushira;
              path_regex = "secrets/hosts/kushira.enc.yaml";
            }
            {
              age = identities ++ manash;
              path_regex = "secrets/hosts/manash.enc.yaml";
            }
            {
              age = identities ++ minish;
              path_regex = "secrets/hosts/minish.enc.yaml";
            }
            {
              age = identities ++ nalsha;
              path_regex = "secrets/hosts/nalsha.enc.yaml";
            }
            {
              age = identities ++ nemishi;
              path_regex = "secrets/hosts/nemishi.enc.yaml";
            }
            {
              age = nixtar ++ identities;
              path_regex = "secrets/hosts/nixtar.enc.yaml";
            }
            {
              age = identities ++ sashina;
              path_regex = "secrets/hosts/sashina.enc.yaml";
            }
            {
              age = identities ++ telsha;
              path_regex = "secrets/hosts/telsha.enc.yaml";
            }
            {
              age = tulvash ++ identities;
              path_regex = "secrets/hosts/tulvash.enc.yaml";
            }
            {
              age = identities ++ nixtar ++ shikanimeUser ++ telsha;
              path_regex = "secrets/identities/(gouv|shikanime).enc.yaml";
            }
            {
              age = identities ++ operatorUsers;
              path_regex = "secrets/identities/automata.enc.yaml";
            }
            {
              age = hermesUser ++ identities ++ kishar ++ nishir ++ workstations;
              path_regex = "secrets/shared/machine.enc.yaml";
            }
            {
              age = identities ++ kishar ++ nishir;
              path_regex = "secrets/shared/wifi.enc.yaml";
            }
            {
              age = identities ++ kishar ++ nishir ++ nixtar;
              path_regex = "secrets/users/commander/login.enc.yaml";
            }
            {
              age = identities ++ nixtar;
              path_regex = "secrets/users/meika/login.enc.yaml";
            }
            {
              age = identities ++ nixtar ++ shikanimeUser ++ telsha;
              path_regex = "secrets/users/shikanime/home.enc.yaml";
            }
            {
              age = identities ++ nixtar;
              path_regex = "secrets/users/shikanime/login.enc.yaml";
            }
          ];
      };
      treefmt.config.settings.formatter.oxfmt.options = [ "--no-error-on-unmatched-pattern" ];
    };
  };
}
