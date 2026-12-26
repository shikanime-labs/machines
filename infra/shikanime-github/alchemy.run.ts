import * as Cloudflare from "@alchemy.run/cloudflare";
import * as GitHub from "@alchemy.run/github";
import * as Alchemy from "alchemy";
import * as Config from "effect/Config";
import * as Effect from "effect/Effect";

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

export default Alchemy.Stack(
  "shikanime-github",
  {
    providers: GitHub.providers(),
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
  }),
);
