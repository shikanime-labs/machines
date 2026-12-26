import * as Cloudflare from "@alchemy.run/cloudflare";
import * as GCP from "@alchemy.run/gcp";
import * as Alchemy from "alchemy";
import * as Output from "alchemy/Output";
import * as RemovalPolicy from "alchemy/RemovalPolicy";
import * as Effect from "effect/Effect";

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
  "shikanime-google-cloud",
  {
    providers: GCP.providers(),
    state: Cloudflare.state(),
  },
  Effect.gen(function* () {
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
