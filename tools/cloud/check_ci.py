"""Read-only Codemagic check. Never log the response or follow redirects."""

import json
import os
from pathlib import Path
import subprocess
import urllib.request

import jsonschema
import yaml


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None


def read_json(url, headers=None):
    request = urllib.request.Request(url, headers=headers or {})
    with urllib.request.build_opener(NoRedirect).open(request, timeout=30) as response:
        return json.load(response)


config = Path(__file__).resolve().parents[2] / "codemagic.yaml"
data = yaml.safe_load(config.read_text())
schema = read_json("https://codemagic.io/codemagic-schema.json")
validator = jsonschema.validators.validator_for(schema)(schema)
if not validator.is_valid(data):
    raise SystemExit("Invalid codemagic.yaml")
steps = 0
for workflow in data["workflows"].values():
    if "triggering" in workflow:
        raise SystemExit("Unexpected automatic trigger configuration")
    for step in workflow["scripts"]:
        script = step if isinstance(step, str) else step["script"]
        subprocess.run(["bash", "-n"], input=script, text=True, check=True, env={})
        steps += 1
print(f"Schema OK, {len(data['workflows'])} manual workflows, {steps} Bash steps")
token = os.environ.get("CODEMAGIC_API_TOKEN")
if not token:
    raise SystemExit("Missing CODEMAGIC_API_TOKEN")
apps = read_json("https://api.codemagic.io/apps", {"x-auth-token": token})
matches = [app for app in apps["applications"]
           if app["appName"].casefold() == "citymate"
           and app["repository"]["htmlUrl"].rstrip("/").casefold()
           == "https://github.com/can4hmet/citymate"]
if len(matches) != 1 or matches[0].get("archived"):
    raise SystemExit("Expected one active CityMate application for can4hmet/citymate")
app = matches[0]
print("CityMate visible, team assigned:", bool(app.get("ownerTeam")),
      "configured:", bool(app.get("isConfigured")),
      "file settings:", app.get("settingsSource") == "file",
      "file workflow IDs returned:", len(app.get("fileWorkflowIds") or []))
