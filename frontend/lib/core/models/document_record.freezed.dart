// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'document_record.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DocumentRecord {

 int get id;@JsonKey(name: 'record_no') String get recordNo; String get title; String get status; String get classification;@JsonKey(name: 'watermark_mode') String get watermarkMode;@JsonKey(name: 'member_number') String? get memberNumber;@JsonKey(name: 'member_name') String? get memberName;@JsonKey(name: 'created_at') String? get createdAt;@JsonKey(name: 'updated_at') String? get updatedAt;@JsonKey(name: 'document_type') String? get documentType; String? get department;@JsonKey(name: 'folder_path') String? get folderPath;@JsonKey(name: 'current_version_no') int? get currentVersionNo;@JsonKey(name: 'owner_name') String? get ownerName;@JsonKey(name: 'mime_type') String? get mimeType;@JsonKey(name: 'file_name') String? get fileName;@JsonKey(name: 'size_bytes', fromJson: _intFromDynamic) int? get sizeBytes;// Current version's page count; null when the file type has no
// determinable page count (or a pre-migration row not yet backfilled).
// pageCountEstimated: computed from text length rather than read from the file.
@JsonKey(name: 'page_count', fromJson: _intFromDynamic) int? get pageCount;@JsonKey(name: 'page_count_estimated', fromJson: _boolFromDynamic) bool get pageCountEstimated;@JsonKey(name: 'storage_provider') String? get storageProvider;@JsonKey(name: 'retention_class_id', fromJson: _intFromDynamic) int? get retentionClassId;@JsonKey(name: 'retention_class_name') String? get retentionClassName;@JsonKey(name: 'retention_due_at') String? get retentionDueAt;// Entity links: the record shows under its department, owner and client.
@JsonKey(name: 'department_id', fromJson: _intFromDynamic) int? get departmentId;@JsonKey(name: 'owner_id', fromJson: _intFromDynamic) int? get ownerId;@JsonKey(name: 'client_id', fromJson: _intFromDynamic) int? get clientId;@JsonKey(name: 'client_name') String? get clientName;@JsonKey(name: 'document_type_id', fromJson: _intFromDynamic) int? get documentTypeId;@JsonKey(name: 'folder_id', fromJson: _intFromDynamic) int? get folderId;// The record's latest workflow run (null = never routed): where it is
// and who it's waiting on.
@JsonKey(name: 'workflow_instance_id', fromJson: _intFromDynamic) int? get workflowInstanceId;@JsonKey(name: 'workflow_status') String? get workflowStatus;@JsonKey(name: 'workflow_name') String? get workflowName;@JsonKey(name: 'workflow_step_name') String? get workflowStepName;@JsonKey(name: 'workflow_step_order', fromJson: _intFromDynamic) int? get workflowStepOrder;@JsonKey(name: 'workflow_step_count', fromJson: _intFromDynamic) int? get workflowStepCount;@JsonKey(name: 'workflow_started_at') String? get workflowStartedAt;@JsonKey(name: 'workflow_completed_at') String? get workflowCompletedAt;@JsonKey(name: 'workflow_waiting_on') String? get workflowWaitingOn;// What the caller may do with this record (detail endpoint only; null
// from the list). See backend acl.service CAPABILITIES.
 List<String>? get capabilities;
/// Create a copy of DocumentRecord
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DocumentRecordCopyWith<DocumentRecord> get copyWith => _$DocumentRecordCopyWithImpl<DocumentRecord>(this as DocumentRecord, _$identity);

  /// Serializes this DocumentRecord to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DocumentRecord&&(identical(other.id, id) || other.id == id)&&(identical(other.recordNo, recordNo) || other.recordNo == recordNo)&&(identical(other.title, title) || other.title == title)&&(identical(other.status, status) || other.status == status)&&(identical(other.classification, classification) || other.classification == classification)&&(identical(other.watermarkMode, watermarkMode) || other.watermarkMode == watermarkMode)&&(identical(other.memberNumber, memberNumber) || other.memberNumber == memberNumber)&&(identical(other.memberName, memberName) || other.memberName == memberName)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.documentType, documentType) || other.documentType == documentType)&&(identical(other.department, department) || other.department == department)&&(identical(other.folderPath, folderPath) || other.folderPath == folderPath)&&(identical(other.currentVersionNo, currentVersionNo) || other.currentVersionNo == currentVersionNo)&&(identical(other.ownerName, ownerName) || other.ownerName == ownerName)&&(identical(other.mimeType, mimeType) || other.mimeType == mimeType)&&(identical(other.fileName, fileName) || other.fileName == fileName)&&(identical(other.sizeBytes, sizeBytes) || other.sizeBytes == sizeBytes)&&(identical(other.pageCount, pageCount) || other.pageCount == pageCount)&&(identical(other.pageCountEstimated, pageCountEstimated) || other.pageCountEstimated == pageCountEstimated)&&(identical(other.storageProvider, storageProvider) || other.storageProvider == storageProvider)&&(identical(other.retentionClassId, retentionClassId) || other.retentionClassId == retentionClassId)&&(identical(other.retentionClassName, retentionClassName) || other.retentionClassName == retentionClassName)&&(identical(other.retentionDueAt, retentionDueAt) || other.retentionDueAt == retentionDueAt)&&(identical(other.departmentId, departmentId) || other.departmentId == departmentId)&&(identical(other.ownerId, ownerId) || other.ownerId == ownerId)&&(identical(other.clientId, clientId) || other.clientId == clientId)&&(identical(other.clientName, clientName) || other.clientName == clientName)&&(identical(other.documentTypeId, documentTypeId) || other.documentTypeId == documentTypeId)&&(identical(other.folderId, folderId) || other.folderId == folderId)&&(identical(other.workflowInstanceId, workflowInstanceId) || other.workflowInstanceId == workflowInstanceId)&&(identical(other.workflowStatus, workflowStatus) || other.workflowStatus == workflowStatus)&&(identical(other.workflowName, workflowName) || other.workflowName == workflowName)&&(identical(other.workflowStepName, workflowStepName) || other.workflowStepName == workflowStepName)&&(identical(other.workflowStepOrder, workflowStepOrder) || other.workflowStepOrder == workflowStepOrder)&&(identical(other.workflowStepCount, workflowStepCount) || other.workflowStepCount == workflowStepCount)&&(identical(other.workflowStartedAt, workflowStartedAt) || other.workflowStartedAt == workflowStartedAt)&&(identical(other.workflowCompletedAt, workflowCompletedAt) || other.workflowCompletedAt == workflowCompletedAt)&&(identical(other.workflowWaitingOn, workflowWaitingOn) || other.workflowWaitingOn == workflowWaitingOn)&&const DeepCollectionEquality().equals(other.capabilities, capabilities));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,id,recordNo,title,status,classification,watermarkMode,memberNumber,memberName,createdAt,updatedAt,documentType,department,folderPath,currentVersionNo,ownerName,mimeType,fileName,sizeBytes,pageCount,pageCountEstimated,storageProvider,retentionClassId,retentionClassName,retentionDueAt,departmentId,ownerId,clientId,clientName,documentTypeId,folderId,workflowInstanceId,workflowStatus,workflowName,workflowStepName,workflowStepOrder,workflowStepCount,workflowStartedAt,workflowCompletedAt,workflowWaitingOn,const DeepCollectionEquality().hash(capabilities)]);

