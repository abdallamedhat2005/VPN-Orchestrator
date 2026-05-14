#!/usr/bin/env python3
from datetime import datetime
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
import html
import os

ROOT = Path(__file__).resolve().parents[1]
STATE = ROOT / "state"
REPORTS = ROOT / "reports"
CAPTURES = ROOT / "captures"


def pretty_timestamp(path: Path) -> str:
    try:
        return datetime.fromtimestamp(path.stat().st_mtime).strftime("%Y-%m-%d %H:%M:%S")
    except OSError:
        return "unknown"


def read_text(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8")
    except FileNotFoundError:
        return "missing"
    except PermissionError:
        return "permission denied"
    except OSError as exc:
        return f"unreadable: {exc}"


def classify_status(text: str) -> tuple[str, str]:
    normalized = text.lower()
    if "permission denied" in normalized or "unreadable:" in normalized:
        return ("warning", "Access issue")
    if "missing" == normalized.strip():
        return ("idle", "Missing")
    if "down" in normalized or "fail" in normalized or "broken" in normalized:
        return ("error", "Attention")
    if "up" in normalized or "configured" in normalized or "ready" in normalized or "generated" in normalized:
        return ("ok", "Healthy")
    return ("idle", "Unknown")


def render_status_card(path: Path) -> str:
    content = read_text(path)
    tone, label = classify_status(content)
    title = path.name.replace(".status", "").replace("-", " ").title()
    return f"""
      <article class=\"card status-card\">
        <div class=\"card-top\">
          <div>
            <p class=\"eyebrow\">State File</p>
            <h2>{html.escape(title)}</h2>
          </div>
          <span class=\"pill pill-{tone}\">{html.escape(label)}</span>
        </div>
        <p class=\"meta\">Last updated: {html.escape(pretty_timestamp(path))}</p>
        <pre>{html.escape(content)}</pre>
      </article>
    """


def count_files(directory: Path, pattern: str) -> int:
    try:
        return sum(1 for _ in directory.glob(pattern))
    except OSError:
        return 0


class Handler(BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        return

    def do_GET(self):
        state_files = sorted(STATE.glob("*.status"))
        state_cards = "".join(render_status_card(file) for file in state_files)
        report_text = read_text(REPORTS / "latest.txt")
        latest_report = REPORTS / "latest-report.md"
        report_stamp = pretty_timestamp(latest_report if latest_report.exists() else REPORTS / "latest.txt")

        summary_cards = f"""
          <article class=\"metric-card\">
            <p class=\"eyebrow\">Status Files</p>
            <h2>{len(state_files)}</h2>
            <p>Current dashboard tiles discovered from <code>state/</code>.</p>
          </article>
          <article class=\"metric-card\">
            <p class=\"eyebrow\">Reports</p>
            <h2>{count_files(REPORTS, '*')}</h2>
            <p>Artifacts collected from validation and compare flows.</p>
          </article>
          <article class=\"metric-card\">
            <p class=\"eyebrow\">Packet Captures</p>
            <h2>{count_files(CAPTURES, '*.pcap')}</h2>
            <p>Outer and inner tunnel captures currently on disk.</p>
          </article>
        """

        body = f"""
<!doctype html>
<html lang=\"en\">
  <head>
    <meta charset=\"utf-8\">
    <meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">
    <meta http-equiv=\"refresh\" content=\"5\">
    <title>VPN Orchestrator Dashboard</title>
    <style>
      :root {{
        --bg: #07111f;
        --bg-accent: #13263b;
        --surface: rgba(8, 20, 36, 0.72);
        --border: rgba(162, 196, 222, 0.18);
        --text: #edf6ff;
        --muted: #9eb3c7;
        --ok: #3ddc97;
        --warn: #ffbf69;
        --error: #ff6b6b;
        --idle: #7b8ea1;
        --shadow: 0 24px 60px rgba(0, 0, 0, 0.32);
      }}
      * {{ box-sizing: border-box; }}
      body {{
        margin: 0;
        min-height: 100vh;
        color: var(--text);
        font-family: "Segoe UI", "Helvetica Neue", Arial, sans-serif;
        background:
          radial-gradient(circle at top left, rgba(36, 116, 189, 0.30), transparent 28%),
          radial-gradient(circle at 85% 15%, rgba(61, 220, 151, 0.16), transparent 18%),
          linear-gradient(145deg, var(--bg), var(--bg-accent));
      }}
      .shell {{ width: min(1240px, calc(100% - 32px)); margin: 24px auto 40px; }}
      .hero {{ position: relative; overflow: hidden; padding: 28px; border: 1px solid var(--border); border-radius: 28px; background: linear-gradient(160deg, rgba(12, 28, 46, 0.94), rgba(11, 23, 37, 0.72)); box-shadow: var(--shadow); }}
      .hero::after {{ content: ""; position: absolute; inset: auto -80px -80px auto; width: 220px; height: 220px; border-radius: 999px; background: radial-gradient(circle, rgba(61, 220, 151, 0.22), transparent 68%); }}
      .eyebrow {{ margin: 0 0 8px; color: var(--muted); text-transform: uppercase; letter-spacing: 0.12em; font-size: 12px; }}
      h1, h2, p {{ margin-top: 0; }}
      h1 {{ margin-bottom: 10px; font-size: clamp(2rem, 4vw, 3.5rem); line-height: 1; }}
      .hero-copy {{ max-width: 760px; color: #dbe8f5; font-size: 1rem; }}
      .hero-meta {{ display: flex; flex-wrap: wrap; gap: 12px; margin-top: 22px; }}
      .hero-chip, .pill {{ display: inline-flex; align-items: center; gap: 8px; padding: 8px 12px; border-radius: 999px; border: 1px solid var(--border); background: rgba(255, 255, 255, 0.04); color: var(--text); font-size: 0.92rem; }}
      .grid {{ display: grid; gap: 18px; }}
      .metrics {{ grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); margin-top: 20px; }}
      .metric-card, .card {{ border: 1px solid var(--border); background: rgba(8, 20, 36, 0.72); backdrop-filter: blur(14px); border-radius: 22px; box-shadow: var(--shadow); }}
      .metric-card {{ padding: 18px 20px; }}
      .metric-card h2 {{ margin-bottom: 8px; font-size: 2rem; }}
      .content {{ grid-template-columns: minmax(0, 1.7fr) minmax(320px, 0.9fr); align-items: start; margin-top: 20px; }}
      .status-grid {{ display: grid; grid-template-columns: repeat(auto-fit, minmax(280px, 1fr)); gap: 18px; }}
      .status-card {{ padding: 18px; }}
      .card-top {{ display: flex; justify-content: space-between; gap: 12px; align-items: flex-start; }}
      .card-top h2 {{ margin-bottom: 6px; font-size: 1.15rem; }}
      .meta {{ color: var(--muted); font-size: 0.92rem; margin-bottom: 14px; }}
      .panel {{ padding: 20px; }}
      .panel h2 {{ margin-bottom: 6px; }}
      pre {{ margin: 0; padding: 14px; border-radius: 16px; border: 1px solid rgba(255, 255, 255, 0.06); background: rgba(4, 10, 18, 0.72); color: #d7e8f8; white-space: pre-wrap; word-break: break-word; overflow-x: auto; font-size: 0.92rem; line-height: 1.5; }}
      .empty {{ padding: 24px; text-align: center; color: var(--muted); }}
      .pill-ok {{ color: #052c1b; background: var(--ok); border-color: transparent; }}
      .pill-warning {{ color: #402400; background: var(--warn); border-color: transparent; }}
      .pill-error {{ color: #3d0c0c; background: var(--error); border-color: transparent; }}
      .pill-idle {{ color: #d9e5f1; background: rgba(123, 142, 161, 0.22); }}
      @media (max-width: 900px) {{
        .content {{ grid-template-columns: 1fr; }}
        .shell {{ width: min(100% - 20px, 1240px); }}
        .hero {{ padding: 22px; border-radius: 22px; }}
      }}
    </style>
  </head>
  <body>
    <div class=\"shell\">
      <header class=\"hero\">
        <p class=\"eyebrow\">VPN Orchestrator</p>
        <h1>Tunnel Health Dashboard</h1>
        <p class=\"hero-copy\">A live readout of generated tunnel state, validation artifacts, and packet capture inventory. Refreshes every 5 seconds and now degrades gracefully if files are missing or unreadable.</p>
        <div class=\"hero-meta\">
          <span class=\"hero-chip\">Root: <code>{html.escape(str(ROOT))}</code></span>
          <span class=\"hero-chip\">Latest summary: {html.escape(report_stamp)}</span>
          <span class=\"hero-chip\">Auto refresh: 5s</span>
        </div>
      </header>
      <section class=\"grid metrics\">{summary_cards}</section>
      <section class=\"grid content\">
        <div class=\"status-grid\">{state_cards or '<article class="card empty"><h2>No status yet</h2><p>Run the validation scripts and refresh this page.</p></article>'}</div>
        <aside class=\"card panel\">
          <p class=\"eyebrow\">Latest Summary</p>
          <h2>Collected Report</h2>
          <p class=\"meta\">Reads from <code>reports/latest.txt</code> when present.</p>
          <pre>{html.escape(report_text)}</pre>
        </aside>
      </section>
    </div>
  </body>
</html>
"""
        encoded = body.encode("utf-8")
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(encoded)))
        self.end_headers()
        try:
            self.wfile.write(encoded)
        except BrokenPipeError:
            pass


if __name__ == "__main__":
    port = int(os.environ.get("VPN_ORCH_DASHBOARD_PORT", "8088"))
    server = HTTPServer(("127.0.0.1", port), Handler)
    print(f"Dashboard listening on http://127.0.0.1:{port}")
    server.serve_forever()