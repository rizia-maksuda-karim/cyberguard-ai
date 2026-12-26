"""Local demo dashboard and helper routes (enabled only when DEMO_MODE=true)."""
from functools import lru_cache
from pathlib import Path

import numpy as np
import pandas as pd
from fastapi import APIRouter
from fastapi.responses import FileResponse

from app.services import threat_model

router = APIRouter(tags=["Demo UI"])

DASHBOARD_FILE = Path(__file__).resolve().parents[1] / "static" / "dashboard.html"


@lru_cache(maxsize=1)
def _sample_flows() -> dict:
    """Build one benign (zero) flow and one synthetic probe flow matching the
    loaded Random Forest model so the dashboard can exercise /threats/analyze
    without requiring the external CICIDS2017 CSV file."""
    model = threat_model.model()
    raw_features = list(model.feature_names_in_)
    clean_features = [f.strip() for f in raw_features]

    benign_flow = {name: 0.0 for name in clean_features}

    attack_leaves: list[tuple[float, dict[int, tuple[float, float]]]] = []
    for est in model.estimators_:
        tree = est.tree_

        def walk(node: int = 0, bounds: dict | None = None) -> None:
            if bounds is None:
                bounds = {}
            if tree.feature[node] == -2:
                val = tree.value[node][0]
                if val[1] > val[0]:
                    attack_leaves.append((float(val[1]), bounds))
                return
            feat = int(tree.feature[node])
            thr = float(tree.threshold[node])
            lo, hi = bounds.get(feat, (-1e9, 1e9))
            if max(lo, thr) < hi:
                right = dict(bounds)
                right[feat] = (max(lo, thr), hi)
                walk(int(tree.children_right[node]), right)
            if lo <= min(hi, thr):
                left = dict(bounds)
                left[feat] = (lo, min(hi, thr))
                walk(int(tree.children_left[node]), left)

        walk()

    attack_leaves.sort(key=lambda item: item[0], reverse=True)
    candidates = []
    for _, bounds in attack_leaves[:40]:
        vec = np.zeros(model.n_features_in_)
        for feat, (lo, hi) in bounds.items():
            if lo > -1e8 and hi < 1e8:
                vec[feat] = (lo + hi) / 2.0
            elif lo > -1e8:
                vec[feat] = lo + abs(lo) * 0.1 + 1.0
            elif hi < 1e8:
                vec[feat] = max(0.0, hi - max(1.0, abs(hi) * 0.1))
        candidates.append(vec)

    if candidates:
        frame = pd.DataFrame(candidates, columns=raw_features)
        probs = model.predict_proba(frame)[:, list(model.classes_).index(1)]
        best_idx = int(np.argmax(probs))
        best_vec = candidates[best_idx]
        best_prob = float(probs[best_idx])
    else:
        best_vec = np.zeros(model.n_features_in_)
        best_prob = 0.0

    probe_flow = {name: round(float(val), 4) for name, val in zip(clean_features, best_vec)}

    return {
        "note": (
            "Synthetic 78-feature flows derived from the loaded Random Forest model "
            "(CICIDS2017 CSV is not included in this folder)."
        ),
        "feature_count": len(clean_features),
        "expected_probe_probability": round(best_prob, 4),
        "benign_flow": benign_flow,
        "attack_probe_flow": probe_flow,
    }


@router.get("/demo", include_in_schema=False)
def demo_dashboard():
    return FileResponse(DASHBOARD_FILE)


@router.get("/demo/sample-flows")
def demo_sample_flows():
    return _sample_flows()

