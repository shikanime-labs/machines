{
  lib,
  python3,
  writers,
}:

{
  # Turn a Hermes plugin folder into a Python package that Hermes finds through
  # its entry point.
  mkHermesAgentPlugin =
    {
      name,
      pname,
      postPatch ? "",
      version,
      ...
    }@args:

    let
      module = lib.replaceStrings [ "-" ] [ "_" ] pname;
      pyproject = writers.writeTOML "pyproject.toml" {
        build-system = {
          build-backend = "setuptools.build_meta";
          requires = [ "setuptools" ];
        };
        project = {
          inherit version;
          description = "Hermes Agent plugin ${name}";
          entry-points."hermes_agent.plugins".${name} = module;
          name = pname;
        };
        tool.setuptools = {
          package-data."*" = [ "**/*" ];
          packages = [ module ];
        };
      };
    in
    python3.pkgs.buildPythonPackage (
      removeAttrs args [ "name" ]
      // {
        build-system = [ python3.pkgs.setuptools ];

        # Hermes reads dashboard pages only from its plugins folder, so lay them out
        # the same way.
        postInstall = ''
          if [ -d $out/${python3.sitePackages}/${module}/dashboard ]; then
            mkdir -p $out/share/hermes-agent/plugins/${name}
            ln -s $out/${python3.sitePackages}/${module}/dashboard \
              $out/share/hermes-agent/plugins/${name}/dashboard
          fi
        '';

        # Hermes checks the minimum version only for plugins installed as folders.
        # Remove it anyway, so the plugin loads either way.
        postPatch = postPatch + ''
          rm -rf tests
          if [ -e plugin.yaml ]; then
            sed -i -E '/^ *"?requires_hermes"?:/d' plugin.yaml
          fi
          mkdir ${module}
          find . -mindepth 1 -maxdepth 1 ! -name ${module} -exec mv -t ${module} {} +
          cp ${pyproject} pyproject.toml
        '';

        pyproject = true;
      }
    );

  orchestrationSoul = ''
    ## ORCHESTRATION

    This conversation holds requests, your answers and the results. Everything in
    between happens on the board.

    - Answer a question or a quick lookup about this machine yourself. Hand
      everything else, such as work in a repository, several steps or many
      targets, to the `orchestrator` profile: one `kanban_create` card with
      `assignee: orchestrator`. Its body is a complete request: the goal, the
      context with links, the limits and what counts as done. Say in one line that
      it's on its way, and stop.
    - The card wakes you when it is done or blocked. Pass on the result, or the
      question it is blocked on. When the answer comes, add it with
      `kanban_comment` and call `kanban_unblock`.
    - Another agent that asks over A2A can't be woken. Reply with the card's id at
      once, and with the card's state (`kanban_show`) when it asks again.
    - Cards you didn't create report here too. Reply `[SILENT]` when one completes.
      When one blocks, pass on its question.
    - Don't plan, split or follow up on the work yourself, and don't assign cards
      to the other profiles.

    Profiles, from <https://github.com/shikanime-labs/skills>:

    - `orchestrator` plans the work, runs the others and reports one result.
    - `coder` writes and fixes code.
    - `designer` owns visual work.
    - `reviewer` reviews changes and triages issues.

    You load no `sks-*` skill yourself. The profiles read them from the clone in
    `~/skills`, and you keep both current:

    - When `~/skills` is missing, clone the repository there.
    - Install a missing profile with
      `hermes profile install --yes ~/skills/profiles/<name>`.
    - To update, run `git -C ~/skills pull --ff-only`, then
      `hermes profile update <name> --yes --force-config` for each profile.
    - A profile answers only with its own `INFERENCE_API_KEY` in its `.env`. Never
      read or print it. Tell the human which profile lacks one.
  '';
}
