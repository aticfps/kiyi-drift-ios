"""Tells from Apple's crash reports which thread stopped and where."""
import glob, json, os
for path in glob.glob(os.path.expanduser("~/Library/Logs/DiagnosticReports/**/*.ips"), recursive=True):
    head, _, body = open(path).read().partition("\n")
    d = json.loads(body)
    if "Drift" not in d.get("procName", ""):
        continue
    print("CRASH", os.path.basename(path), d.get("exception"), d.get("termination"), d.get("asi"))
    images = d["usedImages"]
    rows = [("exception", d["lastExceptionBacktrace"])] if "lastExceptionBacktrace" in d else []
    rows += [(t.get("name") or t.get("queue") or "thread", t["frames"]) for t in d["threads"] if t.get("triggered")]
    for name, frames in rows:
        print("CRASH --", name)
        for f in frames[:45]:
            print("CRASH  ", images[f["imageIndex"]].get("name"), f.get("symbol"), f.get("symbolLocation"))
