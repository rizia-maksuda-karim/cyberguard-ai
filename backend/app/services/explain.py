"""SHAP: which features pushed the model towards "attack"."""
import numpy as np
import shap

from app.services import threat_model

_explainer = shap.TreeExplainer(threat_model.model())


def reasons(flow: dict, top: int = 3) -> list[str]:
    frame = threat_model.to_frame([flow])
    values = _explainer.shap_values(frame)
    attack = list(threat_model.model().classes_).index(1)
    # Older SHAP returns one array per class, newer one (rows, features, classes).
    row = values[attack][0] if isinstance(values, list) else np.asarray(values)[0, :, attack]

    order = np.argsort(row)[::-1][:top]
    return [
        f"{frame.columns[i].strip()} = {frame.iat[0, i]:,.6g} raised the risk by {row[i] * 100:.0f}%"
        for i in order
        if row[i] > 0
    ]
