import json
import subprocess
import sys

spec_path, store_path, hermes = sys.argv[1], sys.argv[2], sys.argv[3]
spec = json.load(open(spec_path))
try:
    data = json.load(open(store_path))
except FileNotFoundError:
    data = {"jobs": {}}
jobs = data.get("jobs", data)
if isinstance(jobs, dict):
    jobs = list(jobs.values())
have = {j.get("name") for j in jobs}

created = []
for job in spec:
    if job["name"] in have:
        continue
    created.append(job["name"])
    cmd = [hermes, "cron", "create", job["schedule"], job["prompt"],
           "--name", job["name"], "--deliver", job["deliver"]]
    for skill in job.get("skills", []):
        cmd += ["--skill", skill]
    if job.get("continuity"):
        cmd += ["--continuity"]
    if job.get("noAgent"):
        cmd += ["--no-agent", "--script", job["script"]]
    subprocess.run(cmd, check=True, capture_output=True)

if not created:
    print("cron reconcile: roster complete")
    sys.exit(0)

data = json.load(open(store_path))
container = data.get("jobs", data)
items = container.values() if isinstance(container, dict) else container
by_name = {j.get("name"): j for j in items}
for job in spec:
    target = by_name.get(job["name"])
    if target is None:
        continue
    if job.get("toolsets"):
        target["enabled_toolsets"] = job["toolsets"]
    if job.get("continuity"):
        target["context_from"] = ["self"]
    if job.get("timezone"):
        target["timezone"] = job["timezone"]
    if job.get("attachToSession"):
        target["attach_to_session"] = True
json.dump(data, open(store_path, "w"))
print("cron reconcile: restored", ",".join(created))