"""Verify exact parity between Dart-extracted features, ONNX models, and Python reference."""
import json
import shutil
import subprocess
import numpy as np
import onnxruntime as ort

dart_exe = shutil.which("dart") or "dart.bat"
dart_json = subprocess.check_output(
    [dart_exe, "run", "tool/dump_dart_features.dart"],
    text=True,
)
dart_samples = json.loads(dart_json)
ref_samples = json.load(open("assets/demo/reference_predictions.json", "r", encoding="utf-8"))
cfg = json.load(open("assets/models/model_config.json", "r", encoding="utf-8"))

sessions = {
    k: ort.InferenceSession("assets/" + spec["file"], providers=["CPUExecutionProvider"])
    for k, spec in cfg["models"].items()
}

assert len(dart_samples) == len(ref_samples) == 6
max_feat_err = 0.0
max_strict_prob_err = 0.0
max_e2e_ens_err = 0.0
label_mismatches = 0

for dart_s, ref_s in zip(dart_samples, ref_samples):
    assert dart_s["video"] == ref_s["video"]
    dart_feat = np.array([dart_s["features"]], dtype=np.float32)
    ref_feat = np.array([ref_s["features"]], dtype=np.float32)
    feat_err = float(np.max(np.abs(dart_feat - ref_feat)))
    max_feat_err = max(max_feat_err, feat_err)

    # 1) Strict ONNX Runtime parity using reference features
    strict_probs = {}
    for k, sess in sessions.items():
        spec = cfg["models"][k]
        out = sess.run([spec["output"]], {spec["input"]: ref_feat})[0]
        p = float(out[0][spec["positive_class_index"]])
        strict_probs[k] = p
        max_strict_prob_err = max(max_strict_prob_err, abs(p - ref_s["probabilities"][k]))
    strict_ens = sum(strict_probs[k] for k in cfg["active_models"]) / len(cfg["active_models"])
    max_strict_prob_err = max(max_strict_prob_err, abs(strict_ens - ref_s["selected_probability"]))

    # 2) End-to-end Dart-extracted features -> ONNX Runtime parity
    e2e_probs = {}
    for k, sess in sessions.items():
        spec = cfg["models"][k]
        out = sess.run([spec["output"]], {spec["input"]: dart_feat})[0]
        e2e_probs[k] = float(out[0][spec["positive_class_index"]])
    e2e_ens = sum(e2e_probs[k] for k in cfg["active_models"]) / len(cfg["active_models"])
    max_e2e_ens_err = max(max_e2e_ens_err, abs(e2e_ens - ref_s["selected_probability"]))

    votes = sum(1 for k in cfg["active_models"] if e2e_probs[k] >= cfg["threshold"])
    pred_lbl = 1 if votes >= 2 else 0
    if pred_lbl != ref_s["selected_label"]:
        label_mismatches += 1
    print(
        f"Sample {dart_s['video']}: feat_err={feat_err:.2e}, "
        f"strict_ens={strict_ens:.6f}, e2e_ens={e2e_ens:.6f}, "
        f"ref_lbl={ref_s['selected_label']}, pred={pred_lbl}"
    )

print(
    f"SUMMARY: max_feat_err={max_feat_err:.2e}, "
    f"max_strict_prob_err={max_strict_prob_err:.2e}, "
    f"max_e2e_ens_err={max_e2e_ens_err:.2e}, "
    f"label_mismatches={label_mismatches}"
)
assert max_feat_err < 1e-5
assert max_strict_prob_err < 1e-5
assert max_e2e_ens_err < 1e-2
assert label_mismatches == 0
print("ONNX PARITY CHECK PASSED!")