@override
String toString() {
  return 'DocumentRecord(id: $id, recordNo: $recordNo, title: $title, status: $status, classification: $classification, watermarkMode: $watermarkMode, memberNumber: $memberNumber, memberName: $memberName, createdAt: $createdAt, updatedAt: $updatedAt, documentType: $documentType, department: $department, folderPath: $folderPath, currentVersionNo: $currentVersionNo, ownerName: $ownerName, mimeType: $mimeType, fileName: $fileName, sizeBytes: $sizeBytes, pageCount: $pageCount, pageCountEstimated: $pageCountEstimated, storageProvider: $storageProvider, retentionClassId: $retentionClassId, retentionClassName: $retentionClassName, retentionDueAt: $retentionDueAt, departmentId: $departmentId, ownerId: $ownerId, clientId: $clientId, clientName: $clientName, documentTypeId: $documentTypeId, folderId: $folderId, workflowInstanceId: $workflowInstanceId, workflowStatus: $workflowStatus, workflowName: $workflowName, workflowStepName: $workflowStepName, workflowStepOrder: $workflowStepOrder, workflowStepCount: $workflowStepCount, workflowStartedAt: $workflowStartedAt, workflowCompletedAt: $workflowCompletedAt, workflowWaitingOn: $workflowWaitingOn, capabilities: $capabilities)';
}


}

