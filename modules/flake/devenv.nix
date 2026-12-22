{ inputs, ... }:

{
  perSystem =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      toml = pkgs.formats.toml { };
    in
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

              automata = [ "age1etnd6hnt6776vqsnadny72t55whnlav8xp8e7rx3fd4lz7ms8dfsjsrnul" ];
              vorsha = [ "age1dgjsk5fgg3dep2e4e8t0d39ed9ypqrhupxtjkt79xd3vgfwfjqqqyvpegj" ];
              silven = [ "age18wjg2hdu7ck2qw5nrsaef9803t35awecxld36700ffzxns23myusn58w03" ];
              dulva = [ "age1djaj0umt5mk7ge0c6wfkyx2v5w5ljp3unug9pqr0anakauw5cytsvjderc" ];
              hermesUser = [ "age1tqvj3mczqkknanvapxvxy8n56ek6p4a0awekhvfknnaz0aq6lyssyp63p8" ];
              nishirUser = [ "age1gw9kq2eyd4md0w8zsedm0vmqkzhzfs2jqyc3kmzlfqg9vdngtpass3hhtx" ];

              shikanime = [ "age1vn5a6cluts3ul6ssyfajewyr58htmlqlvfjryd6y9kpjsyvk93cq5p5y73" ];

              nishir = ashira ++ fushi ++ manash ++ minish ++ nalsha ++ nemishi ++ sashina ++ kushira;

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
                age = identities ++ nishir ++ workstations;
              }
              {
                path_regex = "secrets/fushi.enc.yaml";
                age = fushi ++ identities;
              }
              {
                path_regex = "secrets/machine.enc.yaml";
                age = automata ++ hermesUser ++ identities ++ nishir ++ workstations;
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
                age = automata ++ identities;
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
                age = identities ++ shikanime;
              }
              {
                path_regex = "secrets/sashina.enc.yaml";
                age = identities ++ sashina;
              }
              {
                path_regex = "secrets/kushira.enc.yaml";
                age = identities ++ kushira;
              }
              {
                path_regex = "secrets/dulva.enc.yaml";
                age = dulva ++ identities;
              }
              {
                path_regex = "secrets/silven.enc.yaml";
                age = silven ++ identities;
              }
              {
                path_regex = "secrets/vorsha.enc.yaml";
                age = vorsha ++ identities;
              }
              {
                path_regex = "secrets/telsha.enc.yaml";
                age = identities ++ telsha;
              }
              {
                path_regex = "secrets/wifi.enc.yaml";
                age = identities ++ nishir;
              }
            ];
        };

        treefmt.config.programs.typos.configFile =
          let
            configFile = toml.generate "typos.toml" { default.extend-words.facter = "facter"; };
          in
          toString configFile;
      };
    };
}
