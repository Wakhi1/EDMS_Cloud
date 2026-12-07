/// Mirrors backend/routes/license.routes.js's response for
/// GET /api/license/status, POST /install, /activate and /check.
///
/// [status] is one of: active, grace, lapsed, clock_rollback, revoked,
/// expired, not_installed, tampered, not_configured.
class LicenseStatus {
  const LicenseStatus({
    required this.active,
    this.status,
    this.reason,
    this.message,
    this.warning,
    this.companyName,
    this.companyCode,
    this.licenseType,
    this.licenseKey,
    this.expiresAt,
    this.countdown,
    this.maxUsers,
    this.checkInHours,
    this.graceDays,
    this.lastOnlineCheckAt,
    this.lastCheckError,
    this.checkDueAt,
    this.graceEndsAt,
    this.enabledModules = const [],
  });

  final bool active;
  final String? status;
  final String? reason;
  final String? message;
  final String? warning;
  final String? companyName;
  final String? companyCode;
  final String? licenseType;
  final String? licenseKey;
  final String? expiresAt;
  final String? countdown;
  final int? maxUsers;
  final num? checkInHours;
  final num? graceDays;
  final String? lastOnlineCheckAt;
  final String? lastCheckError;
  final String? checkDueAt;
  final String? graceEndsAt;
  final List<String> enabledModules;

  bool get inGrace => status == 'grace';

  /// A license is on file but currently can't be used (vs. none installed).
  bool get hasLicense => companyCode != null;

  factory LicenseStatus.fromJson(Map<String, dynamic> json) {
    return LicenseStatus(
      active: (json['allowAccess'] ?? json['active']) == true,
      status: json['status'] as String?,
      reason: json['reason'] as String?,
      message: json['message'] as String?,
      warning: json['warning'] as String?,
      companyName: json['companyName'] as String?,
      companyCode: json['companyCode'] as String?,
      licenseType: json['licenseType'] as String?,
      licenseKey: json['licenseKey'] as String?,
      expiresAt: json['expiresAt'] as String?,
      countdown: json['countdown'] as String?,
      maxUsers: (json['maxUsers'] as num?)?.toInt(),
      checkInHours: json['checkInHours'] as num?,
      graceDays: json['graceDays'] as num?,
      lastOnlineCheckAt: json['lastOnlineCheckAt'] as String?,
      lastCheckError: json['lastCheckError'] as String?,
      checkDueAt: json['checkDueAt'] as String?,
      graceEndsAt: json['graceEndsAt'] as String?,
      enabledModules: (json['enabledModules'] as List?)?.map((e) => '$e').toList() ?? const [],
    );
  }
}
