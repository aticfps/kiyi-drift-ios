#!/usr/bin/env python3
"""Temporary App Store signing through the App Store Connect API.

Apple's cloud-managed signing breaks when the team name has non-ASCII letters
(the designated requirement stores the certificate name decomposed, so the app
fails its own requirement and uploads are rejected as "Invalid Signature").
This creates a short-lived distribution certificate from a CSR made on the
runner, and an App Store profile for it, so the runner can sign with an
explicit requirement. cleanup revokes both afterwards.

  temp_signing.py create CSR_PEM OUT_DIR   writes cert.cer, app.mobileprovision, ids.json
  temp_signing.py cleanup IDS_JSON
"""
import base64
import json
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import testflight_status as t  # noqa: E402


def csr_body(path):
    text = open(path).read()
    return "".join(line for line in text.splitlines() if "-----" not in line)


def create(csr, out):
    bundle = os.environ["BUNDLE_ID"]
    found = t.call("/bundleIds" + t.q({"filter[identifier]": bundle, "limit": 5}))
    ids = [b["id"] for b in found.get("data", []) if b["attributes"]["identifier"] == bundle]
    if not ids:
        print("RESULT bundle_id_missing " + bundle)
        sys.exit(4)
    existing = t.call("/certificates" + t.q({"filter[certificateType]": "DISTRIBUTION", "limit": 50}))
    print("distribution certificates before:", len(existing.get("data", [])))
    for c in existing.get("data", []):
        a = c["attributes"]
        print("  ", a.get("displayName"), a.get("expirationDate", "")[:10])
    # Free a slot when asked: the one distribution certificate expiring on that date.
    gone = os.environ.get("REVOKE_EXPIRING", "").strip()
    if gone:
        match = [c for c in existing.get("data", []) if c["attributes"].get("expirationDate", "").startswith(gone)]
        if len(match) != 1:
            print(f"RESULT revoke_ambiguous {len(match)} certificates expire on {gone}")
            sys.exit(5)
        t.call(f"/certificates/{match[0]['id']}", "DELETE")
        print("revoked distribution certificate expiring", gone, match[0]["id"])
    cert = t.call("/certificates", "POST", {"data": {"type": "certificates", "attributes": {
        "certificateType": "DISTRIBUTION", "csrContent": csr_body(csr)}}})["data"]
    record = {"certificate": cert["id"]}
    json.dump(record, open(os.path.join(out, "ids.json"), "w"))
    open(os.path.join(out, "cert.cer"), "wb").write(base64.b64decode(cert["attributes"]["certificateContent"]))
    name = "KiyiDrift CI " + time.strftime("%Y%m%d%H%M%S")
    profile = t.call("/profiles", "POST", {"data": {"type": "profiles", "attributes": {
        "name": name, "profileType": "IOS_APP_STORE"}, "relationships": {
        "bundleId": {"data": {"type": "bundleIds", "id": ids[0]}},
        "certificates": {"data": [{"type": "certificates", "id": cert["id"]}]}}}})["data"]
    record["profile"] = profile["id"]
    json.dump(record, open(os.path.join(out, "ids.json"), "w"))
    open(os.path.join(out, "app.mobileprovision"), "wb").write(base64.b64decode(profile["attributes"]["profileContent"]))
    print("RESULT created certificate", cert["id"], "profile", profile["id"])


def cleanup(path):
    if not os.path.exists(path):
        print("nothing to clean up")
        return
    record = json.load(open(path))
    for kind in ("profile", "certificate"):
        if kind in record:
            t.call(f"/{kind}s/{record[kind]}", "DELETE")
            print("removed", kind, record[kind])


if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "create":
        create(sys.argv[2], sys.argv[3])
    elif len(sys.argv) == 3 and sys.argv[1] == "cleanup":
        cleanup(sys.argv[2])
    else:
        print(__doc__)
        sys.exit(1)
