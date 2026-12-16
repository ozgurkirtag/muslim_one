"""Manual Android Publisher edits. No production track or listing commit."""
import json
import os
import re
from pathlib import Path
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parent
TR = ROOT / "tr-TR"
HOST = "https://androidpublisher.googleapis.com"
EDITS = "/androidpublisher/v3/applications/com.kirtagapps.muslimone/edits"


def metadata():
    version = re.search(r"^version: .+\+(\d+)$", (ROOT.parent / "pubspec.yaml").read_text(), re.M)[1]
    def read(name, limit):
        value = (TR / f"{name}.txt").read_text().strip()
        if not 0 < len(value) <= limit:
            raise ValueError(name)
        return value
    return version, read(f"changelogs/{version}", 500), {
        "title": read("title", 30),
        "shortDescription": read("short_description", 80),
        "fullDescription": read("full_description", 4000),
    }


def api(method, path, body=None):
    binary = isinstance(body, bytes)
    headers = {"Authorization": "Bearer " + os.environ["PLAY_TOKEN"],
               "Content-Type": "application/octet-stream" if binary else "application/json"}
    if body is not None and not binary:
        body = json.dumps(body).encode()
    request = Request(HOST + path, data=body, headers=headers, method=method)
    with urlopen(request, timeout=300) as response:
        return json.loads(response.read() or b"{}")


def run(mode):
    version, notes, listing = metadata()
    if mode == "check":
        return
    if mode not in ("validate-tr", "internal-draft"):
        raise ValueError(mode)
    edit = EDITS + "/" + api("POST", EDITS, {})["id"]
    committed = False
    try:
        if mode == "validate-tr":
            api("PATCH", edit + "/listings/tr-TR", listing)
            api("POST", edit + ":validate")
            return  # Discard the temporary listing, including on success.
        track = edit + "/tracks/internal"
        existing = api("GET", track).get("releases", [])
        if any(r["status"] != "completed" for r in existing):
            raise RuntimeError("Review the current internal release first")
        bundle = Path("artifact/app-release.aab").read_bytes()
        result = api("POST", "/upload" + edit + "/bundles?uploadType=media", bundle)
        if str(result["versionCode"]) != version:
            raise ValueError("Unexpected bundle version")
        draft = {"status": "draft", "versionCodes": [version],
                 "releaseNotes": [{"language": "tr-TR", "text": notes}]}
        api("PUT", track, {"track": "internal", "releases": existing + [draft]})
        api("POST", edit + ":validate")
        api("POST", edit + ":commit")
        committed = True
    finally:
        if not committed:
            api("DELETE", edit)


if __name__ == "__main__":
    run(os.environ.get("PLAY_MODE", "check"))
