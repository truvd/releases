"""Read GitHub's latest release JSON on stdin and pin all four CLI archives together."""
import json
import re
import sys
from pathlib import Path

release = json.load(sys.stdin)
tag = release["tag_name"]
if not re.fullmatch(r"v[0-9]+\.[0-9]+\.[0-9]+", tag) or release["draft"] or release["prerelease"]:
    sys.exit("Expected a published stable vX.Y.Z release")

formula = Path("Formula/truvd.rb")
text = formula.read_text()
assets = {a["name"]: a for a in release["assets"]}
for system in ("mac", "linux"):
    for arch in ("arm64", "amd64"):
        name = f"truvd-{system}-{arch}.tar.gz"
        asset = assets.get(name, {})
        digest = asset.get("digest") or ""
        if asset.get("state") != "uploaded" or not re.fullmatch(r"sha256:[0-9a-f]{64}", digest):
            sys.exit(f"Missing archive or SHA-256 for {name}")
        pattern = r'(/' + re.escape(name) + r'"\s+sha256 ")[0-9a-f]{64}"'
        text, count = re.subn(pattern, r'\g<1>' + digest[7:] + '"', text)
        if count != 1:
            sys.exit(f"Expected one formula entry for {name}")

text, count = re.subn(r'^  version "[^"]+"$', f'  version "{tag[1:]}"', text, flags=re.M)
if count != 1:
    sys.exit("Expected one formula version")
if text != formula.read_text():
    formula.write_text(text)
