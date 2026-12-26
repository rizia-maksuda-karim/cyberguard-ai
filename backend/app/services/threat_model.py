"""Loads the Random Forest trained in ai/project_step_1.ipynb and runs it."""
from pathlib import Path

import joblib
import numpy as np
import pandas as pd

MODEL_PATH = Path(__file__).resolve().parents[3] / "ai" / "cyberguard_random_forest_model.pkl"

_model = joblib.load(MODEL_PATH)

# CICIDS2017 column names carry stray spaces, so match them stripped.
FEATURES = list(_model.feature_names_in_)


def model():
    return _model


def to_frame(flows: list[dict]) -> pd.DataFrame:
    rows = []
    for index, flow in enumerate(flows):
        clean = {str(k).strip(): v for k, v in flow.items()}
        missing = [f.strip() for f in FEATURES if f.strip() not in clean]
        if missing:
            raise ValueError(f"Flow {index} is missing {len(missing)} features, e.g. {missing[:3]}")
        rows.append([clean[f.strip()] for f in FEATURES])

    frame = pd.DataFrame(rows, columns=FEATURES).apply(pd.to_numeric, errors="coerce")
    # Same cleaning as the notebook: inf and NaN become 0.
    return frame.replace([np.inf, -np.inf], np.nan).fillna(0)


def predict(flows: list[dict]) -> list[float]:
    """Return the attack probability (0-1) of every flow."""
    attack_column = list(_model.classes_).index(1)
    return [float(p) for p in _model.predict_proba(to_frame(flows))[:, attack_column]]
