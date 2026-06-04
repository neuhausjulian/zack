// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'capture_record.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CapturedFrame {

 CameraLens get lens; String get filePath; DateTime get capturedAt;
/// Create a copy of CapturedFrame
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CapturedFrameCopyWith<CapturedFrame> get copyWith => _$CapturedFrameCopyWithImpl<CapturedFrame>(this as CapturedFrame, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CapturedFrame&&(identical(other.lens, lens) || other.lens == lens)&&(identical(other.filePath, filePath) || other.filePath == filePath)&&(identical(other.capturedAt, capturedAt) || other.capturedAt == capturedAt));
}


@override
int get hashCode => Object.hash(runtimeType,lens,filePath,capturedAt);

@override
String toString() {
  return 'CapturedFrame(lens: $lens, filePath: $filePath, capturedAt: $capturedAt)';
}


}

/// @nodoc
abstract mixin class $CapturedFrameCopyWith<$Res>  {
  factory $CapturedFrameCopyWith(CapturedFrame value, $Res Function(CapturedFrame) _then) = _$CapturedFrameCopyWithImpl;
@useResult
$Res call({
 CameraLens lens, String filePath, DateTime capturedAt
});




}
/// @nodoc
class _$CapturedFrameCopyWithImpl<$Res>
    implements $CapturedFrameCopyWith<$Res> {
  _$CapturedFrameCopyWithImpl(this._self, this._then);

  final CapturedFrame _self;
  final $Res Function(CapturedFrame) _then;

/// Create a copy of CapturedFrame
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? lens = null,Object? filePath = null,Object? capturedAt = null,}) {
  return _then(_self.copyWith(
lens: null == lens ? _self.lens : lens // ignore: cast_nullable_to_non_nullable
as CameraLens,filePath: null == filePath ? _self.filePath : filePath // ignore: cast_nullable_to_non_nullable
as String,capturedAt: null == capturedAt ? _self.capturedAt : capturedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [CapturedFrame].
extension CapturedFramePatterns on CapturedFrame {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CapturedFrame value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CapturedFrame() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CapturedFrame value)  $default,){
final _that = this;
switch (_that) {
case _CapturedFrame():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CapturedFrame value)?  $default,){
final _that = this;
switch (_that) {
case _CapturedFrame() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( CameraLens lens,  String filePath,  DateTime capturedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CapturedFrame() when $default != null:
return $default(_that.lens,_that.filePath,_that.capturedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( CameraLens lens,  String filePath,  DateTime capturedAt)  $default,) {final _that = this;
switch (_that) {
case _CapturedFrame():
return $default(_that.lens,_that.filePath,_that.capturedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( CameraLens lens,  String filePath,  DateTime capturedAt)?  $default,) {final _that = this;
switch (_that) {
case _CapturedFrame() when $default != null:
return $default(_that.lens,_that.filePath,_that.capturedAt);case _:
  return null;

}
}

}

/// @nodoc


class _CapturedFrame implements CapturedFrame {
  const _CapturedFrame({required this.lens, required this.filePath, required this.capturedAt});
  

@override final  CameraLens lens;
@override final  String filePath;
@override final  DateTime capturedAt;

/// Create a copy of CapturedFrame
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CapturedFrameCopyWith<_CapturedFrame> get copyWith => __$CapturedFrameCopyWithImpl<_CapturedFrame>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CapturedFrame&&(identical(other.lens, lens) || other.lens == lens)&&(identical(other.filePath, filePath) || other.filePath == filePath)&&(identical(other.capturedAt, capturedAt) || other.capturedAt == capturedAt));
}


@override
int get hashCode => Object.hash(runtimeType,lens,filePath,capturedAt);

@override
String toString() {
  return 'CapturedFrame(lens: $lens, filePath: $filePath, capturedAt: $capturedAt)';
}


}

/// @nodoc
abstract mixin class _$CapturedFrameCopyWith<$Res> implements $CapturedFrameCopyWith<$Res> {
  factory _$CapturedFrameCopyWith(_CapturedFrame value, $Res Function(_CapturedFrame) _then) = __$CapturedFrameCopyWithImpl;
@override @useResult
$Res call({
 CameraLens lens, String filePath, DateTime capturedAt
});




}
/// @nodoc
class __$CapturedFrameCopyWithImpl<$Res>
    implements _$CapturedFrameCopyWith<$Res> {
  __$CapturedFrameCopyWithImpl(this._self, this._then);

  final _CapturedFrame _self;
  final $Res Function(_CapturedFrame) _then;

/// Create a copy of CapturedFrame
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? lens = null,Object? filePath = null,Object? capturedAt = null,}) {
  return _then(_CapturedFrame(
lens: null == lens ? _self.lens : lens // ignore: cast_nullable_to_non_nullable
as CameraLens,filePath: null == filePath ? _self.filePath : filePath // ignore: cast_nullable_to_non_nullable
as String,capturedAt: null == capturedAt ? _self.capturedAt : capturedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

/// @nodoc
mixin _$CaptureRecord {

 String get captureId; DateTime get startedAt; List<CapturedFrame> get frames;
/// Create a copy of CaptureRecord
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CaptureRecordCopyWith<CaptureRecord> get copyWith => _$CaptureRecordCopyWithImpl<CaptureRecord>(this as CaptureRecord, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CaptureRecord&&(identical(other.captureId, captureId) || other.captureId == captureId)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&const DeepCollectionEquality().equals(other.frames, frames));
}


@override
int get hashCode => Object.hash(runtimeType,captureId,startedAt,const DeepCollectionEquality().hash(frames));

@override
String toString() {
  return 'CaptureRecord(captureId: $captureId, startedAt: $startedAt, frames: $frames)';
}


}

/// @nodoc
abstract mixin class $CaptureRecordCopyWith<$Res>  {
  factory $CaptureRecordCopyWith(CaptureRecord value, $Res Function(CaptureRecord) _then) = _$CaptureRecordCopyWithImpl;
@useResult
$Res call({
 String captureId, DateTime startedAt, List<CapturedFrame> frames
});




}
/// @nodoc
class _$CaptureRecordCopyWithImpl<$Res>
    implements $CaptureRecordCopyWith<$Res> {
  _$CaptureRecordCopyWithImpl(this._self, this._then);

  final CaptureRecord _self;
  final $Res Function(CaptureRecord) _then;

/// Create a copy of CaptureRecord
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? captureId = null,Object? startedAt = null,Object? frames = null,}) {
  return _then(_self.copyWith(
captureId: null == captureId ? _self.captureId : captureId // ignore: cast_nullable_to_non_nullable
as String,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,frames: null == frames ? _self.frames : frames // ignore: cast_nullable_to_non_nullable
as List<CapturedFrame>,
  ));
}

}


/// Adds pattern-matching-related methods to [CaptureRecord].
extension CaptureRecordPatterns on CaptureRecord {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CaptureRecord value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CaptureRecord() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CaptureRecord value)  $default,){
final _that = this;
switch (_that) {
case _CaptureRecord():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CaptureRecord value)?  $default,){
final _that = this;
switch (_that) {
case _CaptureRecord() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String captureId,  DateTime startedAt,  List<CapturedFrame> frames)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CaptureRecord() when $default != null:
return $default(_that.captureId,_that.startedAt,_that.frames);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String captureId,  DateTime startedAt,  List<CapturedFrame> frames)  $default,) {final _that = this;
switch (_that) {
case _CaptureRecord():
return $default(_that.captureId,_that.startedAt,_that.frames);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String captureId,  DateTime startedAt,  List<CapturedFrame> frames)?  $default,) {final _that = this;
switch (_that) {
case _CaptureRecord() when $default != null:
return $default(_that.captureId,_that.startedAt,_that.frames);case _:
  return null;

}
}

}