/// @nodoc
abstract mixin class $DocumentRecordCopyWith<$Res>  {
  factory $DocumentRecordCopyWith(DocumentRecord value, $Res Function(DocumentRecord) _then) = _$DocumentRecordCopyWithImpl;
@useResult
$Res call({
 int id,@JsonKey(name: 'record_no') String recordNo, String title, String status, String classification,@JsonKey(name: 'watermark_mode') String watermarkMode,@JsonKey(name: 'member_number') String? memberNumber,@JsonKey(name: 'member_name') String? memberName,@JsonKey(name: 'created_at') String? createdAt,@JsonKey(name: 'updated_at') String? updatedAt,@JsonKey(name: 'document_type') String? documentType, String? department,@JsonKey(name: 'folder_path') String? folderPath,@JsonKey(name: 'current_version_no') int? currentVersionNo,@JsonKey(name: 'owner_name') String? ownerName,@JsonKey(name: 'mime_type') String? mimeType,@JsonKey(name: 'file_name') String? fileName,@JsonKey(name: 'size_bytes', fromJson: _intFromDynamic) int? sizeBytes,@JsonKey(name: 'page_count', fromJson: _intFromDynamic) int? pageCount,@JsonKey(name: 'page_count_estimated', fromJson: _boolFromDynamic) bool pageCountEstimated,@JsonKey(name: 'storage_provider') String? storageProvider,@JsonKey(name: 'retention_class_id', fromJson: _intFromDynamic) int? retentionClassId,@JsonKey(name: 'retention_class_name') String? retentionClassName,@JsonKey(name: 'retention_due_at') String? retentionDueAt,@JsonKey(name: 'department_id', fromJson: _intFromDynamic) int? departmentId,@JsonKey(name: 'owner_id', fromJson: _intFromDynamic) int? ownerId,@JsonKey(name: 'client_id', fromJson: _intFromDynamic) int? clientId,@JsonKey(name: 'client_name') String? clientName,@JsonKey(name: 'document_type_id', fromJson: _intFromDynamic) int? documentTypeId,@JsonKey(name: 'folder_id', fromJson: _intFromDynamic) int? folderId,@JsonKey(name: 'workflow_instance_id', fromJson: _intFromDynamic) int? workflowInstanceId,@JsonKey(name: 'workflow_status') String? workflowStatus,@JsonKey(name: 'workflow_name') String? workflowName,@JsonKey(name: 'workflow_step_name') String? workflowStepName,@JsonKey(name: 'workflow_step_order', fromJson: _intFromDynamic) int? workflowStepOrder,@JsonKey(name: 'workflow_step_count', fromJson: _intFromDynamic) int? workflowStepCount,@JsonKey(name: 'workflow_started_at') String? workflowStartedAt,@JsonKey(name: 'workflow_completed_at') String? workflowCompletedAt,@JsonKey(name: 'workflow_waiting_on') String? workflowWaitingOn, List<String>? capabilities
});




}
/// @nodoc
class _$DocumentRecordCopyWithImpl<$Res>
    implements $DocumentRecordCopyWith<$Res> {
  _$DocumentRecordCopyWithImpl(this._self, this._then);

  final DocumentRecord _self;
  final $Res Function(DocumentRecord) _then;

/// Create a copy of DocumentRecord
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? recordNo = null,Object? title = null,Object? status = null,Object? classification = null,Object? watermarkMode = null,Object? memberNumber = freezed,Object? memberName = freezed,Object? createdAt = freezed,Object? updatedAt = freezed,Object? documentType = freezed,Object? department = freezed,Object? folderPath = freezed,Object? currentVersionNo = freezed,Object? ownerName = freezed,Object? mimeType = freezed,Object? fileName = freezed,Object? sizeBytes = freezed,Object? pageCount = freezed,Object? pageCountEstimated = null,Object? storageProvider = freezed,Object? retentionClassId = freezed,Object? retentionClassName = freezed,Object? retentionDueAt = freezed,Object? departmentId = freezed,Object? ownerId = freezed,Object? clientId = freezed,Object? clientName = freezed,Object? documentTypeId = freezed,Object? folderId = freezed,Object? workflowInstanceId = freezed,Object? workflowStatus = freezed,Object? workflowName = freezed,Object? workflowStepName = freezed,Object? workflowStepOrder = freezed,Object? workflowStepCount = freezed,Object? workflowStartedAt = freezed,Object? workflowCompletedAt = freezed,Object? workflowWaitingOn = freezed,Object? capabilities = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,recordNo: null == recordNo ? _self.recordNo : recordNo // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,classification: null == classification ? _self.classification : classification // ignore: cast_nullable_to_non_nullable
as String,watermarkMode: null == watermarkMode ? _self.watermarkMode : watermarkMode // ignore: cast_nullable_to_non_nullable
as String,memberNumber: freezed == memberNumber ? _self.memberNumber : memberNumber // ignore: cast_nullable_to_non_nullable
as String?,memberName: freezed == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String?,documentType: freezed == documentType ? _self.documentType : documentType // ignore: cast_nullable_to_non_nullable
as String?,department: freezed == department ? _self.department : department // ignore: cast_nullable_to_non_nullable
as String?,folderPath: freezed == folderPath ? _self.folderPath : folderPath // ignore: cast_nullable_to_non_nullable
as String?,currentVersionNo: freezed == currentVersionNo ? _self.currentVersionNo : currentVersionNo // ignore: cast_nullable_to_non_nullable
as int?,ownerName: freezed == ownerName ? _self.ownerName : ownerName // ignore: cast_nullable_to_non_nullable
as String?,mimeType: freezed == mimeType ? _self.mimeType : mimeType // ignore: cast_nullable_to_non_nullable
as String?,fileName: freezed == fileName ? _self.fileName : fileName // ignore: cast_nullable_to_non_nullable
as String?,sizeBytes: freezed == sizeBytes ? _self.sizeBytes : sizeBytes // ignore: cast_nullable_to_non_nullable
as int?,pageCount: freezed == pageCount ? _self.pageCount : pageCount // ignore: cast_nullable_to_non_nullable
as int?,pageCountEstimated: null == pageCountEstimated ? _self.pageCountEstimated : pageCountEstimated // ignore: cast_nullable_to_non_nullable
as bool,storageProvider: freezed == storageProvider ? _self.storageProvider : storageProvider // ignore: cast_nullable_to_non_nullable
as String?,retentionClassId: freezed == retentionClassId ? _self.retentionClassId : retentionClassId // ignore: cast_nullable_to_non_nullable
as int?,retentionClassName: freezed == retentionClassName ? _self.retentionClassName : retentionClassName // ignore: cast_nullable_to_non_nullable
as String?,retentionDueAt: freezed == retentionDueAt ? _self.retentionDueAt : retentionDueAt // ignore: cast_nullable_to_non_nullable
as String?,departmentId: freezed == departmentId ? _self.departmentId : departmentId // ignore: cast_nullable_to_non_nullable
as int?,ownerId: freezed == ownerId ? _self.ownerId : ownerId // ignore: cast_nullable_to_non_nullable
as int?,clientId: freezed == clientId ? _self.clientId : clientId // ignore: cast_nullable_to_non_nullable
as int?,clientName: freezed == clientName ? _self.clientName : clientName // ignore: cast_nullable_to_non_nullable
as String?,documentTypeId: freezed == documentTypeId ? _self.documentTypeId : documentTypeId // ignore: cast_nullable_to_non_nullable
as int?,folderId: freezed == folderId ? _self.folderId : folderId // ignore: cast_nullable_to_non_nullable
as int?,workflowInstanceId: freezed == workflowInstanceId ? _self.workflowInstanceId : workflowInstanceId // ignore: cast_nullable_to_non_nullable
as int?,workflowStatus: freezed == workflowStatus ? _self.workflowStatus : workflowStatus // ignore: cast_nullable_to_non_nullable
as String?,workflowName: freezed == workflowName ? _self.workflowName : workflowName // ignore: cast_nullable_to_non_nullable
as String?,workflowStepName: freezed == workflowStepName ? _self.workflowStepName : workflowStepName // ignore: cast_nullable_to_non_nullable
as String?,workflowStepOrder: freezed == workflowStepOrder ? _self.workflowStepOrder : workflowStepOrder // ignore: cast_nullable_to_non_nullable
as int?,workflowStepCount: freezed == workflowStepCount ? _self.workflowStepCount : workflowStepCount // ignore: cast_nullable_to_non_nullable
as int?,workflowStartedAt: freezed == workflowStartedAt ? _self.workflowStartedAt : workflowStartedAt // ignore: cast_nullable_to_non_nullable
as String?,workflowCompletedAt: freezed == workflowCompletedAt ? _self.workflowCompletedAt : workflowCompletedAt // ignore: cast_nullable_to_non_nullable
as String?,workflowWaitingOn: freezed == workflowWaitingOn ? _self.workflowWaitingOn : workflowWaitingOn // ignore: cast_nullable_to_non_nullable
as String?,capabilities: freezed == capabilities ? _self.capabilities : capabilities // ignore: cast_nullable_to_non_nullable
as List<String>?,
  ));
}

}


