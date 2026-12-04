#!/usr/bin/env python3
"""Save / restore Orca's app settings (not projects, workspaces or accounts).

Orca keeps its settings as one JSON row in a SQLite profile database, so they
cannot be symlinked like the other configs.

  python3 orca/orca.py export   # Orca DB -> orca/settings.json
  python3 orca/orca.py import   # orca/settings.json -> Orca DB (Orca must be closed)
"""
import hashlib
import json
import re
import sqlite3
import subprocess
import sys
from pathlib import Path

DB = Path.home() / "Library/Application Support/orca/profiles/local-default/profile-state.db"
FILE = Path(__file__).with_name("settings.json")
HOME = str(Path.home())

# Machine, account or usage state: each machine keeps its own.
MACHINE_KEYS = {
    "activeClaudeManagedAccountId", "activeCodexManagedAccountId", "activeCodexManagedAccountIdsByRuntime",
    "activeRuntimeEnvironmentId", "androidSdkPath", "claudeManagedAccounts", "codexManagedAccounts",
    "defaultLinearTeamSelection", "defaultRepoSelection", "devPluginPaths", "floatingTerminalTrustedCwds",
    "githubProjects", "machineName", "mobileEmulatorDefaultDeviceUdid", "mobilePairingCustomAddress",
    "mobilePairingCustomAddresses", "opencodeSessionCookie", "opencodeWorkspaceId", "telemetry",
    "workspaceDirHistory",
}
# Orca's one-shot migration / onboarding markers: the new install sets its own.
MARKER = re.compile(r"(Migrated|Defaulted|Seed|Prompted|Offer|Dismissed|MigrationApplied)", re.I)


def portable(settings):
    return {k: v for k, v in sorted(settings.items()) if k not in MACHINE_KEYS and not MARKER.search(k)}


def read_settings(db):
    return json.loads(db.execute("select payload from profile_state_documents where domain='settings'").fetchone()[0])


def export():
    db = sqlite3.connect(f"file:{DB}?mode=ro", uri=True)
    text = json.dumps(portable(read_settings(db)), indent=2, ensure_ascii=False).replace(HOME, "__HOME__")
    FILE.write_text(text + "\n")
    print(f"✔ Orca settings exported to {FILE}")


def import_():
    if subprocess.run(["pgrep", "-xq", "Orca"]).returncode == 0:
        sys.exit("⚠ Quit Orca before importing its settings")
    if not DB.exists():
        sys.exit("⚠ No Orca profile yet — open Orca once, quit it, then rerun")
    saved = json.loads(FILE.read_text().replace("__HOME__", HOME))
    db = sqlite3.connect(DB)
    with db:
        settings = read_settings(db) | saved  # keeps the machine's own keys and Orca's newer defaults
        payload = json.dumps(settings, separators=(",", ":"), ensure_ascii=False)
        revision = int(db.execute("select value from profile_state_meta where key='revision'").fetchone()[0]) + 1
        db.execute(
            "update profile_state_documents set payload=?, content_hash=?, revision=?,"
            " updated_at=cast(unixepoch('subsec')*1000 as integer) where domain='settings'",
            (payload, hashlib.sha256(payload.encode()).hexdigest(), revision),
        )
        db.execute("update profile_state_meta set value=? where key='revision'", (str(revision),))
    print("✔ Orca settings restored")


if __name__ == "__main__":
    {"export": export, "import": import_}.get(sys.argv[1] if len(sys.argv) > 1 else "", lambda: sys.exit(__doc__))()
