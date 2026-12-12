"""Verify built release APK contains all ONNX models, configs, native libs, and icons."""
import hashlib
import json
import os
import zipfile

apk_path = os.path.join("build", "app", "outputs", "flutter-apk", "app-release.apk")
assert os.path.exists(apk_path), f"APK not found at {apk_path}"
apk_size = os.path.getsize(apk_path)
print(f"APK found: {apk_path} ({apk_size / (1024 * 1024):.2f} MB)")
assert apk_size > 5 * 1024 * 1024, "APK unexpectedly small"

cfg = json.load(open("assets/models/model_config.json", "r", encoding="utf-8"))

with zipfile.ZipFile(apk_path, "r") as z:
    names = set(z.namelist())
    required_assets = [
        "assets/flutter_assets/assets/models/model_config.json",
        "assets/flutter_assets/assets/models/feature_schema.json",
        "assets/flutter_assets/assets/demo/sample_trajectories.json",
        "assets/flutter_assets/assets/demo/reference_predictions.json",
    ]
    for asset in required_assets:
        assert asset in names, f"Missing asset in APK: {asset}"
        print("OK asset:", asset)

    for key, spec in cfg["models"].items():
        apk_model = "assets/flutter_assets/assets/" + spec["file"]
        assert apk_model in names, f"Missing ONNX model in APK: {apk_model}"
        digest = hashlib.sha256(z.read(apk_model)).hexdigest()
        assert digest == spec["sha256"], f"APK SHA256 mismatch for {key}"
        print(f"OK model {key}: {apk_model} (SHA256 verified)")

    native_libs = [n for n in names if n.startswith("lib/") and "onnxruntime" in n]
    assert native_libs, "Missing native libonnxruntime*.so in APK!"
    print("OK native ORT libs:", sorted(native_libs))

    res_files = [n for n in names if n.startswith("res/")]
    assert res_files, "Missing Android resources in APK!"
    assert "resources.arsc" in names, "Missing resources.arsc in APK!"
    arsc = z.read("resources.arsc")
    assert b"ic_launcher" in arsc, "Missing ic_launcher entry in resources.arsc!"
    print("OK resources count:", len(res_files), "(ic_launcher verified in resources.arsc)")
    assert "AndroidManifest.xml" in names

print("APK INTEGRITY VERIFICATION PASSED!")
