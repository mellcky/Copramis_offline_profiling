// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'id_mapping_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$IdMappingModel {

/// Auto-increment primary key
 int? get id;/// Local UUID generated offline (v4 format)
 String get localId;/// Server-assigned ID (populated after successful sync)
 String? get serverId;/// Entity type: REGISTRATION, FARM, DOCUMENT
 String get entityType;/// Foreign key to local table's primary key
 int get entityLocalPk;/// Sync status: PENDING, MAPPED, FAILED
 String get syncStatus;/// Timestamp when server ID was received
 DateTime? get syncedAt;/// Record creation timestamp
 DateTime? get createdAt;
/// Create a copy of IdMappingModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$IdMappingModelCopyWith<IdMappingModel> get copyWith => _$IdMappingModelCopyWithImpl<IdMappingModel>(this as IdMappingModel, _$identity);

  /// Serializes this IdMappingModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as IdMappingModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is IdMappingModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.localId, _this.localId) || other.localId == _this.localId)&&(identical(other.serverId, _this.serverId) || other.serverId == _this.serverId)&&(identical(other.entityType, _this.entityType) || other.entityType == _this.entityType)&&(identical(other.entityLocalPk, _this.entityLocalPk) || other.entityLocalPk == _this.entityLocalPk)&&(identical(other.syncStatus, _this.syncStatus) || other.syncStatus == _this.syncStatus)&&(identical(other.syncedAt, _this.syncedAt) || other.syncedAt == _this.syncedAt)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as IdMappingModel;
  return Object.hash(runtimeType,_this.id,_this.localId,_this.serverId,_this.entityType,_this.entityLocalPk,_this.syncStatus,_this.syncedAt,_this.createdAt);
}

