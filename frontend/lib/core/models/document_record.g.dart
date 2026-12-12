// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'document_record.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DocumentRecord _$DocumentRecordFromJson(Map<String, dynamic> json) =>
    _DocumentRecord(
      id: (json['id'] as num).toInt(),
      recordNo: json['record_no'] as String,
      title: json['title'] as String,
      status: json['status'] as String,
      classification: json['classification'] as String,
      watermarkMode: json['watermark_mode'] as String? ?? 'inherit',
      memberNumber: json['member_number'] as String?,
      memberName: json['member_name'] as String?,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
      documentType: json['document_type'] as String?,
      department: json['department'] as String?,
      folderPath: json['folder_path'] as String?,
      currentVersionNo: (json['current_version_no'] as num?)?.toInt(),
      ownerName: json['owner_name'] as String?,
      mimeType: json['mime_type'] as String?,
      fileName: json['file_name'] as String?,
      sizeBytes: _intFromDynamic(json['size_bytes']),
      pageCount: _intFromDynamic(json['page_count']),
      pageCountEstimated: json['page_count_estimated'] == null
          ? false
          : _boolFromDynamic(json['page_count_estimated']),
      storageProvider: json['storage_provider'] as String?,
      retentionClassId: _intFromDynamic(json['retention_class_id']),
      retentionClassName: json['retention_class_name'] as String?,
      retentionDueAt: json['retention_due_at'] as String?,
      departmentId: _intFromDynamic(json['department_id']),
      ownerId: _intFromDynamic(json['owner_id']),
      clientId: _intFromDynamic(json['client_id']),
      clientName: json['client_name'] as String?,
      documentTypeId: _intFromDynamic(json['document_type_id']),
      folderId: _intFromDynamic(json['folder_id']),
      workflowInstanceId: _intFromDynamic(json['workflow_instance_id']),
      workflowStatus: json['workflow_status'] as String?,
      workflowName: json['workflow_name'] as String?,
      workflowStepName: json['workflow_step_name'] as String?,
      workflowStepOrder: _intFromDynamic(json['workflow_step_order']),
      workflowStepCount: _intFromDynamic(json['workflow_step_count']),
      workflowStartedAt: json['workflow_started_at'] as String?,
      workflowCompletedAt: json['workflow_completed_at'] as String?,
      workflowWaitingOn: json['workflow_waiting_on'] as String?,
      capabilities: (json['capabilities'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
    );

Map<String, dynamic> _$DocumentRecordToJson(_DocumentRecord instance) =>
    <String, dynamic>{
      'id': instance.id,
      'record_no': instance.recordNo,
      'title': instance.title,
      'status': instance.status,
      'classification': instance.classification,
      'watermark_mode': instance.watermarkMode,
      'member_number': instance.memberNumber,
      'member_name': instance.memberName,
      'created_at': instance.createdAt,
      'updated_at': instance.updatedAt,
      'document_type': instance.documentType,
      'department': instance.department,
      'folder_path': instance.folderPath,
      'current_version_no': instance.currentVersionNo,
      'owner_name': instance.ownerName,
      'mime_type': instance.mimeType,
      'file_name': instance.fileName,
      'size_bytes': instance.sizeBytes,
      'page_count': instance.pageCount,
      'page_count_estimated': instance.pageCountEstimated,
      'storage_provider': instance.storageProvider,
      'retention_class_id': instance.retentionClassId,
      'retention_class_name': instance.retentionClassName,
      'retention_due_at': instance.retentionDueAt,
      'department_id': instance.departmentId,
      'owner_id': instance.ownerId,
      'client_id': instance.clientId,
      'client_name': instance.clientName,
      'document_type_id': instance.documentTypeId,
      'folder_id': instance.folderId,
      'workflow_instance_id': instance.workflowInstanceId,
      'workflow_status': instance.workflowStatus,
      'workflow_name': instance.workflowName,
      'workflow_step_name': instance.workflowStepName,
      'workflow_step_order': instance.workflowStepOrder,
      'workflow_step_count': instance.workflowStepCount,
      'workflow_started_at': instance.workflowStartedAt,
      'workflow_completed_at': instance.workflowCompletedAt,
      'workflow_waiting_on': instance.workflowWaitingOn,
      'capabilities': instance.capabilities,
    };
