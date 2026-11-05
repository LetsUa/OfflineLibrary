# Offline Library: check that every book in kiwix-serve opens and is searchable.
import re, sys, time, urllib.request, urllib.parse
BASE = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:8090"
def get(path):
    t = time.time()
    r = urllib.request.urlopen(BASE + path, timeout=60)
    return r.status, r.read(), time.time() - t
st, cat, _ = get("/catalog/v2/entries?count=100")
entries = re.findall(r"<entry>(.*?)</entry>", cat.decode(), re.S)
print("books in catalog:", len(entries))
bad = 0
for e in entries:
    title = re.search(r"<title>(.*?)</title>", e).group(1)
    m = re.search(r'href="(/content/[^"]+)"[^>]*type="text/html"', e) or re.search(r'type="text/html"[^>]*href="(/content/[^"]+)"', e)
    path = m.group(1); book = path.split("/")[2]
    try:
        s1, body, d1 = get(path)
        s2, res, d2 = get("/search?" + urllib.parse.urlencode({"books.name": book, "pattern": "water"}))
        res = res.decode("utf-8", "replace")
        n = re.search(r"of <b>([\d,]+)</b>", res) or re.search(r"([\d,]+) results", res)
        hits = n.group(1) if n else "?"
        print("%-34s %-42s page %s %6d KB %.2fs | search 'water' %s hits %.2fs" % (title[:34], book[:42], s1, len(body) // 1024, d1, hits, d2))
    except Exception as ex:
        bad += 1; print("%-34s %-42s FAILED: %s" % (title[:34], book[:42], ex))
print("failures:", bad)
sys.exit(1 if bad else 0)
