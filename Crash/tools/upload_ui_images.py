"""Upload UI PNGs to Roblox via Open Cloud. Key read from .secrets/opencloud.key (never printed).
Usage: python3 tools/upload_ui_images.py <userId> [name ...]   -> writes assets/upload_ui/asset_ids.json"""
import json, os, sys, time, uuid, urllib.request, urllib.error
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KEY = open(os.path.join(ROOT, ".secrets", "opencloud.key")).read().strip()
SRC = os.path.join(ROOT, "assets", "upload_ui")
OUT = os.path.join(SRC, "asset_ids.json")
USER = sys.argv[1]
names = sys.argv[2:] or sorted(f[:-4] for f in os.listdir(SRC) if f.endswith(".png"))
ids = json.load(open(OUT)) if os.path.exists(OUT) else {}

def req(method, url, data=None, headers=None):
    h = {"x-api-key": KEY}; h.update(headers or {})
    r = urllib.request.Request(url, data=data, method=method, headers=h)
    try:
        with urllib.request.urlopen(r, timeout=60) as resp:
            return resp.status, json.loads(resp.read() or b"{}")
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode(errors="replace")[:300]

for n in names:
    if ids.get(n):
        print(n, "already", ids[n]); continue
    meta = {"assetType": "Decal", "displayName": "Crash_" + n, "description": "Crash UI " + n,
            "creationContext": {"creator": {"userId": USER}}}
    b = uuid.uuid4().hex
    body = (f'--{b}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{json.dumps(meta)}\r\n'
            f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{n}.png"\r\nContent-Type: image/png\r\n\r\n').encode()
    body += open(os.path.join(SRC, n + ".png"), "rb").read() + f"\r\n--{b}--\r\n".encode()
    st, res = req("POST", "https://apis.roblox.com/assets/v1/assets", body, {"Content-Type": f"multipart/form-data; boundary={b}"})
    if st != 200:
        print(n, "UPLOAD FAIL", st, res); continue
    op = res.get("path") or res.get("operationId")
    if not op.startswith("operations/"): op = "operations/" + op
    aid = None
    for _ in range(30):
        st, r2 = req("GET", "https://apis.roblox.com/assets/v1/" + op)
        if st == 200 and r2.get("done"):
            aid = (r2.get("response") or {}).get("assetId"); break
        time.sleep(2)
    print(n, "->", aid if aid else f"PENDING/FAIL {st} {str(r2)[:200]}")
    if aid:
        ids[n] = aid; json.dump(ids, open(OUT, "w"), indent=1)
