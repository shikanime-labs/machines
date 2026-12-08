import json
import os
import re
import shutil
import subprocess
import sys

ACTIVE_STATUSES = {"ready", "todo", "running"}
LANE_CAPS = ((70, 50), (40, 25), (0, 10))
ASSIGNEES = {
    "land": "commander",
    "review": "coder",
    "refine": "coder",
    "dev": "coder",
    "triage": "default",
    "mention": "default",
}
SENDER_ALLOW = {"shikanime", "yorha-operator"}


def _get(payload, *path, default=""):
    cur = payload
    for key in path:
        if not isinstance(cur, dict) or key not in cur:
            return default
        cur = cur[key]
    return cur if cur is not None else default


def _caps(priority):
    for floor, cap in LANE_CAPS:
        if priority >= floor:
            return cap
    return 10


def decide(payload, active_open):
    action = str(_get(payload, "action", default="unknown"))
    repo = str(_get(payload, "repository", "full_name", default="unknown-repo"))
    sender = str(_get(payload, "sender", "login", default="unknown"))
    pr = payload.get("pull_request") if isinstance(payload.get("pull_request"), dict) else {}
    issue = payload.get("issue") if isinstance(payload.get("issue"), dict) else {}
    review = payload.get("review") if isinstance(payload.get("review"), dict) else {}
    comment = payload.get("comment") if isinstance(payload.get("comment"), dict) else {}
    item = payload.get("projects_v2_item") if isinstance(payload.get("projects_v2_item"), dict) else {}
    node_id = ""
    snippet = ""

    if review and pr:
        number = pr.get("number", "?")
        state = str(review.get("state", "submitted"))
        kind = "land"
        title = f"Land PR #{number} in {repo} after {state} by {sender}"
        url = str(pr.get("html_url", ""))
        version = str(review.get("id") or pr.get("updated_at", ""))
        skill = "sks-land"
        priority = {"changes_requested": 100, "approved": 85}.get(state, 65)
        entity = f"pr{number}"
    elif item:
        item_id = item.get("id", "unknown")
        node_id = item.get("content_node_id", "")
        kind = "dev"
        title = f"Dispatch project issue {item_id}"
        url = ""
        version = str(item.get("updated_at") or item_id)
        skill = "sks-dev"
        priority = 65
        entity = f"project{item_id}"
    elif comment:
        cid = comment.get("id", "unknown")
        snippet = str(comment.get("body", "")).strip()[:300]
        kind = "mention"
        title = f"Answer mention in {repo} comment {cid}"
        url = str(comment.get("html_url", ""))
        version = str(cid)
        skill = "sks-triage"
        priority = 45
        entity = f"comment{cid}"
    elif pr:
        number = pr.get("number", "?")
        pr_title = str(pr.get("title", "")).strip()[:80]
        kind = "review"
        title = f"Review PR #{number} in {repo}: {pr_title}".rstrip(": ")
        url = str(pr.get("html_url", ""))
        version = str(_get(pr, "head", "sha", default="") or pr.get("updated_at", ""))
        skill = "sks-review"
        priority = {"opened": 80, "reopened": 80, "review_requested": 70, "synchronize": 60, "edited": 40}.get(action, 50)
        entity = f"pr{number}"
    elif issue:
        number = issue.get("number", "?")
        issue_title = str(issue.get("title", "")).strip()[:80]
        if action == "assigned":
            kind = "refine"
            title = f"Refine issue #{number} in {repo}: {issue_title}".rstrip(": ")
            skill = "sks-issue-refine"
            priority = 70
        else:
            kind = "triage"
            title = f"Triage issue #{number} in {repo}: {issue_title}".rstrip(": ")
            skill = "sks-triage"
            priority = {"opened": 50, "reopened": 50, "edited": 30}.get(action, 30)
        url = str(issue.get("html_url", ""))
        version = str(issue.get("updated_at") or issue.get("id", ""))
        entity = f"issue{number}"
    else:
        kind = "triage"
        title = f"Webhook {action} in {repo}"
        url = ""
        version = str(payload.get("delivery_id") or payload.get("id") or "")
        skill = "sks-triage"
        priority = 20
        entity = "event"

    if sender not in SENDER_ALLOW:
        return None

    cap = _caps(priority)
    lane = "triage" if active_open >= cap else "ready"
    head = str(_get(pr, "head", "sha", default=""))[:12]
    lines = [
        "Source: webhook route script (kanban-first)",
        f"Repository: {repo}",
        f"Action: {action}",
        f"Sender: {sender}",
        f"Kind: {kind}",
    ]
    if url:
        lines.append(f"URL: {url}")
    if head:
        lines.append(f"Head: {head}")
    if kind == "dev":
        lines.append(f"Project node: {_get(item, 'project_node_id', default='')}")
        lines.append(f"Issue node: {node_id}")
        lines.append("Resolve the issue via GraphQL node(id:), then run the dev loop; never write to the project board.")
    if kind == "mention":
        lines.append(f"Comment: {snippet}")
    lines.append(f"Priority: {priority}  Lane: {lane}  ActiveOpen: {active_open}  Cap: {cap}")
    lines.append("Refetch current state from GitHub before acting; this card is the queue entry, not the truth.")
    return {
        "title": title,
        "body": "\n".join(lines),
        "kind": kind,
        "priority": priority,
        "lane": lane,
        "cap": cap,
        "skill": skill,
        "assignee": ASSIGNEES.get(kind, "default"),
        "idempotency_key": f"wh:{entity}:{action}:{version}",
    }