/// Adds pattern-matching-related methods to [DocumentRecord].
extension DocumentRecordPatterns on DocumentRecord {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DocumentRecord value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DocumentRecord() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DocumentRecord value)  $default,){
final _that = this;
switch (_that) {
case _DocumentRecord():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DocumentRecord value)?  $default,){
final _that = this;
switch (_that) {
case _DocumentRecord() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id, @JsonKey(name: 'record_no')  String recordNo,  String title,  String status,  String classification, @JsonKey(name: 'watermark_mode')  String watermarkMode, @JsonKey(name: 'member_number')  String? memberNumber, @JsonKey(name: 'member_name')  String? memberName, @JsonKey(name: 'created_at')  String? createdAt, @JsonKey(name: 'updated_at')  String? updatedAt, @JsonKey(name: 'document_type')  String? documentType,  String? department, @JsonKey(name: 'folder_path')  String? folderPath, @JsonKey(name: 'current_version_no')  int? currentVersionNo, @JsonKey(name: 'owner_name')  String? ownerName, @JsonKey(name: 'mime_type')  String? mimeType, @JsonKey(name: 'file_name')  String? fileName, @JsonKey(name: 'size_bytes', fromJson: _intFromDynamic)  int? sizeBytes, @JsonKey(name: 'page_count', fromJson: _intFromDynamic)  int? pageCount, @JsonKey(name: 'page_count_estimated', fromJson: _boolFromDynamic)  bool pageCountEstimated, @JsonKey(name: 'storage_provider')  String? storageProvider, @JsonKey(name: 'retention_class_id', fromJson: _intFromDynamic)  int? retentionClassId, @JsonKey(name: 'retention_class_name')  String? retentionClassName, @JsonKey(name: 'retention_due_at')  String? retentionDueAt, @JsonKey(name: 'department_id', fromJson: _intFromDynamic)  int? departmentId, @JsonKey(name: 'owner_id', fromJson: _intFromDynamic)  int? ownerId, @JsonKey(name: 'client_id', fromJson: _intFromDynamic)  int? clientId, @JsonKey(name: 'client_name')  String? clientName, @JsonKey(name: 'document_type_id', fromJson: _intFromDynamic)  int? documentTypeId, @JsonKey(name: 'folder_id', fromJson: _intFromDynamic)  int? folderId, @JsonKey(name: 'workflow_instance_id', fromJson: _intFromDynamic)  int? workflowInstanceId, @JsonKey(name: 'workflow_status')  String? workflowStatus, @JsonKey(name: 'workflow_name')  String? workflowName, @JsonKey(name: 'workflow_step_name')  String? workflowStepName, @JsonKey(name: 'workflow_step_order', fromJson: _intFromDynamic)  int? workflowStepOrder, @JsonKey(name: 'workflow_step_count', fromJson: _intFromDynamic)  int? workflowStepCount, @JsonKey(name: 'workflow_started_at')  String? workflowStartedAt, @JsonKey(name: 'workflow_completed_at')  String? workflowCompletedAt, @JsonKey(name: 'workflow_waiting_on')  String? workflowWaitingOn,  List<String>? capabilities)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DocumentRecord() when $default != null:
return $default(_that.id,_that.recordNo,_that.title,_that.status,_that.classification,_that.watermarkMode,_that.memberNumber,_that.memberName,_that.createdAt,_that.updatedAt,_that.documentType,_that.department,_that.folderPath,_that.currentVersionNo,_that.ownerName,_that.mimeType,_that.fileName,_that.sizeBytes,_that.pageCount,_that.pageCountEstimated,_that.storageProvider,_that.retentionClassId,_that.retentionClassName,_that.retentionDueAt,_that.departmentId,_that.ownerId,_that.clientId,_that.clientName,_that.documentTypeId,_that.folderId,_that.workflowInstanceId,_that.workflowStatus,_that.workflowName,_that.workflowStepName,_that.workflowStepOrder,_that.workflowStepCount,_that.workflowStartedAt,_that.workflowCompletedAt,_that.workflowWaitingOn,_that.capabilities);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id, @JsonKey(name: 'record_no')  String recordNo,  String title,  String status,  String classification, @JsonKey(name: 'watermark_mode')  String watermarkMode, @JsonKey(name: 'member_number')  String? memberNumber, @JsonKey(name: 'member_name')  String? memberName, @JsonKey(name: 'created_at')  String? createdAt, @JsonKey(name: 'updated_at')  String? updatedAt, @JsonKey(name: 'document_type')  String? documentType,  String? department, @JsonKey(name: 'folder_path')  String? folderPath, @JsonKey(name: 'current_version_no')  int? currentVersionNo, @JsonKey(name: 'owner_name')  String? ownerName, @JsonKey(name: 'mime_type')  String? mimeType, @JsonKey(name: 'file_name')  String? fileName, @JsonKey(name: 'size_bytes', fromJson: _intFromDynamic)  int? sizeBytes, @JsonKey(name: 'page_count', fromJson: _intFromDynamic)  int? pageCount, @JsonKey(name: 'page_count_estimated', fromJson: _boolFromDynamic)  bool pageCountEstimated, @JsonKey(name: 'storage_provider')  String? storageProvider, @JsonKey(name: 'retention_class_id', fromJson: _intFromDynamic)  int? retentionClassId, @JsonKey(name: 'retention_class_name')  String? retentionClassName, @JsonKey(name: 'retention_due_at')  String? retentionDueAt, @JsonKey(name: 'department_id', fromJson: _intFromDynamic)  int? departmentId, @JsonKey(name: 'owner_id', fromJson: _intFromDynamic)  int? ownerId, @JsonKey(name: 'client_id', fromJson: _intFromDynamic)  int? clientId, @JsonKey(name: 'client_name')  String? clientName, @JsonKey(name: 'document_type_id', fromJson: _intFromDynamic)  int? documentTypeId, @JsonKey(name: 'folder_id', fromJson: _intFromDynamic)  int? folderId, @JsonKey(name: 'workflow_instance_id', fromJson: _intFromDynamic)  int? workflowInstanceId, @JsonKey(name: 'workflow_status')  String? workflowStatus, @JsonKey(name: 'workflow_name')  String? workflowName, @JsonKey(name: 'workflow_step_name')  String? workflowStepName, @JsonKey(name: 'workflow_step_order', fromJson: _intFromDynamic)  int? workflowStepOrder, @JsonKey(name: 'workflow_step_count', fromJson: _intFromDynamic)  int? workflowStepCount, @JsonKey(name: 'workflow_started_at')  String? workflowStartedAt, @JsonKey(name: 'workflow_completed_at')  String? workflowCompletedAt, @JsonKey(name: 'workflow_waiting_on')  String? workflowWaitingOn,  List<String>? capabilities)  $default,) {final _that = this;
switch (_that) {
case _DocumentRecord():
return $default(_that.id,_that.recordNo,_that.title,_that.status,_that.classification,_that.watermarkMode,_that.memberNumber,_that.memberName,_that.createdAt,_that.updatedAt,_that.documentType,_that.department,_that.folderPath,_that.currentVersionNo,_that.ownerName,_that.mimeType,_that.fileName,_that.sizeBytes,_that.pageCount,_that.pageCountEstimated,_that.storageProvider,_that.retentionClassId,_that.retentionClassName,_that.retentionDueAt,_that.departmentId,_that.ownerId,_that.clientId,_that.clientName,_that.documentTypeId,_that.folderId,_that.workflowInstanceId,_that.workflowStatus,_that.workflowName,_that.workflowStepName,_that.workflowStepOrder,_that.workflowStepCount,_that.workflowStartedAt,_that.workflowCompletedAt,_that.workflowWaitingOn,_that.capabilities);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id, @JsonKey(name: 'record_no')  String recordNo,  String title,  String status,  String classification, @JsonKey(name: 'watermark_mode')  String watermarkMode, @JsonKey(name: 'member_number')  String? memberNumber, @JsonKey(name: 'member_name')  String? memberName, @JsonKey(name: 'created_at')  String? createdAt, @JsonKey(name: 'updated_at')  String? updatedAt, @JsonKey(name: 'document_type')  String? documentType,  String? department, @JsonKey(name: 'folder_path')  String? folderPath, @JsonKey(name: 'current_version_no')  int? currentVersionNo, @JsonKey(name: 'owner_name')  String? ownerName, @JsonKey(name: 'mime_type')  String? mimeType, @JsonKey(name: 'file_name')  String? fileName, @JsonKey(name: 'size_bytes', fromJson: _intFromDynamic)  int? sizeBytes, @JsonKey(name: 'page_count', fromJson: _intFromDynamic)  int? pageCount, @JsonKey(name: 'page_count_estimated', fromJson: _boolFromDynamic)  bool pageCountEstimated, @JsonKey(name: 'storage_provider')  String? storageProvider, @JsonKey(name: 'retention_class_id', fromJson: _intFromDynamic)  int? retentionClassId, @JsonKey(name: 'retention_class_name')  String? retentionClassName, @JsonKey(name: 'retention_due_at')  String? retentionDueAt, @JsonKey(name: 'department_id', fromJson: _intFromDynamic)  int? departmentId, @JsonKey(name: 'owner_id', fromJson: _intFromDynamic)  int? ownerId, @JsonKey(name: 'client_id', fromJson: _intFromDynamic)  int? clientId, @JsonKey(name: 'client_name')  String? clientName, @JsonKey(name: 'document_type_id', fromJson: _intFromDynamic)  int? documentTypeId, @JsonKey(name: 'folder_id', fromJson: _intFromDynamic)  int? folderId, @JsonKey(name: 'workflow_instance_id', fromJson: _intFromDynamic)  int? workflowInstanceId, @JsonKey(name: 'workflow_status')  String? workflowStatus, @JsonKey(name: 'workflow_name')  String? workflowName, @JsonKey(name: 'workflow_step_name')  String? workflowStepName, @JsonKey(name: 'workflow_step_order', fromJson: _intFromDynamic)  int? workflowStepOrder, @JsonKey(name: 'workflow_step_count', fromJson: _intFromDynamic)  int? workflowStepCount, @JsonKey(name: 'workflow_started_at')  String? workflowStartedAt, @JsonKey(name: 'workflow_completed_at')  String? workflowCompletedAt, @JsonKey(name: 'workflow_waiting_on')  String? workflowWaitingOn,  List<String>? capabilities)?  $default,) {final _that = this;
switch (_that) {
case _DocumentRecord() when $default != null:
return $default(_that.id,_that.recordNo,_that.title,_that.status,_that.classification,_that.watermarkMode,_that.memberNumber,_that.memberName,_that.createdAt,_that.updatedAt,_that.documentType,_that.department,_that.folderPath,_that.currentVersionNo,_that.ownerName,_that.mimeType,_that.fileName,_that.sizeBytes,_that.pageCount,_that.pageCountEstimated,_that.storageProvider,_that.retentionClassId,_that.retentionClassName,_that.retentionDueAt,_that.departmentId,_that.ownerId,_that.clientId,_that.clientName,_that.documentTypeId,_that.folderId,_that.workflowInstanceId,_that.workflowStatus,_that.workflowName,_that.workflowStepName,_that.workflowStepOrder,_that.workflowStepCount,_that.workflowStartedAt,_that.workflowCompletedAt,_that.workflowWaitingOn,_that.capabilities);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DocumentRecord implements DocumentRecord {
  const _DocumentRecord({required this.id, @JsonKey(name: 'record_no') required this.recordNo, required this.title, required this.status, required this.classification, @JsonKey(name: 'watermark_mode') this.watermarkMode = 'inherit', @JsonKey(name: 'member_number') this.memberNumber, @JsonKey(name: 'member_name') this.memberName, @JsonKey(name: 'created_at') this.createdAt, @JsonKey(name: 'updated_at') this.updatedAt, @JsonKey(name: 'document_type') this.documentType, this.department, @JsonKey(name: 'folder_path') this.folderPath, @JsonKey(name: 'current_version_no') this.currentVersionNo, @JsonKey(name: 'owner_name') this.ownerName, @JsonKey(name: 'mime_type') this.mimeType, @JsonKey(name: 'file_name') this.fileName, @JsonKey(name: 'size_bytes', fromJson: _intFromDynamic) this.sizeBytes, @JsonKey(name: 'page_count', fromJson: _intFromDynamic) this.pageCount, @JsonKey(name: 'page_count_estimated', fromJson: _boolFromDynamic) this.pageCountEstimated = false, @JsonKey(name: 'storage_provider') this.storageProvider, @JsonKey(name: 'retention_class_id', fromJson: _intFromDynamic) this.retentionClassId, @JsonKey(name: 'retention_class_name') this.retentionClassName, @JsonKey(name: 'retention_due_at') this.retentionDueAt, @JsonKey(name: 'department_id', fromJson: _intFromDynamic) this.departmentId, @JsonKey(name: 'owner_id', fromJson: _intFromDynamic) this.ownerId, @JsonKey(name: 'client_id', fromJson: _intFromDynamic) this.clientId, @JsonKey(name: 'client_name') this.clientName, @JsonKey(name: 'document_type_id', fromJson: _intFromDynamic) this.documentTypeId, @JsonKey(name: 'folder_id', fromJson: _intFromDynamic) this.folderId, @JsonKey(name: 'workflow_instance_id', fromJson: _intFromDynamic) this.workflowInstanceId, @JsonKey(name: 'workflow_status') this.workflowStatus, @JsonKey(name: 'workflow_name') this.workflowName, @JsonKey(name: 'workflow_step_name') this.workflowStepName, @JsonKey(name: 'workflow_step_order', fromJson: _intFromDynamic) this.workflowStepOrder, @JsonKey(name: 'workflow_step_count', fromJson: _intFromDynamic) this.workflowStepCount, @JsonKey(name: 'workflow_started_at') this.workflowStartedAt, @JsonKey(name: 'workflow_completed_at') this.workflowCompletedAt, @JsonKey(name: 'workflow_waiting_on') this.workflowWaitingOn, final  List<String>? capabilities}): _capabilities = capabilities;
  factory _DocumentRecord.fromJson(Map<String, dynamic> json) => _$DocumentRecordFromJson(json);

@override final  int id;
@override@JsonKey(name: 'record_no') final  String recordNo;
@override final  String title;
@override final  String status;
@override final  String classification;
@override@JsonKey(name: 'watermark_mode') final  String watermarkMode;
@override@JsonKey(name: 'member_number') final  String? memberNumber;
@override@JsonKey(name: 'member_name') final  String? memberName;
@override@JsonKey(name: 'created_at') final  String? createdAt;
@override@JsonKey(name: 'updated_at') final  String? updatedAt;
@override@JsonKey(name: 'document_type') final  String? documentType;
@override final  String? department;
@override@JsonKey(name: 'folder_path') final  String? folderPath;
@override@JsonKey(name: 'current_version_no') final  int? currentVersionNo;
@override@JsonKey(name: 'owner_name') final  String? ownerName;
@override@JsonKey(name: 'mime_type') final  String? mimeType;
@override@JsonKey(name: 'file_name') final  String? fileName;
@override@JsonKey(name: 'size_bytes', fromJson: _intFromDynamic) final  int? sizeBytes;
// Current version's page count; null when the file type has no
// determinable page count (or a pre-migration row not yet backfilled).
// pageCountEstimated: computed from text length rather than read from the file.
@override@JsonKey(name: 'page_count', fromJson: _intFromDynamic) final  int? pageCount;
@override@JsonKey(name: 'page_count_estimated', fromJson: _boolFromDynamic) final  bool pageCountEstimated;
@override@JsonKey(name: 'storage_provider') final  String? storageProvider;
@override@JsonKey(name: 'retention_class_id', fromJson: _intFromDynamic) final  int? retentionClassId;
@override@JsonKey(name: 'retention_class_name') final  String? retentionClassName;
@override@JsonKey(name: 'retention_due_at') final  String? retentionDueAt;
// Entity links: the record shows under its department, owner and client.
@override@JsonKey(name: 'department_id', fromJson: _intFromDynamic) final  int? departmentId;
@override@JsonKey(name: 'owner_id', fromJson: _intFromDynamic) final  int? ownerId;
@override@JsonKey(name: 'client_id', fromJson: _intFromDynamic) final  int? clientId;
@override@JsonKey(name: 'client_name') final  String? clientName;
@override@JsonKey(name: 'document_type_id', fromJson: _intFromDynamic) final  int? documentTypeId;
@override@JsonKey(name: 'folder_id', fromJson: _intFromDynamic) final  int? folderId;
// The record's latest workflow run (null = never routed): where it is
// and who it's waiting on.
@override@JsonKey(name: 'workflow_instance_id', fromJson: _intFromDynamic) final  int? workflowInstanceId;
@override@JsonKey(name: 'workflow_status') final  String? workflowStatus;
@override@JsonKey(name: 'workflow_name') final  String? workflowName;
@override@JsonKey(name: 'workflow_step_name') final  String? workflowStepName;
@override@JsonKey(name: 'workflow_step_order', fromJson: _intFromDynamic) final  int? workflowStepOrder;
@override@JsonKey(name: 'workflow_step_count', fromJson: _intFromDynamic) final  int? workflowStepCount;
@override@JsonKey(name: 'workflow_started_at') final  String? workflowStartedAt;
@override@JsonKey(name: 'workflow_completed_at') final  String? workflowCompletedAt;
@override@JsonKey(name: 'workflow_waiting_on') final  String? workflowWaitingOn;
// What the caller may do with this record (detail endpoint only; null
// from the list). See backend acl.service CAPABILITIES.
 final  List<String>? _capabilities;
// What the caller may do with this record (detail endpoint only; null
// from the list). See backend acl.service CAPABILITIES.
@override List<String>? get capabilities {
  final value = _capabilities;
  if (value == null) return null;
  if (_capabilities is EqualUnmodifiableListView) return _capabilities;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}


/// Create a copy of DocumentRecord
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DocumentRecordCopyWith<_DocumentRecord> get copyWith => __$DocumentRecordCopyWithImpl<_DocumentRecord>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DocumentRecordToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DocumentRecord&&(identical(other.id, id) || other.id == id)&&(identical(other.recordNo, recordNo) || other.recordNo == recordNo)&&(identical(other.title, title) || other.title == title)&&(identical(other.status, status) || other.status == status)&&(identical(other.classification, classification) || other.classification == classification)&&(identical(other.watermarkMode, watermarkMode) || other.watermarkMode == watermarkMode)&&(identical(other.memberNumber, memberNumber) || other.memberNumber == memberNumber)&&(identical(other.memberName, memberName) || other.memberName == memberName)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.documentType, documentType) || other.documentType == documentType)&&(identical(other.department, department) || other.department == department)&&(identical(other.folderPath, folderPath) || other.folderPath == folderPath)&&(identical(other.currentVersionNo, currentVersionNo) || other.currentVersionNo == currentVersionNo)&&(identical(other.ownerName, ownerName) || other.ownerName == ownerName)&&(identical(other.mimeType, mimeType) || other.mimeType == mimeType)&&(identical(other.fileName, fileName) || other.fileName == fileName)&&(identical(other.sizeBytes, sizeBytes) || other.sizeBytes == sizeBytes)&&(identical(other.pageCount, pageCount) || other.pageCount == pageCount)&&(identical(other.pageCountEstimated, pageCountEstimated) || other.pageCountEstimated == pageCountEstimated)&&(identical(other.storageProvider, storageProvider) || other.storageProvider == storageProvider)&&(identical(other.retentionClassId, retentionClassId) || other.retentionClassId == retentionClassId)&&(identical(other.retentionClassName, retentionClassName) || other.retentionClassName == retentionClassName)&&(identical(other.retentionDueAt, retentionDueAt) || other.retentionDueAt == retentionDueAt)&&(identical(other.departmentId, departmentId) || other.departmentId == departmentId)&&(identical(other.ownerId, ownerId) || other.ownerId == ownerId)&&(identical(other.clientId, clientId) || other.clientId == clientId)&&(identical(other.clientName, clientName) || other.clientName == clientName)&&(identical(other.documentTypeId, documentTypeId) || other.documentTypeId == documentTypeId)&&(identical(other.folderId, folderId) || other.folderId == folderId)&&(identical(other.workflowInstanceId, workflowInstanceId) || other.workflowInstanceId == workflowInstanceId)&&(identical(other.workflowStatus, workflowStatus) || other.workflowStatus == workflowStatus)&&(identical(other.workflowName, workflowName) || other.workflowName == workflowName)&&(identical(other.workflowStepName, workflowStepName) || other.workflowStepName == workflowStepName)&&(identical(other.workflowStepOrder, workflowStepOrder) || other.workflowStepOrder == workflowStepOrder)&&(identical(other.workflowStepCount, workflowStepCount) || other.workflowStepCount == workflowStepCount)&&(identical(other.workflowStartedAt, workflowStartedAt) || other.workflowStartedAt == workflowStartedAt)&&(identical(other.workflowCompletedAt, workflowCompletedAt) || other.workflowCompletedAt == workflowCompletedAt)&&(identical(other.workflowWaitingOn, workflowWaitingOn) || other.workflowWaitingOn == workflowWaitingOn)&&const DeepCollectionEquality().equals(other._capabilities, _capabilities));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,id,recordNo,title,status,classification,watermarkMode,memberNumber,memberName,createdAt,updatedAt,documentType,department,folderPath,currentVersionNo,ownerName,mimeType,fileName,sizeBytes,pageCount,pageCountEstimated,storageProvider,retentionClassId,retentionClassName,retentionDueAt,departmentId,ownerId,clientId,clientName,documentTypeId,folderId,workflowInstanceId,workflowStatus,workflowName,workflowStepName,workflowStepOrder,workflowStepCount,workflowStartedAt,workflowCompletedAt,workflowWaitingOn,const DeepCollectionEquality().hash(_capabilities)]);

