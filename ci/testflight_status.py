#!/usr/bin/env python3
"""Report a TestFlight build's processing state and add it to the internal group.

Runs on Codemagic with the App Store Connect integration, which provides
APP_STORE_CONNECT_ISSUER_ID, APP_STORE_CONNECT_KEY_IDENTIFIER and
APP_STORE_CONNECT_PRIVATE_KEY. Key material is never printed.

It never submits for external review, never changes export compliance and
never touches App Store distribution. It only reads build state and, once the
build is valid, links it to the internal group named in TF_GROUP.
"""
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

import jwt

API = "https://api.appstoreconnect.apple.com/v1"
BUNDLE = os.environ.get("BUNDLE_ID", "com.aticfps.kiyidrift")
VERSION = os.environ.get("TF_BUILD", "").strip()
GROUP = os.environ.get("TF_GROUP", "Kıyı Drift Dahili")
WAIT_MINUTES = int(os.environ.get("TF_WAIT_MINUTES", "30"))


def token():
    names = ["APP_STORE_CONNECT_ISSUER_ID", "APP_STORE_CONNECT_KEY_IDENTIFIER", "APP_STORE_CONNECT_PRIVATE_KEY"]
    missing = [n for n in names if not os.environ.get(n)]
    if missing:
        print("RESULT credentials_missing " + ",".join(missing))
        sys.exit(2)
    now = int(time.time())
    return jwt.encode(
        {"iss": os.environ[names[0]], "iat": now, "exp": now + 900, "aud": "appstoreconnect-v1"},
        os.environ[names[2]].replace("\\n", "\n"),
        algorithm="ES256",
        headers={"kid": os.environ[names[1]], "typ": "JWT"},
    )


def call(path, method="GET", body=None):
    req = urllib.request.Request(
        path if path.startswith("http") else API + path,
        method=method,
        data=json.dumps(body).encode() if body is not None else None,
        headers={"Authorization": "Bearer " + token(), "Content-Type": "application/json"},
    )
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            raw = r.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        print(f"RESULT api_error {e.code} {method} {path.split('?')[0]}")
        print(e.read().decode()[:800])
        sys.exit(3)


def q(params):
    return "?" + urllib.parse.urlencode(params)


def find_build(app_id):
    params = {"filter[app]": app_id, "sort": "-uploadedDate", "limit": "5", "include": "preReleaseVersion"}
    if VERSION:
        params["filter[version]"] = VERSION
    data = call("/builds" + q(params))
    builds = data.get("data", [])
    return builds[0] if builds else None


def main():
    apps = call("/apps" + q({"filter[bundleId]": BUNDLE})).get("data", [])
    if not apps:
        print("RESULT app_not_found " + BUNDLE)
        sys.exit(4)
    app_id = apps[0]["id"]
    deadline = time.time() + WAIT_MINUTES * 60
    while True:
        build = find_build(app_id)
        if build is None:
            state = "NOT_VISIBLE_YET"
        else:
            state = build["attributes"].get("processingState")
        print(time.strftime("%H:%M:%S"), "build", VERSION or "latest", "processing", state, flush=True)
        if state in ("VALID", "FAILED", "INVALID") or time.time() > deadline:
            break
        time.sleep(60)
    if build is None or state != "VALID":
        print(f"RESULT not_ready {state}")
        sys.exit(0 if state in ("PROCESSING", "NOT_VISIBLE_YET") else 5)
    attrs = build["attributes"]
    bid = build["id"]
    print("build id", bid, "version", attrs.get("version"), "uploaded", attrs.get("uploadedDate"),
          "expired", attrs.get("expired"), "usesNonExemptEncryption", attrs.get("usesNonExemptEncryption"))
    detail = call(f"/builds/{bid}/buildBetaDetail").get("data", {}).get("attributes", {})
    internal = detail.get("internalBuildState")
    print("internalBuildState", internal)
    groups = call(f"/apps/{app_id}/betaGroups" + q({"limit": "50"})).get("data", [])
    for g in groups:
        print("group", repr(g["attributes"]["name"]), "internal", g["attributes"].get("isInternalGroup"))
    group = next((g for g in groups if g["attributes"]["name"] == GROUP), None)
    if group is None:
        print("RESULT group_not_found " + GROUP)
        sys.exit(6)
    if not group["attributes"].get("isInternalGroup"):
        print("RESULT group_is_external_refusing " + GROUP)
        sys.exit(7)
    linked = call(f"/betaGroups/{group['id']}/relationships/builds" + q({"limit": "200"})).get("data", [])
    if any(b["id"] == bid for b in linked):
        print("group already has build")
    else:
        call(f"/betaGroups/{group['id']}/relationships/builds", "POST", {"data": [{"type": "builds", "id": bid}]})
        print("added build to group")
    detail = call(f"/builds/{bid}/buildBetaDetail").get("data", {}).get("attributes", {})
    internal = detail.get("internalBuildState")
    print(f"RESULT ok version={attrs.get('version')} internalBuildState={internal} group={GROUP}")


if __name__ == "__main__":
    main()