def _hermes_bin():
    return os.environ.get("HERMES_BIN") or shutil.which("hermes") or "/run/current-system/sw/bin/hermes"


def _active_open(tenant):
    override = os.environ.get("WEBHOOK_KANBAN_ACTIVE_OPEN")
    if override is not None:
        return int(override)
    try:
        result = subprocess.run(
            [_hermes_bin(), "kanban", "list", "--tenant", tenant, "--json"],
            capture_output=True, text=True, timeout=20, check=False,
        )
        text = result.stdout or ""
        start = text.find("[")
        if start < 0:
            return 0
        tasks = json.loads(text[start:])
        return sum(1 for task in tasks if isinstance(task, dict) and task.get("status") in ACTIVE_STATUSES)
    except Exception:
        return 0


def _build_args(card, tenant, stage=False):
    args = [
        _hermes_bin(), "kanban", "create", card["title"],
        "--body", card["body"],
        "--assignee", card["assignee"],
        "--tenant", tenant,
        "--priority", str(card["priority"]),
        "--idempotency-key", card["idempotency_key"],
        "--created-by", "webhook",
        "--skill", card["skill"],
        "--json",
    ]
    if stage:
        args.append("--initial-status")
        args.append("blocked")
    elif card["lane"] == "triage":
        args.append("--triage")
    return args


def _create(card, tenant, stage=False):
    return subprocess.run(
        _build_args(card, tenant, stage), capture_output=True, text=True, timeout=25, check=False
    )


