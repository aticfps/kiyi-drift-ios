"""Keep generated iOS entitlements consistent with this offline app."""
from pathlib import Path
import sys, plistlib
for path in Path(sys.argv[1]).rglob("*.entitlements"):
    data = plistlib.loads(path.read_bytes())
    if "aps-environment" in data:
        del data["aps-environment"]
        path.write_bytes(plistlib.dumps(data))
    if "aps-environment" in plistlib.loads(path.read_bytes()):
        raise SystemExit("Unexpected push entitlement")
    print("Checked offline entitlements", path.name)
