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
  githubActions: 15368,
  operator: 1095999,
};

const roles = {
  admin: 5,
};

const repositories: Record<string, Partial<GitHub.RulesetProps>> = {
  algorithm: {
    bypassActors: [{ actorId: roles.admin, actorType: "RepositoryRole" }],
    conditions: { include: ["refs/heads/main"] },
    pullRequest: {
      allowedMergeMethods: ["squash", "rebase"],
      dismissStaleReviewsOnPush: true,
      requireCodeOwnerReview: true,
      requireExtraApprovalForUnattributedChanges: true,
      requireLastPushApproval: true,
      requiredApprovingReviewCount: 1,
      requiredReviewThreadResolution: true,
    },
    requiredStatusChecks: {
      checks: [{ context: "check", integrationId: apps.githubActions }],
      strictRequiredStatusChecksPolicy: true,
    },
  },
  manifests: {
    conditions: { include: ["~DEFAULT_BRANCH"] },
    mergeQueue: {
      checkResponseTimeoutMinutes: 60,
      groupingStrategy: "ALLGREEN",
      maxEntriesToBuild: 5,
      maxEntriesToMerge: 5,
      mergeMethod: "SQUASH",
      minEntriesToMerge: 1,
      minEntriesToMergeWaitMinutes: 5,
    },
    pullRequest: {
      allowedMergeMethods: ["merge", "squash", "rebase"],
      requireExtraApprovalForUnattributedChanges: true,
    },
    requiredStatusChecks: {
      checks: [{ context: "Validate" }, { context: "Integration" }],
    },
  },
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
    state: Cloudflare.state(),
  },
  Effect.gen(function* () {
    const secrets = {
      CACHIX_AUTH_TOKEN: yield* Config.Redacted("CACHIX_AUTH_TOKEN"),
      GPG_PASSPHRASE: yield* Config.Redacted("GPG_PASSPHRASE"),
      GPG_PRIVATE_KEY: yield* Config.Redacted("GPG_PRIVATE_KEY"),
      OPERATOR_PRIVATE_KEY: yield* Config.Redacted("OPERATOR_PRIVATE_KEY"),
    };

    for (const [repository, landing] of Object.entries(repositories)) {
      yield* GitHub.Ruleset(`${repository}-landing`, {
        ...landing,
        name: "Landing protections",
        owner,
        repository,
      });

      yield* GitHub.Ruleset(`${repository}-main`, {
        conditions: { include: ["refs/heads/main"] },
        name: "Main branch protections",
        nonFastForward: repository === "manifests",
        owner,
        repository,
        requiredLinearHistory: true,
        requiredSignatures: true,
      });

      for (const [name, value] of Object.entries(secrets)) {
        yield* GitHub.Secret(`${repository}-${name}`, {
          name,
          owner,
          repository,
          value,
        });
      }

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
