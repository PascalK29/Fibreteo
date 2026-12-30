import numpy as np
from sklearn.ensemble import IsolationForest

from app.models.telemetry import TelemetryMetric


def evaluate_zone_anomalies(history: list[TelemetryMetric], latest: TelemetryMetric) -> dict:
    """Detecte les derives anormales de debit, latence, perte de paquets et signal optique."""
    if len(history) < 20:
        is_hard_anomaly = (
            latest.latency_ms >= 55.0
            or latest.packet_loss_pct >= 2.5
            or latest.optical_signal_dbm <= -26.5
            or latest.saturation_pct >= 90.0
        )
        return {
            "is_anomaly": is_hard_anomaly,
            "anomaly_score": 0.85 if is_hard_anomaly else 0.12,
            "failure_probability_pct": 80.0 if is_hard_anomaly else 12.0,
            "reason": "Seuil critique dépassé sur le noeud" if is_hard_anomaly else "Comportement nominal",
        }

    features = np.array(
        [
            [
                m.download_mbps,
                m.latency_ms,
                m.packet_loss_pct,
                m.optical_signal_dbm,
                m.saturation_pct,
                m.node_temp_c,
            ]
            for m in history
        ]
    )
    current_vec = np.array(
        [
            [
                latest.download_mbps,
                latest.latency_ms,
                latest.packet_loss_pct,
                latest.optical_signal_dbm,
                latest.saturation_pct,
                latest.node_temp_c,
            ]
        ]
    )

    iso = IsolationForest(contamination=0.06, random_state=42, n_estimators=60)
    iso.fit(features)
    raw_pred = int(iso.predict(current_vec)[0])
    decision = float(iso.decision_function(current_vec)[0])

    # Z-score sur latence et debit
    mean_down = float(np.mean(features[:, 0]))
    std_down = float(np.std(features[:, 0])) + 1.0
    mean_lat = float(np.mean(features[:, 1]))
    std_lat = float(np.std(features[:, 1])) + 1.0

    down_drop_z = (mean_down - latest.download_mbps) / std_down
    lat_spike_z = (latest.latency_ms - mean_lat) / std_lat

    score = min(1.0, max(0.0, 0.5 - decision + max(0.0, down_drop_z * 0.12) + max(0.0, lat_spike_z * 0.10)))
    is_anomaly = (
        raw_pred == -1
        or down_drop_z > 2.2
        or lat_spike_z > 2.4
        or latest.optical_signal_dbm <= -26.5
        or latest.packet_loss_pct >= 2.5
    )

    reasons: list[str] = []
    if latest.optical_signal_dbm <= -26.5:
        reasons.append(f"atténuation optique sévère ({latest.optical_signal_dbm:.1f} dBm)")
    if down_drop_z > 2.0:
        reasons.append("chute brutale du débit descendant")
    if lat_spike_z > 2.0:
        reasons.append(f"hausse anormale de latence ({latest.latency_ms:.0f} ms)")
    if latest.saturation_pct >= 85.0:
        reasons.append(f"charge noeud critique ({latest.saturation_pct:.0f}%)")
    if latest.node_temp_c >= 58.0:
        reasons.append(f"température équipement élevée ({latest.node_temp_c:.0f} °C)")

    reason_text = ", ".join(reasons) if reasons else "Aucune anomalie significative"
    failure_prob = round(min(95.0, max(5.0, score * 92.0)), 1)

    return {
        "is_anomaly": bool(is_anomaly),
        "anomaly_score": round(score, 3),
        "failure_probability_pct": failure_prob,
        "reason": reason_text,
    }
