#!/usr/bin/env bash
set -euo pipefail

bundle=$1
bundletool=$2
certificate_sha256=$3
minimum_version_code=$4

jarsigner -J-Duser.language=en -verify "$bundle" | awk '/^jar verified\.$/ { verified = 1 } END { exit !verified }'
actual_sha256=$(keytool -J-Duser.language=en -printcert -jarfile "$bundle" | awk '/SHA256:/ { print $2 }')
[[ "$actual_sha256" == "$certificate_sha256" ]] || {
  echo "The bundle is signed by a different upload certificate." >&2
  exit 1
}
java -jar "$bundletool" validate --bundle="$bundle"
manifest=$(java -jar "$bundletool" dump manifest --bundle="$bundle")
bundle_config=$(java -jar "$bundletool" dump config --bundle="$bundle")
grep -q PAGE_ALIGNMENT_16K <<<"$bundle_config"
python3 - "$bundle" "$minimum_version_code" "$manifest" <<'PY'
import struct
import sys
import xml.etree.ElementTree as ET
from zipfile import ZipFile

bundle, minimum_version, manifest = sys.argv[1:]
android = "{http://schemas.android.com/apk/res/android}"
root = ET.fromstring(manifest)
if root.get("package") != "appinventor.ai_theyyamwiki.theyyam_calendar":
    sys.exit("Unexpected Play package ID.")
if int(root.get(android + "versionCode", "0")) < int(minimum_version):
    sys.exit("The version code is below the release minimum.")
sdk = root.find("uses-sdk")
if sdk is None or int(sdk.get(android + "targetSdkVersion", "0")) < 36:
    sys.exit("The bundle must target Android API 36 or higher.")
# Near Kavu reads the location only while it is open (foreground). Background
# location would need a separate Play declaration, so it must never appear.
location_permissions = {
    "android.permission.ACCESS_BACKGROUND_LOCATION",
}
permissions = {
    entry.get(android + "name", "") for entry in root
    if entry.tag.startswith("uses-permission")
}
if permissions & location_permissions:
    sys.exit("The Play bundle requests background location.")

if any("AD_ID" in name or "AD_SERVICES" in name or "ADSERVICES" in name
       for name in permissions):
    sys.exit("The Play bundle requests unexpected advertising permissions.")

with ZipFile(bundle) as archive:
    forbidden = (
        b"Lcom/google/android/gms/ads/",
        b"Lcom/google/ads/mediation/",
        b"Lcom/google/android/ump/",
        b"Lio/flutter/plugins/googlemobileads/",
    )
    for name in archive.namelist():
        if name.endswith(".dex") and any(
            marker in archive.read(name) for marker in forbidden
        ):
            sys.exit(f"Advertising SDK classes found in {name}.")

    libraries = [
        name for name in archive.namelist()
        if name.endswith(".so") and any(
            f"/lib/{abi}/" in name for abi in ("arm64-v8a", "x86_64")
        )
    ]
    if not libraries:
        sys.exit("No 64-bit native libraries found.")
    for name in libraries:
        elf = archive.read(name)
        if elf[:6] != b"\x7fELF\x02\x01":
            sys.exit(f"Unexpected 64-bit ELF header: {name}")
        offset = struct.unpack_from("<Q", elf, 32)[0]
        entry_size, entry_count = struct.unpack_from("<HH", elf, 54)
        segments = [
            struct.unpack_from("<IIQQQQQQ", elf, offset + i * entry_size)
            for i in range(entry_count)
        ]
        loads = [segment for segment in segments if segment[0] == 1]
        if not loads or any(
            alignment < 16384 or (file_offset - virtual_address) % 16384
            for _, _, file_offset, virtual_address, _, _, _, alignment in loads
        ):
            sys.exit(f"Native library fails 16 KB ELF alignment: {name}")

print(f"Validated Play package, version, target SDK, upload certificate and {len(libraries)} native libraries. No advertising SDK classes or permissions.")
PY
