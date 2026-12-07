// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'permission_matrix_cell.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PermissionMatrixCell _$PermissionMatrixCellFromJson(
  Map<String, dynamic> json,
) => _PermissionMatrixCell(
  roleId: (json['role_id'] as num).toInt(),
  module: json['module'] as String,
  canView: _boolFromInt(json['can_view']),
  canEdit: _boolFromInt(json['can_edit']),
  canCreate: json['can_create'] == null
      ? false
      : _boolFromInt(json['can_create']),
  canDelete: json['can_delete'] == null
      ? false
      : _boolFromInt(json['can_delete']),
  canExport: json['can_export'] == null
      ? false
      : _boolFromInt(json['can_export']),
  canConfigure: json['can_configure'] == null
      ? false
      : _boolFromInt(json['can_configure']),
  roleName: json['role_name'] as String?,
);

Map<String, dynamic> _$PermissionMatrixCellToJson(
  _PermissionMatrixCell instance,
) => <String, dynamic>{
  'role_id': instance.roleId,
  'module': instance.module,
  'can_view': instance.canView,
  'can_edit': instance.canEdit,
  'can_create': instance.canCreate,
  'can_delete': instance.canDelete,
  'can_export': instance.canExport,
  'can_configure': instance.canConfigure,
  'role_name': instance.roleName,
};
