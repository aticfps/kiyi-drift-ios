#!/usr/bin/env python3
"""Drift yarışının App Store Connect'teki yeri.
  hesap.py kimlik   uygulama kimliğini (bundle id) yoksa kaydeder
  hesap.py bak      uygulama kaydı var mı bakar, varsa APP_APPLE_ID'yi GITHUB_ENV'e yazar
  hesap.py grup     iç test grubunu yoksa kurar, açık dünya oyununun iç test edenlerini ekler
Günlük herkese açık: kişi adı ya da e-posta yazdırılmaz. Hiçbir şey silinmez."""
import os, pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[2] / "ci"))
import testflight_status as t

BUNDLE = os.environ["BUNDLE_ID"]
GROUP = os.environ["TF_GROUP"]
OLD_BUNDLE, OLD_GROUP = "com.aticfps.kiyidrift", "Kıyı Drift Dahili"
assert BUNDLE == "com.aticfps.kiyidriftyarisi"


def one(rows, key, value):
    return next((r for r in rows.get("data", []) if r["attributes"][key] == value), None)


def app(bundle):
    return one(t.call("/apps" + t.q({"filter[bundleId]": bundle})), "bundleId", bundle)


def group(app_id, name):
    return one(t.call(f"/apps/{app_id}/betaGroups" + t.q({"limit": "50"})), "name", name)


def kimlik():
    if one(t.call("/bundleIds" + t.q({"filter[identifier]": BUNDLE, "limit": "5"})), "identifier", BUNDLE):
        print("RESULT kimlik_var", BUNDLE)
        return
    t.call("/bundleIds", "POST", {"data": {"type": "bundleIds", "attributes": {"identifier": BUNDLE, "name": "Kiyi Drift Yarisi", "platform": "IOS"}}})
    print("RESULT kimlik_kaydedildi", BUNDLE)


def bak():
    a = app(BUNDLE)
    if a is None:
        sys.exit("RESULT uygulama_yok: App Store Connect'te bu kimlikle yeni uygulama açılmalı: " + BUNDLE)
    print("RESULT uygulama_var", a["id"])
    if os.environ.get("GITHUB_ENV"):
        open(os.environ["GITHUB_ENV"], "a").write(f"APP_APPLE_ID={a['id']}\n")


def grup():
    a = app(BUNDLE)
    g = group(a["id"], GROUP)
    if g is None:
        g = t.call("/betaGroups", "POST", {"data": {"type": "betaGroups", "attributes": {"name": GROUP, "isInternalGroup": True, "hasAccessToAllBuilds": False},
            "relationships": {"app": {"data": {"type": "apps", "id": a["id"]}}}}})["data"]
        print("iç grup kuruldu")
    if not g["attributes"].get("isInternalGroup"):
        sys.exit("RESULT grup_disarida")
    old = app(OLD_BUNDLE)
    old = old and group(old["id"], OLD_GROUP)
    people = t.call(f"/betaGroups/{old['id']}/relationships/betaTesters" + t.q({"limit": "50"})).get("data", []) if old else []
    have = {p["id"] for p in t.call(f"/betaGroups/{g['id']}/relationships/betaTesters" + t.q({"limit": "50"})).get("data", [])}
    new = [{"type": "betaTesters", "id": p["id"]} for p in people if p["id"] not in have]
    if new:
        t.call(f"/betaGroups/{g['id']}/relationships/betaTesters", "POST", {"data": new})
    print("RESULT grup_hazir, kişi sayısı:", len(have) + len(new))


{"kimlik": kimlik, "bak": bak, "grup": grup}[sys.argv[1]]()
