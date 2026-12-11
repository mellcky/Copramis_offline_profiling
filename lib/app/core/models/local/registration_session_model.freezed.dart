// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'registration_session_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RegistrationSessionModel {

/// Auto-increment primary key
 int? get id;/// Unique session identifier (UUID v4)
 String get sessionId;/// Agent user ID
 String? get agentId;/// Agent certificate ID
 String? get certificateId;/// Session status: ACTIVE, COMPLETED, ABANDONED
 String get status;/// Total number of registrations in this session
 int get totalRegistrations;/// Number of successfully synced registrations
 int get syncedCount;/// Session start timestamp
 DateTime? get startedAt;/// Session completion timestamp
 DateTime? get completedAt;
/// Create a copy of RegistrationSessionModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RegistrationSessionModelCopyWith<RegistrationSessionModel> get copyWith => _$RegistrationSessionModelCopyWithImpl<RegistrationSessionModel>(this as RegistrationSessionModel, _$identity);

  /// Serializes this RegistrationSessionModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RegistrationSessionModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RegistrationSessionModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.agentId, _this.agentId) || other.agentId == _this.agentId)&&(identical(other.certificateId, _this.certificateId) || other.certificateId == _this.certificateId)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.totalRegistrations, _this.totalRegistrations) || other.totalRegistrations == _this.totalRegistrations)&&(identical(other.syncedCount, _this.syncedCount) || other.syncedCount == _this.syncedCount)&&(identical(other.startedAt, _this.startedAt) || other.startedAt == _this.startedAt)&&(identical(other.completedAt, _this.completedAt) || other.completedAt == _this.completedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RegistrationSessionModel;
  return Object.hash(runtimeType,_this.id,_this.sessionId,_this.agentId,_this.certificateId,_this.status,_this.totalRegistrations,_this.syncedCount,_this.startedAt,_this.completedAt);
}

@override
String toString() {
  final _this = this as RegistrationSessionModel;
  return 'RegistrationSessionModel(id: ${_this.id}, sessionId: ${_this.sessionId}, agentId: ${_this.agentId}, certificateId: ${_this.certificateId}, status: ${_this.status}, totalRegistrations: ${_this.totalRegistrations}, syncedCount: ${_this.syncedCount}, startedAt: ${_this.startedAt}, completedAt: ${_this.completedAt})';
}


}

