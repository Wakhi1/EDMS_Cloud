// ignore_for_file: invalid_annotation_target
import 'package:freezed_annotation/freezed_annotation.dart';

part 'role_row.freezed.dart';
part 'role_row.g.dart';

/// A row from GET /api/roles.
@freezed
abstract class RoleRow with _$RoleRow {
  const factory RoleRow({
    required int id,
    required String name,
    String? description,
    @JsonKey(name: 'mfa_required', fromJson: _boolFromInt) required bool mfaRequired,
    @JsonKey(name: 'is_system_role', fromJson: _boolFromInt) required bool isSystemRole,
    /// Which records the role sees: own / department / company.
    @JsonKey(name: 'data_scope') @Default('company') String dataScope,
    /// How far it may configure people and departments: none / own_department / company.
    @JsonKey(name: 'config_scope') @Default('none') String configScope,
    @JsonKey(name: 'user_count', fromJson: _intOrZero) @Default(0) int userCount,
  }) = _RoleRow;

  factory RoleRow.fromJson(Map<String, dynamic> json) => _$RoleRowFromJson(json);
}

bool _boolFromInt(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  return false;
}

int _intOrZero(dynamic value) => value is num ? value.toInt() : int.tryParse('$value') ?? 0;
