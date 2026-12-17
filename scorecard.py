"""Build an offline scorecard from the supplied grader's JSON file."""
import json
from html import escape
from pathlib import Path

data = json.loads(Path("report.json").read_text(encoding="utf8"))
summary = data["summary"]
labs = [
    ("Compose & Nginx", "Trace a request from the browser to Express. Why does only one container need a published port?", "app.png"),
    ("Registry & VM", "Explain why localhost changes inside a VM and how the registry tunnel works.", "vm.txt"),
    ("Terraform", "Predict the second plan's exit code and explain the role of state.", "live-infra.txt"),
    ("Kubernetes", "Delete one frontend Pod. Which controller replaces it and how do you prove the UID changed?", "cluster.txt"),
    ("Helm", "Show the running image at each revision. Why does rolling back to 1 produce revision 3?", "release.txt"),
    ("Observability", "Which signal distinguishes downtime from slow requests? Find the outage in the graph.", "grafana.png"),
]
page = """<!doctype html><html lang=en><meta charset=utf-8>
<meta name=viewport content="width=device-width, initial-scale=1">
<title>TaskFlow • Practical results</title>
<style>
body{max-width:900px;margin:auto;padding:5vw;background:#f6f6f1;color:#142c30;font:16px/1.5 system-ui}
h1{font-size:clamp(32px,6vw,56px);letter-spacing:-.045em;margin:12px 0}h2{font-size:20px;margin:0}
b,a{color:#006c60}header{border-bottom:3px solid #143f40;padding-bottom:18px}
section{background:white;padding:24px;margin:18px 0;border:1px solid #d7dedb;border-radius:10px}
aside{float:right;font-size:19px;font-weight:700}summary{cursor:pointer;padding:9px 0}
details{border-top:1px solid #e3e8e5}details p{margin:0 0 14px;color:#48615e}
small{font:bold 13px monospace;color:#006c60;letter-spacing:.03em}a{display:inline-block;margin:8px 18px 0 0}
@media print{section{break-inside:avoid}}
</style><header><small>AI316B &nbsp; / &nbsp; SACHIN18S &nbsp; / &nbsp; LOCAL MOCK</small>"""
page += f"""<h1>TaskFlow &nbsp; {summary['points_earned']} / {summary['points_possible']}</h1>
{summary['passed']} passed · {summary['failed']} failed · {summary['skipped']} skipped · {escape(data['timestamp'])}
<br><a href="PRACTICE.md">Practice guide</a><a href="evidence/full-live.txt">Live transcript</a>
<a href="evidence/incident.json">Firing alert</a></header>
<p>Answer each question aloud. Expand a test to see the grader’s evidence.</p>"""
for number, (name, question, proof) in enumerate(labs, 1):
    rows = [r for r in data["tests"] if r["suite"] == f"lab{number}"]
    earned = sum(r["points"] for r in rows)
    total = sum(r["max_points"] for r in rows)
    page += f"<section><aside>{earned} / {total}</aside><small>LAB 0{number}</small><h2>{escape(name)}</h2><p>{escape(question)}</p>"
    for row in rows:
        page += f"""<details><summary><small>{escape(row['id'])} {escape(row['status'])}</small> &nbsp; {escape(row['name'])}</summary>
        <p>{escape(row['message'])} · {row['duration_ms']} ms</p></details>"""
    page += f'<a href="evidence/{proof}">View lab evidence →</a></section>'
Path("Results.html").write_text(page + "</html>", encoding="utf8")
