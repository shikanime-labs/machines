import * as Cloudflare from "@alchemy.run/cloudflare";
import * as GCP from "@alchemy.run/gcp";
import * as GitHub from "@alchemy.run/github";
import * as Alchemy from "alchemy";
import * as Output from "alchemy/Output";
import * as RemovalPolicy from "alchemy/RemovalPolicy";
import * as Config from "effect/Config";
import * as Effect from "effect/Effect";
import * as Layer from "effect/Layer";

const owner = "shikanime-labs";

const apps = {
  operator: 1095999,
};

const roles = {
  maintain: 2,
};

const nixChecks = [
  "nix / Checks (x86_64-linux, ubuntu-latest)",
  "nix / Checks (aarch64-linux, ubuntu-24.04-arm)",
];

const mergeQueues: Record<
  string,
  Record<string, { checks?: string[]; checkResponseTimeoutMinutes?: number }>
> = {
  "shikanime-labs": {
    ".github": {},
    actions: {},
    colemak: {},
    dashboards: {},
    devlib: {},
    dotfiles: {},
    enhancements: {},
    machines: { checkResponseTimeoutMinutes: 360 },
    manifests: { checks: ["Validate", "Integration"] },
    minishells: {},
    skills: {},
    tailnet: {},
    template: {},
    wharf: {},
    xqbit: {},
  },
  "shikanime-studio": {
    ".github": {},
    hakurei: { checkResponseTimeoutMinutes: 360 },
    websites: {
      checks: [
        "Browser / Result",
        "Integration",
        "JavaScript / Build",
        "JavaScript / Build (Workspace)",
      ],
      checkResponseTimeoutMinutes: 360,
    },
  },
  "shikanime-x": {
    "dsh-plugins": {},
    ghvfs: { checks: ["checks"] },
    prlint: { checks: ["rust", ...nixChecks, "Integration"] },
  },
};

const protectedRepositories = [
  "devlib",
  "dotfiles",
  "machines",
  "manifests",
  "skills",
];

const organizations: Record<
  string,
  {
    privateRepositories?: string[];
    repositories: string[];
    restrictReleases?: boolean;
    secretPrefix: string;
  }
> = {
  "shikanime-labs": {
    repositories: [
      ".github",
      "actions",
      "colemak",
      "dashboards",
      "devlib",
      "dotfiles",
      "enhancements",
      "machines",
      "manifests",
      "minishells",
      "skills",
      "tailnet",
      "template",
      "wharf",
      "xqbit",
    ],
    secretPrefix: "",
  },
  "shikanime-studio": {
    repositories: [".github", "hakurei", "websites"],
    secretPrefix: "SHIKANIME_STUDIO_",
  },
  "shikanime-x": {
    privateRepositories: ["curriculum-vitae", "enhancements"],
    repositories: [".github", "dsh-plugins", "prlint"],
    restrictReleases: true,
    secretPrefix: "SHIKANIME_",
  },
};

const operatorRepositories = ["manifests"];

const trustedRefs = {
  customBranchPolicies: ["gh-readonly-queue/main/*", "main", "release-*"],
  customTagPolicies: ["[0-9]*", "v*"],
};

const members = {
  "roles/editor": ["group:shikanime-studio-cloud@googlegroups.com"],
  "roles/owner": ["user:shikalegend@gmail.com"],
};

const projects = {
  "shikanime-studio": [
    "artifactregistry.googleapis.com",
    "cloudresourcemanager.googleapis.com",
    "compute.googleapis.com",
    "iam.googleapis.com",
    "iamcredentials.googleapis.com",
    "run.googleapis.com",
    "serviceusage.googleapis.com",
  ],
  "shikanime-studio-labs": [
    "aiplatform.googleapis.com",
    "artifactregistry.googleapis.com",
    "cloudresourcemanager.googleapis.com",
    "compute.googleapis.com",
    "datacatalog.googleapis.com",
    "dataflow.googleapis.com",
    "dataform.googleapis.com",
    "datalineage.googleapis.com",
    "iam.googleapis.com",
    "iamcredentials.googleapis.com",
    "notebooks.googleapis.com",
    "run.googleapis.com",
    "serviceusage.googleapis.com",
    "visionai.googleapis.com",
  ],
};