def _self_test():
    def d(payload, open_=0):
        card = decide(payload, open_)
        assert card is not None, "decide returned None unexpectedly"
        return card

    opened_pr = {
        "action": "opened",
        "repository": {"full_name": "shikanime-labs/machines"},
        "sender": {"login": "shikanime"},
        "pull_request": {"number": 42, "title": "test pr", "html_url": "https://example.invalid/pr/42", "head": {"sha": "abc123"}},
    }
    card = d(opened_pr, 0)
    assert card["priority"] == 80 and card["lane"] == "ready" and card["skill"] == "sks-review", card
    assert card["assignee"] == "coder", card
    assert d(opened_pr, 49)["lane"] == "ready"
    assert d(opened_pr, 50)["lane"] == "triage"
    assert d(opened_pr, 0)["idempotency_key"] == card["idempotency_key"]
    blocked_sender = json.loads(json.dumps(opened_pr))
    blocked_sender["sender"] = {"login": "random-user"}
    assert decide(blocked_sender, 0) is None
    pushed = json.loads(json.dumps(opened_pr))
    pushed["action"] = "synchronize"
    pushed["pull_request"]["head"] = {"sha": "def456"}
    assert d(pushed, 25)["lane"] == "triage"
    assert d(pushed, 25)["priority"] == 60
    assert d(pushed, 0)["idempotency_key"] != card["idempotency_key"]
    review = {
        "action": "submitted",
        "repository": {"full_name": "shikanime-labs/machines"},
        "sender": {"login": "shikanime"},
        "pull_request": {"number": 42, "html_url": "https://example.invalid/pr/42"},
        "review": {"id": 7, "state": "changes_requested"},
    }
    card = d(review, 0)
    assert card["priority"] == 100 and card["skill"] == "sks-land" and card["assignee"] == "commander", card
    mention = {
        "action": "created",
        "repository": {"full_name": "shikanime-labs/machines"},
        "sender": {"login": "shikanime"},
        "issue": {"number": 9, "title": "q"},
        "comment": {"id": 555, "body": "@yorha-operator what about x", "html_url": "https://example.invalid/c/555"},
    }
    card = d(mention, 0)
    assert card["kind"] == "mention" and card["priority"] == 45 and "@yorha-operator" in card["body"], card
    pr_comment = json.loads(json.dumps(mention))
    pr_comment["pull_request"] = {"number": 42}
    assert d(pr_comment, 0)["kind"] == "mention"
    refine = {
        "action": "assigned",
        "repository": {"full_name": "shikanime-labs/machines"},
        "sender": {"login": "shikanime"},
        "assignee": {"login": "yorha-operator"},
        "issue": {"number": 7, "title": "bug", "html_url": "https://example.invalid/i/7", "updated_at": "2026-12-08T00:00:00Z"},
    }
    card = d(refine, 0)
    assert card["skill"] == "sks-issue-refine" and card["assignee"] == "coder", card
    project = {
        "action": "edited",
        "repository": {"full_name": "shikanime-labs/machines"},
        "sender": {"login": "shikanime"},
        "projects_v2_item": {"id": 99, "project_node_id": "PVT_x", "content_node_id": "I_y", "updated_at": "2026-12-08T01:00:00Z"},
        "changes": {"field_value": {"to": {"name": "In Progress"}}},
    }
    card = d(project, 0)
    assert card["kind"] == "dev" and card["skill"] == "sks-dev", card
    issue_edit = json.loads(json.dumps(refine))
    issue_edit["action"] = "edited"
    del issue_edit["assignee"]
    card = d(issue_edit, 9)
    assert card["lane"] == "ready" and card["priority"] == 30, card
    assert d(issue_edit, 10)["lane"] == "triage"
    ready_args = _build_args(d(opened_pr, 0), "webhook", stage=False)
    assert "--initial-status" not in ready_args and "--triage" not in ready_args, ready_args
    over_cap_args = _build_args(d(opened_pr, 50), "webhook", stage=False)
    assert "--triage" in over_cap_args, over_cap_args
    staged_args = _build_args(d(opened_pr, 50), "webhook", stage=True)
    assert staged_args[staged_args.index("--initial-status") + 1] == "blocked", staged_args
    assert "--triage" not in staged_args, staged_args
    print("self-test ok")
    return 0


def main():
    if "--self-test" in sys.argv:
        return _self_test()
    try:
        payload = json.load(sys.stdin)
        if not isinstance(payload, dict):
            raise ValueError("payload is not an object")
    except Exception as exc:
        print(f"[webhook_to_kanban] bad payload: {exc}", file=sys.stderr)
        return 1
    tenant = os.environ.get("WEBHOOK_KANBAN_TENANT", "webhook")
    stage = os.environ.get("WEBHOOK_KANBAN_STAGE") == "1"
    card = decide(payload, _active_open(tenant))
    if card is None:
        print("[SILENT]")
        return 0
    if os.environ.get("WEBHOOK_KANBAN_DEBUG") or os.environ.get("WEBHOOK_KANBAN_DRY_RUN"):
        print(json.dumps(card), file=sys.stderr)
    if os.environ.get("WEBHOOK_KANBAN_DRY_RUN"):
        print("[SILENT]")
        return 0
    result = _create(card, tenant, stage=stage)
    if result.returncode != 0:
        print(f"[webhook_to_kanban] create failed rc={result.returncode} out={result.stdout[:500]} err={result.stderr[:500]}", file=sys.stderr)
        return 1
    if not stage:
        print("[SILENT]")
        return 0
    task_id = ""
    try:
        created = json.loads(result.stdout[result.stdout.find("[") if result.stdout.find("[") >= 0 else result.stdout.find("{"):])
        if isinstance(created, list) and created:
            created = created[0]
        task_id = str(created.get("id", "")) if isinstance(created, dict) else ""
    except Exception:
        task_id = ""
    if not task_id:
        match = re.search(r"t_[0-9a-f]+", result.stdout)
        task_id = match.group(0) if match else ""
    print(f"staged card {task_id or 'unknown'} kind={card['kind']} priority={card['priority']} key={card['idempotency_key']}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
