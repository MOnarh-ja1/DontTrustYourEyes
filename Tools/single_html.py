"""Pack Godot 4.7's single-threaded Web export into one offline HTML file."""
import base64
import gzip
import json
import re
from pathlib import Path

root = Path(__file__).resolve().parents[1]
web = root / "out" / "Web"
source = (web / "index.html").read_text()
config = json.loads(re.search(r"const GODOT_CONFIG = (.*);", source)[1])
config.update(persistentPaths=[], ensureCrossOriginIsolationHeaders=False)
engine = (web / "index.js").read_text()


def replace_once(s, before, after):
    if s.count(before) != 1:
        raise ValueError(f"Unexpected Godot export template near {before!r}")
    return s.replace(before, after)


# Limit the change to Godot's file loader. Do not patch browser APIs.
engine = replace_once(engine, "return fetch(file).then(function (response)",
                      "return embeddedFile(file).then(function (response)")
for suffix in (".audio.worklet.js", ".audio.position.worklet.js"):
    engine = replace_once(engine, 'return `${loadPath}' + suffix + '`;',
                          f'return workletURL("index{suffix}");')

page = (root / "Tools" / "player.html").read_text()
page = replace_once(page, "@CONFIG@", json.dumps(config, separators=(",", ":")))
page = replace_once(page, "@ENGINE@", engine.replace("</script", r"<\/script"))
header, footer = page.split("@FILES@")
with (root / "index.html").open("w", encoding="utf-8") as output:
    output.write(header)
    for name in ("index.audio.worklet.js", "index.audio.position.worklet.js",
                 "NOTICES.txt", "index.wasm", "index.pck"):
        data = ((web if name != "NOTICES.txt" else root / "Game") / name).read_bytes()
        if name in config["fileSizes"]:
            assert len(data) == config["fileSizes"][name]
            data = gzip.compress(data, compresslevel=7, mtime=0)
        output.write(f'<script type="application/octet-stream" id="{name}">')
        output.write(base64.b64encode(data).decode("ascii"))
        output.write("</script>\n")
    output.write(footer)
print("Standalone index.html", (root / "index.html").stat().st_size, "bytes")
