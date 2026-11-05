# Offline Library: open the first and last document of each zimgit (PDF collection) ZIM.
import re, sys, urllib.request, urllib.parse
BASE = "http://127.0.0.1:8090/content/"
BOOKS = sys.argv[1:]
bad = 0
for b in BOOKS:
    db = urllib.request.urlopen(BASE + b + "/database.js", timeout=60).read().decode("utf-8", "replace")
    files = [f for grp in re.findall(r"'fp':\s*\[([^\]]*)\]", db) for f in re.findall(r"'([^']+)'", grp)]
    res = []
    for f in (files[0], files[-1]) if files else ():
        got = None
        for prefix in ("files/", ""):
            try:
                r = urllib.request.urlopen(BASE + b + "/" + prefix + urllib.parse.quote(f), timeout=120)
                body = r.read()
                got = "%s %s %d KB, starts %s" % (r.status, r.headers.get("Content-Type"), len(body) // 1024, body[:5])
                break
            except Exception as ex:
                got = "FAILED %s" % ex
        if got.startswith("FAILED"): bad += 1
        res.append("%s -> %s" % (f, got))
    print("%-38s %3d docs | %s" % (b, len(files), " | ".join(res)))
print("failures:", bad)
sys.exit(1 if bad else 0)
