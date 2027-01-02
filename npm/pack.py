"""Build npm tarballs from a downloaded Truvd release in a temporary directory."""
import hashlib
import json
import re
import subprocess
import sys
import tarfile
import zipfile
from pathlib import Path
from tempfile import TemporaryDirectory

source = Path(__file__).resolve().parent
assets = Path(sys.argv[1]).resolve()
out = Path(sys.argv[2]).resolve()
out.mkdir(parents=True, exist_ok=True)
release = json.loads((assets / "release.json").read_text())
if (release["draft"] or release["prerelease"] or
        not re.fullmatch(r"v[0-9]+\.[0-9]+\.[0-9]+", release["tag_name"])):
    sys.exit("Expected a published vX.Y.Z release")
version = release["tag_name"][1:]
digests = {a["name"]: a["digest"] for a in release["assets"] if a["state"] == "uploaded"}


def verified(name):
    path = assets / name
    if "sha256:" + hashlib.sha256(path.read_bytes()).hexdigest() != digests.get(name):
        sys.exit(f"GitHub digest mismatch for {name}")
    return path


checksums = {name: sha for sha, name in
             (line.split() for line in verified("checksums.txt").read_text().splitlines())}
common = {
    "version": version,
    "homepage": "https://truvd.com/",
    "license": "SEE LICENSE IN LICENSE",
    "repository": {"type": "git", "url": "git+https://github.com/truvd/releases.git"},
    "bugs": {"url": "https://github.com/truvd/releases/issues"},
    "publishConfig": {"access": "public"},
}


def pack(directory, **fields):
    (directory / "package.json").write_text(json.dumps({**common, **fields}, indent=2) + "\n")
    subprocess.run(["npm", "pack", "--ignore-scripts", "--silent", "--pack-destination", out],
                   cwd=directory, check=True)


with TemporaryDirectory() as tmp:
    optional = {}
    for os, platform in [("mac", "darwin"), ("linux", "linux"), ("windows", "win32")]:
        windows = platform == "win32"
        for arch, cpu in [("amd64", "x64"), ("arm64", "arm64")]:
            if windows and cpu == "arm64":
                continue
            name = f"truvd-{platform}-{cpu}"
            optional[name] = version
            directory = Path(tmp) / name
            directory.mkdir()
            suffix = "zip" if windows else "tar.gz"
            archive = verified(f"truvd-{os}-{arch}.{suffix}")
            if "sha256:" + checksums[archive.name] != digests[archive.name]:
                sys.exit(f"Release checksum mismatch for {archive.name}")
            binary = "truvd.exe" if windows else "truvd"
            with (zipfile.ZipFile(archive) if windows else tarfile.open(archive)) as bundle:
                for file in [binary, "LICENSE", "THIRD_PARTY_LICENSES.txt"]:
                    data = bundle.read(file) if windows else bundle.extractfile(file).read()
                    (directory / file).write_bytes(data)
            if (directory / "LICENSE").read_bytes() != (source.parent / "LICENSE").read_bytes():
                sys.exit(f"Check license for {name}")
            (directory / binary).chmod(0o755)
            (directory / "README.md").write_text(
                f"# {name}\n\nNative {platform}/{cpu} binary for [Truvd](https://www.npmjs.com/package/truvd). "
                "Install `truvd` to select the correct platform automatically.\n")
            pack(directory, name=name, os=[platform], cpu=[cpu],
                 description=f"Truvd CLI for {platform} {cpu}. Install truvd instead.")

    main = Path(tmp) / "truvd"
    main.mkdir()
    for file in ["README.md", "truvd.cjs"]:
        (main / file).write_bytes((source / file).read_bytes())
    (main / "truvd.cjs").chmod(0o755)
    (main / "LICENSE").write_bytes((source.parent / "LICENSE").read_bytes())
    pack(main, name="truvd", description="Build faster, on your own or with AI. Verify your code in minutes and see the proof",
         keywords=["testing", "cli", "mcp", "api-testing", "end-to-end-testing"],
         engines={"node": ">=18"}, bin={"truvd": "truvd.cjs"}, optionalDependencies=optional)