@override
String toString() {
  return 'DocumentRecord(id: $id, recordNo: $recordNo, title: $title, status: $status, classification: $classification, watermarkMode: $watermarkMode, memberNumber: $memberNumber, memberName: $memberName, createdAt: $createdAt, updatedAt: $updatedAt, documentType: $documentType, department: $department, folderPath: $folderPath, currentVersionNo: $currentVersionNo, ownerName: $ownerName, mimeType: $mimeType, fileName: $fileName, sizeBytes: $sizeBytes, pageCount: $pageCount, pageCountEstimated: $pageCountEstimated, storageProvider: $storageProvider, retentionClassId: $retentionClassId, retentionClassName: $retentionClassName, retentionDueAt: $retentionDueAt, departmentId: $departmentId, ownerId: $ownerId, clientId: $clientId, clientName: $clientName, documentTypeId: $documentTypeId, folderId: $folderId, workflowInstanceId: $workflowInstanceId, workflowStatus: $workflowStatus, workflowName: $workflowName, workflowStepName: $workflowStepName, workflowStepOrder: $workflowStepOrder, workflowStepCount: $workflowStepCount, workflowStartedAt: $workflowStartedAt, workflowCompletedAt: $workflowCompletedAt, workflowWaitingOn: $workflowWaitingOn, capabilities: $capabilities)';
}


}

