{ inputs, ... }: {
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
          inputs.devlib.devenvModules.alchemy
          inputs.devlib.devenvModules.git
          inputs.devlib.devenvModules.nix
          inputs.devlib.devenvModules.shell
          inputs.identities.devenvModules.default
        ];
        identities = {
          enable = true;
          nixtar.enable = true;
          telsha.enable = true;
        };
        # Pin prek to the last release whose installer writes hook shim files.
        # prek 0.6.1 only registers hook configs via git's config-backend, which
        # the devenv git-hooks verifier rejects: no hook files are created.
        overlays = [
          (final: prev: {
            prek = prev.prek.overrideAttrs (_old: {
              version = "0.5.11";
              src = final.fetchFromGitHub {
                owner = "j178";
                repo = "prek";
                tag = "v0.5.11";
                hash = "sha256-Y26lBMUNaBKRdjHjfuYDBkVSRA5N/cCmIbCJKdynp0E=";
              };
              cargoHash = "sha256-qpZQ9aSB2WB6XyHw/57w4BYKNwZ8l2InLyw6bwji3YI=";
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
              shikanimeUser = [ "age1vn5a6cluts3ul6ssyfajewyr58htmlqlvfjryd6y9kpjsyvk93cq5p5y73" ];
              nishir = ashira ++ manash ++ nalsha ++ sashina ++ kushira ++ krensha ++ kirvesh ++ tulvash;
              kishar = fushi ++ minish ++ nemishi;
              nishirServers = ashira ++ manash ++ nalsha;
              workstations = kaltashar ++ ishtar ++ nixtar ++ telsha;
              identities =
                config.devenv.shells.default.identities.nixtar.ageKeys
                ++ config.devenv.shells.default.identities.telsha.ageKeys;
            in
            [
              {
                age = ashira ++ identities;
                path_regex = "secrets/ashira.enc.yaml";
              }
              {
                age = identities ++ kishar ++ nishir ++ workstations;
                path_regex = "secrets/builder.enc.yaml";
              }
              {
                age = identities ++ kishar ++ nishir ++ nixtar;
                path_regex = "secrets/commander.enc.yaml";
              }
              {
                age = fushi ++ identities;
                path_regex = "secrets/fushi.enc.yaml";
              }
              {
                age = hermesUser ++ identities ++ kishar ++ nishir ++ workstations;
                path_regex = "secrets/machine.enc.yaml";
              }
              {
                age = identities ++ manash;
                path_regex = "secrets/manash.enc.yaml";
              }
              {
                age = identities ++ nixtar;
                path_regex = "secrets/meika.enc.yaml";
              }
              {
                age = identities ++ minish;
                path_regex = "secrets/minish.enc.yaml";
              }
              {
                age = identities ++ nalsha;
                path_regex = "secrets/nalsha.enc.yaml";
              }
              {
                age = identities ++ nemishi;
                path_regex = "secrets/nemishi.enc.yaml";
              }
              {
                age = nixtar ++ identities;
                path_regex = "secrets/nixtar.enc.yaml";
              }
              {
                age = identities ++ nixtar;
                path_regex = "secrets/nixtar/shikanime.enc.yaml";
              }
              {
                age = identities ++ nishir ++ shikanimeUser;
                path_regex = "secrets/nishir.enc.yaml";
              }
              {
                age = identities ++ nishirServers;
                path_regex = "secrets/nishir/server.enc.yaml";
              }
              {
                age = identities ++ shikanimeUser;
                path_regex = "secrets/shikanime.enc.yaml";
              }
              {
                age = identities ++ sashina;
                path_regex = "secrets/sashina.enc.yaml";
              }
              {
                age = kishar ++ identities;
                path_regex = "secrets/kishar.enc.yaml";
              }
              {
                age = identities ++ kishar;
                path_regex = "secrets/kishar/server.enc.yaml";
              }
              {
                age = identities ++ kushira;
                path_regex = "secrets/kushira.enc.yaml";
              }
              {
                age = tulvash ++ identities;
                path_regex = "secrets/tulvash.enc.yaml";
              }
              {
                age = kirvesh ++ identities;
                path_regex = "secrets/kirvesh.enc.yaml";
              }
              {
                age = krensha ++ identities;
                path_regex = "secrets/krensha.enc.yaml";
              }
              {
                age = identities ++ telsha;
                path_regex = "secrets/telsha.enc.yaml";
              }
              {
                age = identities ++ kishar ++ nishir;
                path_regex = "secrets/wifi.enc.yaml";
              }
            ];
        };

        treefmt.config.settings.formatter.oxfmt.options = [ "--no-error-on-unmatched-pattern" ];
      };
    };
}
