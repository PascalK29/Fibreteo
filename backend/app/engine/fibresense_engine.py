from app.models.location import Zone


def diagnose_fibresense(
    zone: Zone,
    download_mbps: float,
    upload_mbps: float,
    latency_ms: float,
    packet_loss_pct: float,
    optical_signal_dbm: float,
    local_wifi_rssi_dbm: float = -55.0,
) -> dict:
    """Correle la mesure de l'abonne avec l'etat temps reel de la zone pour identifier la cause probable."""
    zone_ratio = download_mbps / max(zone.current_download_mbps, 1.0)

    if zone.current_weather == "RED" or optical_signal_dbm <= -27.0:
        if optical_signal_dbm <= -27.0 and zone.current_weather != "RED":
            return {
                "quality_label": "Défaut optique",
                "root_cause_code": "SIGNAL_OPTIQUE_FAIBLE",
                "probable_cause": f"Affaiblissement du signal optique détecté sur votre box ({optical_signal_dbm:.1f} dBm). Le reste de {zone.name} fonctionne normalement.",
                "recommendation": "Vérifiez que la jarretière optique n'est pas pliée puis redémarrez votre box. Si le signal reste sous -26 dBm, demandez une visite technicien.",
                "confidence_pct": 92.0,
            }
        return {
            "quality_label": "Panne détectée",
            "root_cause_code": "PANNE_ZONE",
            "probable_cause": f"Incident réseau confirmé sur la zone {zone.name} (saturation {zone.current_saturation_pct:.0f}%, latence {zone.current_latency_ms:.0f} ms). Nos équipes sont déjà mobilisées.",
            "recommendation": "Activez votre Box Virtuelle pour basculer votre téléphone en relais Wi-Fi 4G/5G Moov le temps du rétablissement.",
            "confidence_pct": 95.0,
        }

    if local_wifi_rssi_dbm <= -74.0 and zone_ratio < 0.65:
        return {
            "quality_label": "Signal Wi-Fi faible",
            "root_cause_code": "WIFI_LOCAL",
            "probable_cause": f"Le réseau fibre à {zone.name} est stable, mais la réception Wi-Fi de votre appareil est faible ({local_wifi_rssi_dbm:.0f} dBm).",
            "recommendation": "Rapprochez-vous de la Box Fibre Moov, utilisez la bande 5 GHz ou branchez un câble Ethernet.",
            "confidence_pct": 89.0,
        }

    if zone.current_weather == "ORANGE" or zone.current_saturation_pct >= 72.0 or latency_ms >= 30.0:
        return {
            "quality_label": "Débit réduit",
            "root_cause_code": "SATURATION_POINTE",
            "probable_cause": f"Forte affluence temporaire sur le noeud de {zone.name} (charge à {zone.current_saturation_pct:.0f}%).",
            "recommendation": "Le streaming et la navigation restent fluides. Reportez les gros téléchargements au créneau conseillé dans Météo Fibre.",
            "confidence_pct": 91.0,
        }

    if packet_loss_pct >= 1.5:
        return {
            "quality_label": "Instable",
            "root_cause_code": "PERTE_PAQUETS",
            "probable_cause": f"Perturbation ponctuelle détectée ({packet_loss_pct:.1f}% de perte de paquets) entre votre box et le noeud {zone.name}.",
            "recommendation": "Redémarrez la box pendant 30 secondes. Si les micro-coupures persistent, signalez l'incident depuis l'application.",
            "confidence_pct": 84.0,
        }

    return {
        "quality_label": "Excellent" if download_mbps >= 350.0 and latency_ms <= 16.0 else "Bon",
        "root_cause_code": "RESEAU_NOMINAL",
        "probable_cause": f"Aucune anomalie détectée sur votre ligne ni sur le secteur {zone.name}.",
        "recommendation": "Votre connexion est au top pour le télétravail, la vidéo 4K et les téléchargements.",
        "confidence_pct": 96.0,
    }