/// @nodoc
abstract mixin class _$DocumentRecordCopyWith<$Res> implements $DocumentRecordCopyWith<$Res> {
  factory _$DocumentRecordCopyWith(_DocumentRecord value, $Res Function(_DocumentRecord) _then) = __$DocumentRecordCopyWithImpl;
@override @useResult
$Res call({
 int id,@JsonKey(name: 'record_no') String recordNo, String title, String status, String classification,@JsonKey(name: 'watermark_mode') String watermarkMode,@JsonKey(name: 'member_number') String? memberNumber,@JsonKey(name: 'member_name') String? memberName,@JsonKey(name: 'created_at') String? createdAt,@JsonKey(name: 'updated_at') String? updatedAt,@JsonKey(name: 'document_type') String? documentType, String? department,@JsonKey(name: 'folder_path') String? folderPath,@JsonKey(name: 'current_version_no') int? currentVersionNo,@JsonKey(name: 'owner_name') String? ownerName,@JsonKey(name: 'mime_type') String? mimeType,@JsonKey(name: 'file_name') String? fileName,@JsonKey(name: 'size_bytes', fromJson: _intFromDynamic) int? sizeBytes,@JsonKey(name: 'page_count', fromJson: _intFromDynamic) int? pageCount,@JsonKey(name: 'page_count_estimated', fromJson: _boolFromDynamic) bool pageCountEstimated,@JsonKey(name: 'storage_provider') String? storageProvider,@JsonKey(name: 'retention_class_id', fromJson: _intFromDynamic) int? retentionClassId,@JsonKey(name: 'retention_class_name') String? retentionClassName,@JsonKey(name: 'retention_due_at') String? retentionDueAt,@JsonKey(name: 'department_id', fromJson: _intFromDynamic) int? departmentId,@JsonKey(name: 'owner_id', fromJson: _intFromDynamic) int? ownerId,@JsonKey(name: 'client_id', fromJson: _intFromDynamic) int? clientId,@JsonKey(name: 'client_name') String? clientName,@JsonKey(name: 'document_type_id', fromJson: _intFromDynamic) int? documentTypeId,@JsonKey(name: 'folder_id', fromJson: _intFromDynamic) int? folderId,@JsonKey(name: 'workflow_instance_id', fromJson: _intFromDynamic) int? workflowInstanceId,@JsonKey(name: 'workflow_status') String? workflowStatus,@JsonKey(name: 'workflow_name') String? workflowName,@JsonKey(name: 'workflow_step_name') String? workflowStepName,@JsonKey(name: 'workflow_step_order', fromJson: _intFromDynamic) int? workflowStepOrder,@JsonKey(name: 'workflow_step_count', fromJson: _intFromDynamic) int? workflowStepCount,@JsonKey(name: 'workflow_started_at') String? workflowStartedAt,@JsonKey(name: 'workflow_completed_at') String? workflowCompletedAt,@JsonKey(name: 'workflow_waiting_on') String? workflowWaitingOn, List<String>? capabilities
});




}
/// @nodoc
class __$DocumentRecordCopyWithImpl<$Res>
    implements _$DocumentRecordCopyWith<$Res> {
  __$DocumentRecordCopyWithImpl(this._self, this._then);

  final _DocumentRecord _self;
  final $Res Function(_DocumentRecord) _then;

/// Create a copy of DocumentRecord
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? recordNo = null,Object? title = null,Object? status = null,Object? classification = null,Object? watermarkMode = null,Object? memberNumber = freezed,Object? memberName = freezed,Object? createdAt = freezed,Object? updatedAt = freezed,Object? documentType = freezed,Object? department = freezed,Object? folderPath = freezed,Object? currentVersionNo = freezed,Object? ownerName = freezed,Object? mimeType = freezed,Object? fileName = freezed,Object? sizeBytes = freezed,Object? pageCount = freezed,Object? pageCountEstimated = null,Object? storageProvider = freezed,Object? retentionClassId = freezed,Object? retentionClassName = freezed,Object? retentionDueAt = freezed,Object? departmentId = freezed,Object? ownerId = freezed,Object? clientId = freezed,Object? clientName = freezed,Object? documentTypeId = freezed,Object? folderId = freezed,Object? workflowInstanceId = freezed,Object? workflowStatus = freezed,Object? workflowName = freezed,Object? workflowStepName = freezed,Object? workflowStepOrder = freezed,Object? workflowStepCount = freezed,Object? workflowStartedAt = freezed,Object? workflowCompletedAt = freezed,Object? workflowWaitingOn = freezed,Object? capabilities = freezed,}) {
  return _then(_DocumentRecord(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,recordNo: null == recordNo ? _self.recordNo : recordNo // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,classification: null == classification ? _self.classification : classification // ignore: cast_nullable_to_non_nullable
as String,watermarkMode: null == watermarkMode ? _self.watermarkMode : watermarkMode // ignore: cast_nullable_to_non_nullable
as String,memberNumber: freezed == memberNumber ? _self.memberNumber : memberNumber // ignore: cast_nullable_to_non_nullable
as String?,memberName: freezed == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String?,documentType: freezed == documentType ? _self.documentType : documentType // ignore: cast_nullable_to_non_nullable
as String?,department: freezed == department ? _self.department : department // ignore: cast_nullable_to_non_nullable
as String?,folderPath: freezed == folderPath ? _self.folderPath : folderPath // ignore: cast_nullable_to_non_nullable
as String?,currentVersionNo: freezed == currentVersionNo ? _self.currentVersionNo : currentVersionNo // ignore: cast_nullable_to_non_nullable
as int?,ownerName: freezed == ownerName ? _self.ownerName : ownerName // ignore: cast_nullable_to_non_nullable
as String?,mimeType: freezed == mimeType ? _self.mimeType : mimeType // ignore: cast_nullable_to_non_nullable
as String?,fileName: freezed == fileName ? _self.fileName : fileName // ignore: cast_nullable_to_non_nullable
as String?,sizeBytes: freezed == sizeBytes ? _self.sizeBytes : sizeBytes // ignore: cast_nullable_to_non_nullable
as int?,pageCount: freezed == pageCount ? _self.pageCount : pageCount // ignore: cast_nullable_to_non_nullable
as int?,pageCountEstimated: null == pageCountEstimated ? _self.pageCountEstimated : pageCountEstimated // ignore: cast_nullable_to_non_nullable
as bool,storageProvider: freezed == storageProvider ? _self.storageProvider : storageProvider // ignore: cast_nullable_to_non_nullable
as String?,retentionClassId: freezed == retentionClassId ? _self.retentionClassId : retentionClassId // ignore: cast_nullable_to_non_nullable
as int?,retentionClassName: freezed == retentionClassName ? _self.retentionClassName : retentionClassName // ignore: cast_nullable_to_non_nullable
as String?,retentionDueAt: freezed == retentionDueAt ? _self.retentionDueAt : retentionDueAt // ignore: cast_nullable_to_non_nullable
as String?,departmentId: freezed == departmentId ? _self.departmentId : departmentId // ignore: cast_nullable_to_non_nullable
as int?,ownerId: freezed == ownerId ? _self.ownerId : ownerId // ignore: cast_nullable_to_non_nullable
as int?,clientId: freezed == clientId ? _self.clientId : clientId // ignore: cast_nullable_to_non_nullable
as int?,clientName: freezed == clientName ? _self.clientName : clientName // ignore: cast_nullable_to_non_nullable
as String?,documentTypeId: freezed == documentTypeId ? _self.documentTypeId : documentTypeId // ignore: cast_nullable_to_non_nullable
as int?,folderId: freezed == folderId ? _self.folderId : folderId // ignore: cast_nullable_to_non_nullable
as int?,workflowInstanceId: freezed == workflowInstanceId ? _self.workflowInstanceId : workflowInstanceId // ignore: cast_nullable_to_non_nullable
as int?,workflowStatus: freezed == workflowStatus ? _self.workflowStatus : workflowStatus // ignore: cast_nullable_to_non_nullable
as String?,workflowName: freezed == workflowName ? _self.workflowName : workflowName // ignore: cast_nullable_to_non_nullable
as String?,workflowStepName: freezed == workflowStepName ? _self.workflowStepName : workflowStepName // ignore: cast_nullable_to_non_nullable
as String?,workflowStepOrder: freezed == workflowStepOrder ? _self.workflowStepOrder : workflowStepOrder // ignore: cast_nullable_to_non_nullable
as int?,workflowStepCount: freezed == workflowStepCount ? _self.workflowStepCount : workflowStepCount // ignore: cast_nullable_to_non_nullable
as int?,workflowStartedAt: freezed == workflowStartedAt ? _self.workflowStartedAt : workflowStartedAt // ignore: cast_nullable_to_non_nullable
as String?,workflowCompletedAt: freezed == workflowCompletedAt ? _self.workflowCompletedAt : workflowCompletedAt // ignore: cast_nullable_to_non_nullable
as String?,workflowWaitingOn: freezed == workflowWaitingOn ? _self.workflowWaitingOn : workflowWaitingOn // ignore: cast_nullable_to_non_nullable
as String?,capabilities: freezed == capabilities ? _self._capabilities : capabilities // ignore: cast_nullable_to_non_nullable
as List<String>?,
  ));
}


}

// dart format on
