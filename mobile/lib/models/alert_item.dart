class AlertItem {
  final int id;
  final String alertCode;
  final String zoneSlug;
  final String zoneName;
  final String nodeCode;
  final String severity;
  final String priorityCode;
  final double failureProbabilityPct;
  final int horizonHours;
  final int estimatedImpacted;
  final String title;
  final String description;
  final String status;
  final String? assignedTechnicianName;

  const AlertItem({
    required this.id,
    required this.alertCode,
    required this.zoneSlug,
    required this.zoneName,
    required this.nodeCode,
    required this.severity,
    required this.priorityCode,
    required this.failureProbabilityPct,
    required this.horizonHours,
    required this.estimatedImpacted,
    required this.title,
    required this.description,
    required this.status,
    required this.assignedTechnicianName,
  });

  factory AlertItem.fromJson(Map<String, dynamic> json) {
    return AlertItem(
      id: json['id'] as int,
      alertCode: json['alert_code'] as String,
      zoneSlug: json['zone_slug'] as String,
      zoneName: json['zone_name'] as String,
      nodeCode: json['node_code'] as String,
      severity: json['severity'] as String,
      priorityCode: json['priority_code'] as String,
      failureProbabilityPct: (json['failure_probability_pct'] as num).toDouble(),
      horizonHours: json['horizon_hours'] as int,
      estimatedImpacted: json['estimated_impacted'] as int,
      title: json['title'] as String,
      description: json['description'] as String,
      status: json['status'] as String,
      assignedTechnicianName: json['assigned_technician_name'] as String?,
    );
  }
}
