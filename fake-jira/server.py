#!/usr/bin/env python3
"""Tiny fake Jira Server/DC REST API (stdlib only), enough for tmux-jira-views.

Endpoints: GET /rest/api/2/{search,issue/KEY,myself}, GET /browse/KEY.
Auth: "Authorization: Bearer $FAKE_JIRA_TOKEN" (default: fake-token).
JQL is NOT parsed: each tmux-jira-views view is recognised by a few markers.
Usage: server.py [--port 8080] [--data tickets.json]
"""
import argparse, json, os, re, sys
from datetime import datetime, timedelta, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse, parse_qs

TOKEN = os.environ.get("FAKE_JIRA_TOKEN", "fake-token")
ME = {"name": "tester", "displayName": "Test User"}


def last_workday(now):
    back = {0: 3, 6: 2}.get(now.weekday(), 1)  # Mon -> Fri, Sun -> Fri
    return (now - timedelta(days=back)).replace(hour=15, minute=0, second=0, microsecond=0)


def iso(dt):
    return dt.strftime("%Y-%m-%dT%H:%M:%S.000+0000")


def when(spec, now):
    """'lastwork' = last working day, int = days ago."""
    return iso(last_workday(now) if spec == "lastwork" else now - timedelta(days=int(spec), hours=2))


def load(path):
    now = datetime.now(timezone.utc)
    issues = {}
    for t in json.load(open(path)):
        key = t["key"]
        author = lambda who: ME if who == "me" else {"name": who, "displayName": who.title()}
        issues[key] = {
            "_t": t,
            "key": key,
            "fields": {
                "summary": t["summary"],
                "description": t.get("description", ""),
                "status": {"name": t["status"]},
                "priority": {"name": t.get("priority", "Medium")},
                "issuetype": {"name": t.get("type", "Task")},
                "labels": t.get("labels", []),
                "resolution": None if t.get("resolution", "Unresolved") == "Unresolved" else {"name": t["resolution"]},
                "assignee": author(t["assignee"]) if t.get("assignee") else None,
                "reporter": author(t.get("reporter", "other")),
                "created": when(t.get("created", 20), now),
                "updated": when(t.get("updated", 1), now),
                "parent": t.get("parent"),
                "subtasks": t.get("subtasks", []),
                "comment": {"comments": [
                    {"created": when(c["when"], now), "author": author(c["by"]), "body": c["body"]}
                    for c in t.get("comments", [])]},
            },
            "changelog": {"histories": [
                {"created": when(h["when"], now), "author": author(h["by"]),
                 "items": [{"field": i[0], "fromString": i[1], "toString": i[2]} for i in h["items"]]}
                for h in t.get("history", [])]},
        }
    return issues


def mine(i, role):
    return (i["_t"].get(role) or ("other" if role == "reporter" else None)) == "me"


def select(issues, jql):
    unresolved = lambda i: i["fields"]["resolution"] is None
    excluded = set()
    m = re.search(r"status not in \(([^)]*)\)", jql)
    if m:
        excluded = set(re.findall(r'"([^"]+)"', m.group(1)))
    ok_status = lambda i: i["fields"]["status"]["name"] not in excluded
    L = list(issues.values())
    if "assignee was currentUser()" in jql:  # involved
        return [i for i in L if i["_t"].get("previous_assignee") == "me" and not mine(i, "assignee") and unresolved(i)]
    if "labels = " in jql:  # waiting
        lab = re.search(r"labels = (\w+)", jql).group(1)
        return [i for i in L if mine(i, "assignee") and unresolved(i) and lab in i["fields"]["labels"] and ok_status(i)]
    if "labels not in" in jql:  # current
        lab = re.search(r"labels not in \((\w+)\)", jql).group(1)
        return [i for i in L if mine(i, "assignee") and unresolved(i) and lab not in i["fields"]["labels"] and ok_status(i)]
    if "watcher = currentUser()" in jql:  # watching
        return [i for i in L if mine(i, "reporter") or "me" in i["_t"].get("watchers", [])]
    if "status changed by" in jql:  # yesterday: status
        return [i for i in L if "status" in i["_t"].get("my_activity", [])]
    if "issueFunction" in jql:  # yesterday: comments
        return [i for i in L if "comment" in i["_t"].get("my_activity", [])]
    if "updated >=" in jql:  # yesterday: label candidates
        return [i for i in L if mine(i, "assignee") or mine(i, "reporter")]
    if "assignee = currentUser()" in jql:  # all
        return [i for i in L if mine(i, "assignee")]
    return L


class Handler(BaseHTTPRequestHandler):
    issues = {}

    def log_message(self, fmt, *a):
        sys.stderr.write("%s %s\n" % (self.command, self.path))

    def send(self, code, body, ctype="application/json"):
        data = body if isinstance(body, bytes) else (json.dumps(body) if ctype == "application/json" else body).encode()
        self.send_response(code)
        self.send_header("Content-Type", ctype + "; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        u = urlparse(self.path)
        q = parse_qs(u.query)
        if u.path.startswith("/browse/"):
            key = u.path.rsplit("/", 1)[1]
            i = self.issues.get(key)
            if not i:
                return self.send(404, "<h1>Not found</h1>", "text/html")
            f = i["fields"]
            html = f"<h1>{key}: {f['summary']}</h1><p>Status: {f['status']['name']} | Labels: {', '.join(f['labels'])}</p><pre>{f['description']}</pre>"
            return self.send(200, f"<html><body>{html}<p><i>fake-jira</i></p></body></html>", "text/html")
        if self.headers.get("Authorization") != f"Bearer {TOKEN}":
            return self.send(401, {"errorMessages": ["Unauthorized"]})
        if u.path == "/rest/api/2/myself":
            return self.send(200, ME)
        if u.path == "/rest/api/2/search":
            found = select(self.issues, q.get("jql", [""])[0])
            found.sort(key=lambda i: i["fields"]["updated"], reverse=True)
            n = int(q.get("maxResults", ["50"])[0])
            return self.send(200, {"total": len(found), "maxResults": n,
                                   "issues": [{k: v for k, v in i.items() if k != "_t"} for i in found[:n]]})
        m = re.fullmatch(r"/rest/api/2/issue/([A-Z]+-\d+)", u.path)
        if m:
            i = self.issues.get(m.group(1))
            if not i:
                return self.send(404, {"errorMessages": ["Issue does not exist"]})
            return self.send(200, {k: v for k, v in i.items() if k != "_t"})
        self.send(404, {"errorMessages": ["Not found"]})


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, default=8080)
    ap.add_argument("--host", default="127.0.0.1")
    ap.add_argument("--data", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "tickets.json"))
    a = ap.parse_args()
    Handler.issues = load(a.data)
    print(f"fake-jira on http://{a.host}:{a.port} (token: {TOKEN})", file=sys.stderr)
    ThreadingHTTPServer((a.host, a.port), Handler).serve_forever()
