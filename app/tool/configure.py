"""Patches the freshly generated Android, iOS and macOS projects. Safe to run more than once."""
import pathlib
import plistlib
import re
import shutil

app = pathlib.Path(__file__).resolve().parent.parent
branding = app.parent / "branding"


def edit(path, old, new, marker):
    text = path.read_text()
    if marker in text:
        return
    if old not in text:
        raise SystemExit(f"Could not patch {path}: expected to find {old!r}")
    path.write_text(text.replace(old, new, 1))


# Android: app name and network access
manifest = app / "android/app/src/main/AndroidManifest.xml"
manifest.write_text(re.sub(r'android:label="[^"]*"', 'android:label="BuySell"', manifest.read_text()))
edit(manifest, "<application",
     '<uses-permission android:name="android.permission.INTERNET"/>\n    <application',
     "android.permission.INTERNET")
edit(manifest, "<application",
     '<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>\n'
     '    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>\n    <application',
     "ACCESS_FINE_LOCATION")
# Plain HTTP is allowed in debug builds only, for the local backend. Release builds need HTTPS.
debug = app / "android/app/src/debug/AndroidManifest.xml"
edit(debug, "</manifest>",
     '    <application android:usesCleartextTraffic="true"/>\n</manifest>',
     "usesCleartextTraffic")
shutil.copytree(branding / "android/res", app / "android/app/src/main/res", dirs_exist_ok=True)

# macOS: app name, outgoing network and photo file access, icons
info = app / "macos/Runner/Configs/AppInfo.xcconfig"
info.write_text(re.sub(r"PRODUCT_NAME = .*", "PRODUCT_NAME = BuySell", info.read_text()))
for name in ("DebugProfile.entitlements", "Release.entitlements"):
    path = app / "macos/Runner" / name
    data = plistlib.loads(path.read_bytes())
    data["com.apple.security.network.client"] = True
    data["com.apple.security.files.user-selected.read-only"] = True
    data["com.apple.security.personal-information.location"] = True
    path.write_bytes(plistlib.dumps(data))
mac_info = app / "macos/Runner/Info.plist"
data = plistlib.loads(mac_info.read_bytes())
for key in ("NSLocationUsageDescription", "NSLocationWhenInUseUsageDescription"):
    data[key] = "BuySell uses your location to pin where an item can be collected."
mac_info.write_bytes(plistlib.dumps(data))
icons = app / "macos/Runner/Assets.xcassets/AppIcon.appiconset"
for png in (branding / "macos").glob("*.png"):
    shutil.copy(png, icons / png.name)
# iOS: app name, permission prompts, icons
info_plist = app / "ios/Runner/Info.plist"
data = plistlib.loads(info_plist.read_bytes())
data["CFBundleDisplayName"] = "BuySell"
data["NSPhotoLibraryUsageDescription"] = "BuySell needs your photos so you can add pictures to a listing."
data["NSCameraUsageDescription"] = "BuySell uses the camera to photograph items you list."
data["NSLocationWhenInUseUsageDescription"] = "BuySell uses your location to pin where an item can be collected."
data["NSLocalNetworkUsageDescription"] = "BuySell connects to your development server on this network."
info_plist.write_bytes(plistlib.dumps(data))
ios_icons = app / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
for png in (branding / "ios").glob("*.png"):
    shutil.copy(png, ios_icons / png.name)
print("BuySell platform settings applied.")