/// @nodoc
abstract mixin class $RegistrationSessionModelCopyWith<$Res>  {
  factory $RegistrationSessionModelCopyWith(RegistrationSessionModel value, $Res Function(RegistrationSessionModel) _then) = _$RegistrationSessionModelCopyWithImpl;
@useResult
$Res call({
 int? id, String sessionId, String? agentId, String? certificateId, String status, int totalRegistrations, int syncedCount, DateTime? startedAt, DateTime? completedAt
});




}
/// @nodoc
class _$RegistrationSessionModelCopyWithImpl<$Res>
    implements $RegistrationSessionModelCopyWith<$Res> {
  _$RegistrationSessionModelCopyWithImpl(this._self, this._then);

  final RegistrationSessionModel _self;
  final $Res Function(RegistrationSessionModel) _then;

/// Create a copy of RegistrationSessionModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? sessionId = null,Object? agentId = freezed,Object? certificateId = freezed,Object? status = null,Object? totalRegistrations = null,Object? syncedCount = null,Object? startedAt = freezed,Object? completedAt = freezed,}) {
  return _then(RegistrationSessionModel(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,agentId: freezed == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String?,certificateId: freezed == certificateId ? _self.certificateId : certificateId // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,totalRegistrations: null == totalRegistrations ? _self.totalRegistrations : totalRegistrations // ignore: cast_nullable_to_non_nullable
as int,syncedCount: null == syncedCount ? _self.syncedCount : syncedCount // ignore: cast_nullable_to_non_nullable
as int,startedAt: freezed == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [RegistrationSessionModel].
extension RegistrationSessionModelPatterns on RegistrationSessionModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RegistrationSessionModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RegistrationSessionModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RegistrationSessionModel value)  $default,){
final _that = this;
switch (_that) {
case _RegistrationSessionModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RegistrationSessionModel value)?  $default,){
final _that = this;
switch (_that) {
case _RegistrationSessionModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int? id,  String sessionId,  String? agentId,  String? certificateId,  String status,  int totalRegistrations,  int syncedCount,  DateTime? startedAt,  DateTime? completedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RegistrationSessionModel() when $default != null:
return $default(_that.id,_that.sessionId,_that.agentId,_that.certificateId,_that.status,_that.totalRegistrations,_that.syncedCount,_that.startedAt,_that.completedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int? id,  String sessionId,  String? agentId,  String? certificateId,  String status,  int totalRegistrations,  int syncedCount,  DateTime? startedAt,  DateTime? completedAt)  $default,) {final _that = this;
switch (_that) {
case _RegistrationSessionModel():
return $default(_that.id,_that.sessionId,_that.agentId,_that.certificateId,_that.status,_that.totalRegistrations,_that.syncedCount,_that.startedAt,_that.completedAt);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int? id,  String sessionId,  String? agentId,  String? certificateId,  String status,  int totalRegistrations,  int syncedCount,  DateTime? startedAt,  DateTime? completedAt)?  $default,) {final _that = this;
switch (_that) {
case _RegistrationSessionModel() when $default != null:
return $default(_that.id,_that.sessionId,_that.agentId,_that.certificateId,_that.status,_that.totalRegistrations,_that.syncedCount,_that.startedAt,_that.completedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RegistrationSessionModel implements RegistrationSessionModel {
  const _RegistrationSessionModel({this.id, required this.sessionId, this.agentId, this.certificateId, this.status = 'ACTIVE', this.totalRegistrations = 0, this.syncedCount = 0, this.startedAt, this.completedAt});
  factory _RegistrationSessionModel.fromJson(Map<String, dynamic> json) => _$RegistrationSessionModelFromJson(json);

/// Auto-increment primary key
@override final  int? id;
/// Unique session identifier (UUID v4)
@override final  String sessionId;
/// Agent user ID
@override final  String? agentId;
/// Agent certificate ID
@override final  String? certificateId;
/// Session status: ACTIVE, COMPLETED, ABANDONED
@override@JsonKey() final  String status;
/// Total number of registrations in this session
@override@JsonKey() final  int totalRegistrations;
/// Number of successfully synced registrations
@override@JsonKey() final  int syncedCount;
/// Session start timestamp
@override final  DateTime? startedAt;
/// Session completion timestamp
@override final  DateTime? completedAt;

/// Create a copy of RegistrationSessionModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RegistrationSessionModelCopyWith<_RegistrationSessionModel> get copyWith => __$RegistrationSessionModelCopyWithImpl<_RegistrationSessionModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RegistrationSessionModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RegistrationSessionModel&&(identical(other.id, id) || other.id == id)&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.certificateId, certificateId) || other.certificateId == certificateId)&&(identical(other.status, status) || other.status == status)&&(identical(other.totalRegistrations, totalRegistrations) || other.totalRegistrations == totalRegistrations)&&(identical(other.syncedCount, syncedCount) || other.syncedCount == syncedCount)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.completedAt, completedAt) || other.completedAt == completedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,sessionId,agentId,certificateId,status,totalRegistrations,syncedCount,startedAt,completedAt);
}

@override
String toString() {
    return 'RegistrationSessionModel(id: $id, sessionId: $sessionId, agentId: $agentId, certificateId: $certificateId, status: $status, totalRegistrations: $totalRegistrations, syncedCount: $syncedCount, startedAt: $startedAt, completedAt: $completedAt)';
}


}

/// @nodoc
abstract mixin class _$RegistrationSessionModelCopyWith<$Res> implements $RegistrationSessionModelCopyWith<$Res> {
  factory _$RegistrationSessionModelCopyWith(_RegistrationSessionModel value, $Res Function(_RegistrationSessionModel) _then) = __$RegistrationSessionModelCopyWithImpl;
@override @useResult
$Res call({
 int? id, String sessionId, String? agentId, String? certificateId, String status, int totalRegistrations, int syncedCount, DateTime? startedAt, DateTime? completedAt
});




}
/// @nodoc
class __$RegistrationSessionModelCopyWithImpl<$Res>
    implements _$RegistrationSessionModelCopyWith<$Res> {
  __$RegistrationSessionModelCopyWithImpl(this._self, this._then);

  final _RegistrationSessionModel _self;
  final $Res Function(_RegistrationSessionModel) _then;

/// Create a copy of RegistrationSessionModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? sessionId = null,Object? agentId = freezed,Object? certificateId = freezed,Object? status = null,Object? totalRegistrations = null,Object? syncedCount = null,Object? startedAt = freezed,Object? completedAt = freezed,}) {
  return _then(_RegistrationSessionModel(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,agentId: freezed == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String?,certificateId: freezed == certificateId ? _self.certificateId : certificateId // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,totalRegistrations: null == totalRegistrations ? _self.totalRegistrations : totalRegistrations // ignore: cast_nullable_to_non_nullable
as int,syncedCount: null == syncedCount ? _self.syncedCount : syncedCount // ignore: cast_nullable_to_non_nullable
as int,startedAt: freezed == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