@override
String toString() {
  final _this = this as IdMappingModel;
  return 'IdMappingModel(id: ${_this.id}, localId: ${_this.localId}, serverId: ${_this.serverId}, entityType: ${_this.entityType}, entityLocalPk: ${_this.entityLocalPk}, syncStatus: ${_this.syncStatus}, syncedAt: ${_this.syncedAt}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $IdMappingModelCopyWith<$Res>  {
  factory $IdMappingModelCopyWith(IdMappingModel value, $Res Function(IdMappingModel) _then) = _$IdMappingModelCopyWithImpl;
@useResult
$Res call({
 int? id, String localId, String? serverId, String entityType, int entityLocalPk, String syncStatus, DateTime? syncedAt, DateTime? createdAt
});




}
/// @nodoc
class _$IdMappingModelCopyWithImpl<$Res>
    implements $IdMappingModelCopyWith<$Res> {
  _$IdMappingModelCopyWithImpl(this._self, this._then);

  final IdMappingModel _self;
  final $Res Function(IdMappingModel) _then;

/// Create a copy of IdMappingModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? localId = null,Object? serverId = freezed,Object? entityType = null,Object? entityLocalPk = null,Object? syncStatus = null,Object? syncedAt = freezed,Object? createdAt = freezed,}) {
  return _then(IdMappingModel(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,localId: null == localId ? _self.localId : localId // ignore: cast_nullable_to_non_nullable
as String,serverId: freezed == serverId ? _self.serverId : serverId // ignore: cast_nullable_to_non_nullable
as String?,entityType: null == entityType ? _self.entityType : entityType // ignore: cast_nullable_to_non_nullable
as String,entityLocalPk: null == entityLocalPk ? _self.entityLocalPk : entityLocalPk // ignore: cast_nullable_to_non_nullable
as int,syncStatus: null == syncStatus ? _self.syncStatus : syncStatus // ignore: cast_nullable_to_non_nullable
as String,syncedAt: freezed == syncedAt ? _self.syncedAt : syncedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [IdMappingModel].
extension IdMappingModelPatterns on IdMappingModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _IdMappingModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _IdMappingModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _IdMappingModel value)  $default,){
final _that = this;
switch (_that) {
case _IdMappingModel():
return $default(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _IdMappingModel value)?  $default,){
final _that = this;
switch (_that) {
case _IdMappingModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int? id,  String localId,  String? serverId,  String entityType,  int entityLocalPk,  String syncStatus,  DateTime? syncedAt,  DateTime? createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _IdMappingModel() when $default != null:
return $default(_that.id,_that.localId,_that.serverId,_that.entityType,_that.entityLocalPk,_that.syncStatus,_that.syncedAt,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int? id,  String localId,  String? serverId,  String entityType,  int entityLocalPk,  String syncStatus,  DateTime? syncedAt,  DateTime? createdAt)  $default,) {final _that = this;
switch (_that) {
case _IdMappingModel():
return $default(_that.id,_that.localId,_that.serverId,_that.entityType,_that.entityLocalPk,_that.syncStatus,_that.syncedAt,_that.createdAt);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int? id,  String localId,  String? serverId,  String entityType,  int entityLocalPk,  String syncStatus,  DateTime? syncedAt,  DateTime? createdAt)?  $default,) {final _that = this;
switch (_that) {
case _IdMappingModel() when $default != null:
return $default(_that.id,_that.localId,_that.serverId,_that.entityType,_that.entityLocalPk,_that.syncStatus,_that.syncedAt,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _IdMappingModel implements IdMappingModel {
  const _IdMappingModel({this.id, required this.localId, this.serverId, required this.entityType, required this.entityLocalPk, this.syncStatus = 'PENDING', this.syncedAt, this.createdAt});
  factory _IdMappingModel.fromJson(Map<String, dynamic> json) => _$IdMappingModelFromJson(json);

/// Auto-increment primary key
@override final  int? id;
/// Local UUID generated offline (v4 format)
@override final  String localId;
/// Server-assigned ID (populated after successful sync)
@override final  String? serverId;
/// Entity type: REGISTRATION, FARM, DOCUMENT
@override final  String entityType;
/// Foreign key to local table's primary key
@override final  int entityLocalPk;
/// Sync status: PENDING, MAPPED, FAILED
@override@JsonKey() final  String syncStatus;
/// Timestamp when server ID was received
@override final  DateTime? syncedAt;
/// Record creation timestamp
@override final  DateTime? createdAt;

/// Create a copy of IdMappingModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$IdMappingModelCopyWith<_IdMappingModel> get copyWith => __$IdMappingModelCopyWithImpl<_IdMappingModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$IdMappingModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _IdMappingModel&&(identical(other.id, id) || other.id == id)&&(identical(other.localId, localId) || other.localId == localId)&&(identical(other.serverId, serverId) || other.serverId == serverId)&&(identical(other.entityType, entityType) || other.entityType == entityType)&&(identical(other.entityLocalPk, entityLocalPk) || other.entityLocalPk == entityLocalPk)&&(identical(other.syncStatus, syncStatus) || other.syncStatus == syncStatus)&&(identical(other.syncedAt, syncedAt) || other.syncedAt == syncedAt)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,localId,serverId,entityType,entityLocalPk,syncStatus,syncedAt,createdAt);
}

@override
String toString() {
    return 'IdMappingModel(id: $id, localId: $localId, serverId: $serverId, entityType: $entityType, entityLocalPk: $entityLocalPk, syncStatus: $syncStatus, syncedAt: $syncedAt, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$IdMappingModelCopyWith<$Res> implements $IdMappingModelCopyWith<$Res> {
  factory _$IdMappingModelCopyWith(_IdMappingModel value, $Res Function(_IdMappingModel) _then) = __$IdMappingModelCopyWithImpl;
@override @useResult
$Res call({
 int? id, String localId, String? serverId, String entityType, int entityLocalPk, String syncStatus, DateTime? syncedAt, DateTime? createdAt
});




}
/// @nodoc
class __$IdMappingModelCopyWithImpl<$Res>
    implements _$IdMappingModelCopyWith<$Res> {
  __$IdMappingModelCopyWithImpl(this._self, this._then);

  final _IdMappingModel _self;
  final $Res Function(_IdMappingModel) _then;

/// Create a copy of IdMappingModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? localId = null,Object? serverId = freezed,Object? entityType = null,Object? entityLocalPk = null,Object? syncStatus = null,Object? syncedAt = freezed,Object? createdAt = freezed,}) {
  return _then(_IdMappingModel(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,localId: null == localId ? _self.localId : localId // ignore: cast_nullable_to_non_nullable
as String,serverId: freezed == serverId ? _self.serverId : serverId // ignore: cast_nullable_to_non_nullable
as String?,entityType: null == entityType ? _self.entityType : entityType // ignore: cast_nullable_to_non_nullable
as String,entityLocalPk: null == entityLocalPk ? _self.entityLocalPk : entityLocalPk // ignore: cast_nullable_to_non_nullable
as int,syncStatus: null == syncStatus ? _self.syncStatus : syncStatus // ignore: cast_nullable_to_non_nullable
as String,syncedAt: freezed == syncedAt ? _self.syncedAt : syncedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