/// @nodoc


class _CaptureRecord implements CaptureRecord {
  const _CaptureRecord({required this.captureId, required this.startedAt, required final  List<CapturedFrame> frames}): _frames = frames;
  

@override final  String captureId;
@override final  DateTime startedAt;
 final  List<CapturedFrame> _frames;
@override List<CapturedFrame> get frames {
  if (_frames is EqualUnmodifiableListView) return _frames;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_frames);
}


/// Create a copy of CaptureRecord
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CaptureRecordCopyWith<_CaptureRecord> get copyWith => __$CaptureRecordCopyWithImpl<_CaptureRecord>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CaptureRecord&&(identical(other.captureId, captureId) || other.captureId == captureId)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&const DeepCollectionEquality().equals(other._frames, _frames));
}


@override
int get hashCode => Object.hash(runtimeType,captureId,startedAt,const DeepCollectionEquality().hash(_frames));

@override
String toString() {
  return 'CaptureRecord(captureId: $captureId, startedAt: $startedAt, frames: $frames)';
}


}

/// @nodoc
abstract mixin class _$CaptureRecordCopyWith<$Res> implements $CaptureRecordCopyWith<$Res> {
  factory _$CaptureRecordCopyWith(_CaptureRecord value, $Res Function(_CaptureRecord) _then) = __$CaptureRecordCopyWithImpl;
@override @useResult
$Res call({
 String captureId, DateTime startedAt, List<CapturedFrame> frames
});




}
/// @nodoc
class __$CaptureRecordCopyWithImpl<$Res>
    implements _$CaptureRecordCopyWith<$Res> {
  __$CaptureRecordCopyWithImpl(this._self, this._then);

  final _CaptureRecord _self;
  final $Res Function(_CaptureRecord) _then;

/// Create a copy of CaptureRecord
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? captureId = null,Object? startedAt = null,Object? frames = null,}) {
  return _then(_CaptureRecord(
captureId: null == captureId ? _self.captureId : captureId // ignore: cast_nullable_to_non_nullable
as String,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,frames: null == frames ? _self._frames : frames // ignore: cast_nullable_to_non_nullable
as List<CapturedFrame>,
  ));
}


}

// dart format on