export default Alchemy.Stack(
  "machines",
  {
    providers: Layer.merge(GCP.providers(), GitHub.providers()),
    state: Cloudflare.state({ workerName: "alchemy-state-store-machines" }),
  },
  Effect.gen(function* () {
    const bypassActors: GitHub.RulesetProps["bypassActors"] = [
      { actorId: roles.maintain, actorType: "RepositoryRole" },
    ];

    const releaseActors: GitHub.RulesetProps["bypassActors"] = [
      { actorId: apps.operator, actorType: "Integration" },
      { actorType: "OrganizationAdmin" },
    ];

    for (const [organization, queues] of Object.entries(mergeQueues)) {
      for (const [
        repository,
        {
          checks = [...nixChecks, "Integration"],
          checkResponseTimeoutMinutes = 60,
        },
      ] of Object.entries(queues)) {
        const id =
          organization === owner ? repository : `${organization}-${repository}`;

        yield* GitHub.Ruleset(`${id}-gates`, {
          bypassActors,
          conditions: { include: ["~DEFAULT_BRANCH"] },
          mergeQueue: {
            checkResponseTimeoutMinutes,
            groupingStrategy: "ALLGREEN",
            maxEntriesToBuild: 5,
            maxEntriesToMerge: 5,
            mergeMethod: "SQUASH",
            minEntriesToMerge: 1,
            minEntriesToMergeWaitMinutes: 5,
          },
          name: "Auto-merge gates",
          owner: organization,
          repository,
          requiredStatusChecks: {
            checks: checks.map((context) => ({ context })),
          },
        });

        yield* GitHub.Ruleset(`${id}-release-unstable`, {
          bypassActors: releaseActors,
          conditions: { include: ["refs/heads/release-unstable"] },
          creation: true,
          deletion: true,
          name: "Release-unstable protections",
          nonFastForward: true,
          owner: organization,
          repository,
          update: true,
        });
      }
    }

    for (const repository of protectedRepositories) {
      yield* GitHub.Ruleset(`${repository}-landing`, {
        bypassActors,
        conditions: { include: ["refs/heads/main"] },
        name: "Landing protections",
        owner,
        pullRequest: {
          allowedMergeMethods: ["squash"],
          requireExtraApprovalForUnattributedChanges: true,
        },
        repository,
      });

      yield* GitHub.Ruleset(`${repository}-main`, {
        conditions: { include: ["refs/heads/main"] },
        name: "Main branch protections",
        nonFastForward: true,
        owner,
        repository,
        requiredLinearHistory: true,
        requiredSignatures: true,
      });
    }

    for (const [
      organization,
      {
        privateRepositories = [],
        repositories: names,
        restrictReleases = false,
        secretPrefix,
      },
    ] of Object.entries(organizations)) {
      const secrets = {
        CACHIX_AUTH_TOKEN: yield* Config.Redacted(
          `${secretPrefix}CACHIX_AUTH_TOKEN`,
        ),
        OPERATOR_PRIVATE_KEY: yield* Config.Redacted(
          `${secretPrefix}OPERATOR_PRIVATE_KEY`,
        ),
      };

      for (const repository of names) {
        const id =
          organization === owner ? repository : `${organization}-${repository}`;

        if (restrictReleases) {
          yield* GitHub.Ruleset(`${id}-trusted-branches`, {
            bypassActors: releaseActors,
            conditions: { include: ["refs/heads/release-*"] },
            creation: true,
            name: "Release branch protections",
            owner: organization,
            repository,
            update: true,
          });

          yield* GitHub.Ruleset(`${id}-trusted-tags`, {
            bypassActors: releaseActors,
            conditions: { include: ["refs/tags/[0-9]*", "refs/tags/v*"] },
            creation: true,
            name: "Release tag protections",
            owner: organization,
            repository,
            target: "tag",
            update: true,
          });
        }

        const trusted = yield* GitHub.Environment(`${id}-trusted`, {
          deploymentBranchPolicy: trustedRefs,
          name: "trusted",
          owner: organization,
          repository,
        });

        yield* GitHub.Environment(`${id}-untrusted`, {
          name: "untrusted",
          owner: organization,
          repository,
        });

        for (const [name, value] of Object.entries(secrets)) {
          yield* GitHub.Secret(`${id}-trusted-${name}`, {
            environment: trusted,
            name,
            owner: organization,
            repository,
            value,
          });
        }
      }

      // GitHub Free has no environments for private repositories.
      for (const repository of privateRepositories) {
        for (const [name, value] of Object.entries(secrets)) {
          yield* GitHub.Secret(`${organization}-${repository}-${name}`, {
            name,
            owner: organization,
            repository,
            value,
          });
        }
      }
    }

    for (const repository of operatorRepositories) {
      yield* GitHub.Variable(`${repository}-OPERATOR_APP_ID`, {
        name: "OPERATOR_APP_ID",
        owner,
        repository,
        value: String(apps.operator),
      });
    }

    for (const [project, services] of Object.entries(projects)) {
      yield* GCP.ResourceManager.Project(project, {
        displayName: project,
        projectId: project,
      }).pipe(RemovalPolicy.retain());

      for (const service of services) {
        yield* GCP.ServiceUsage.ProjectService(`${project}-${service}`, {
          project,
          service,
        });
      }

      yield* GCP.IAM.ServiceAccount(`${project}-project-operator`, {
        accountId: "project-operator",
        displayName: `${project} Project Service Account`,
        project,
      });

      const infraOperator = yield* GCP.IAM.ServiceAccount(
        `${project}-infra-operator`,
        {
          accountId: "infra-operator",
          displayName: "Infrastructure Operator Service Account",
          project,
        },
      );

      yield* GCP.IAM.Member(`${project}-infra-operator-editor`, {
        kind: "project",
        member: Output.interpolate`serviceAccount:${infraOperator.email}`,
        name: project,
        role: "roles/editor",
      });

      for (const [role, principals] of Object.entries(members)) {
        for (const member of principals) {
          yield* GCP.IAM.Member(`${project}-${role}-${member}`, {
            kind: "project",
            member,
            name: project,
            role,
          });
        }
      }
    }
  }),
);
