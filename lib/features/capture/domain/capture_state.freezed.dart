// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'capture_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CaptureState {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CaptureState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'CaptureState()';
}


}

/// @nodoc
class $CaptureStateCopyWith<$Res>  {
$CaptureStateCopyWith(CaptureState _, $Res Function(CaptureState) __);
}


/// Adds pattern-matching-related methods to [CaptureState].
extension CaptureStatePatterns on CaptureState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( CaptureIdle value)?  idle,TResult Function( CaptureCapturing value)?  capturing,TResult Function( CaptureCaptured value)?  captured,TResult Function( CaptureMissed value)?  missed,required TResult orElse(),}){
final _that = this;
switch (_that) {
case CaptureIdle() when idle != null:
return idle(_that);case CaptureCapturing() when capturing != null:
return capturing(_that);case CaptureCaptured() when captured != null:
return captured(_that);case CaptureMissed() when missed != null:
return missed(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( CaptureIdle value)  idle,required TResult Function( CaptureCapturing value)  capturing,required TResult Function( CaptureCaptured value)  captured,required TResult Function( CaptureMissed value)  missed,}){
final _that = this;
switch (_that) {
case CaptureIdle():
return idle(_that);case CaptureCapturing():
return capturing(_that);case CaptureCaptured():
return captured(_that);case CaptureMissed():
return missed(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( CaptureIdle value)?  idle,TResult? Function( CaptureCapturing value)?  capturing,TResult? Function( CaptureCaptured value)?  captured,TResult? Function( CaptureMissed value)?  missed,}){
final _that = this;
switch (_that) {
case CaptureIdle() when idle != null:
return idle(_that);case CaptureCapturing() when capturing != null:
return capturing(_that);case CaptureCaptured() when captured != null:
return captured(_that);case CaptureMissed() when missed != null:
return missed(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  idle,TResult Function( CameraLens lens)?  capturing,TResult Function( CaptureRecord record)?  captured,TResult Function( MissedReason reason)?  missed,required TResult orElse(),}) {final _that = this;
switch (_that) {
case CaptureIdle() when idle != null:
return idle();case CaptureCapturing() when capturing != null:
return capturing(_that.lens);case CaptureCaptured() when captured != null:
return captured(_that.record);case CaptureMissed() when missed != null:
return missed(_that.reason);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  idle,required TResult Function( CameraLens lens)  capturing,required TResult Function( CaptureRecord record)  captured,required TResult Function( MissedReason reason)  missed,}) {final _that = this;
switch (_that) {
case CaptureIdle():
return idle();case CaptureCapturing():
return capturing(_that.lens);case CaptureCaptured():
return captured(_that.record);case CaptureMissed():
return missed(_that.reason);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  idle,TResult? Function( CameraLens lens)?  capturing,TResult? Function( CaptureRecord record)?  captured,TResult? Function( MissedReason reason)?  missed,}) {final _that = this;
switch (_that) {
case CaptureIdle() when idle != null:
return idle();case CaptureCapturing() when capturing != null:
return capturing(_that.lens);case CaptureCaptured() when captured != null:
return captured(_that.record);case CaptureMissed() when missed != null:
return missed(_that.reason);case _:
  return null;

}
}

}

/// @nodoc


class CaptureIdle implements CaptureState {
  const CaptureIdle();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CaptureIdle);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'CaptureState.idle()';
}


}




/// @nodoc


class CaptureCapturing implements CaptureState {
  const CaptureCapturing(this.lens);
  

 final  CameraLens lens;

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CaptureCapturingCopyWith<CaptureCapturing> get copyWith => _$CaptureCapturingCopyWithImpl<CaptureCapturing>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CaptureCapturing&&(identical(other.lens, lens) || other.lens == lens));
}


@override
int get hashCode => Object.hash(runtimeType,lens);

@override
String toString() {
  return 'CaptureState.capturing(lens: $lens)';
}


}

/// @nodoc
abstract mixin class $CaptureCapturingCopyWith<$Res> implements $CaptureStateCopyWith<$Res> {
  factory $CaptureCapturingCopyWith(CaptureCapturing value, $Res Function(CaptureCapturing) _then) = _$CaptureCapturingCopyWithImpl;
@useResult
$Res call({
 CameraLens lens
});




}
/// @nodoc
class _$CaptureCapturingCopyWithImpl<$Res>
    implements $CaptureCapturingCopyWith<$Res> {
  _$CaptureCapturingCopyWithImpl(this._self, this._then);

  final CaptureCapturing _self;
  final $Res Function(CaptureCapturing) _then;

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? lens = null,}) {
  return _then(CaptureCapturing(
null == lens ? _self.lens : lens // ignore: cast_nullable_to_non_nullable
as CameraLens,
  ));
}


}

/// @nodoc


class CaptureCaptured implements CaptureState {
  const CaptureCaptured(this.record);
  

 final  CaptureRecord record;

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CaptureCapturedCopyWith<CaptureCaptured> get copyWith => _$CaptureCapturedCopyWithImpl<CaptureCaptured>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CaptureCaptured&&(identical(other.record, record) || other.record == record));
}


@override
int get hashCode => Object.hash(runtimeType,record);

@override
String toString() {
  return 'CaptureState.captured(record: $record)';
}


}

/// @nodoc
abstract mixin class $CaptureCapturedCopyWith<$Res> implements $CaptureStateCopyWith<$Res> {
  factory $CaptureCapturedCopyWith(CaptureCaptured value, $Res Function(CaptureCaptured) _then) = _$CaptureCapturedCopyWithImpl;
@useResult
$Res call({
 CaptureRecord record
});


$CaptureRecordCopyWith<$Res> get record;

}
/// @nodoc
class _$CaptureCapturedCopyWithImpl<$Res>
    implements $CaptureCapturedCopyWith<$Res> {
  _$CaptureCapturedCopyWithImpl(this._self, this._then);

  final CaptureCaptured _self;
  final $Res Function(CaptureCaptured) _then;

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? record = null,}) {
  return _then(CaptureCaptured(
null == record ? _self.record : record // ignore: cast_nullable_to_non_nullable
as CaptureRecord,
  ));
}

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CaptureRecordCopyWith<$Res> get record {
  
  return $CaptureRecordCopyWith<$Res>(_self.record, (value) {
    return _then(_self.copyWith(record: value));
  });
}
}

/// @nodoc


class CaptureMissed implements CaptureState {
  const CaptureMissed(this.reason);
  

 final  MissedReason reason;

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CaptureMissedCopyWith<CaptureMissed> get copyWith => _$CaptureMissedCopyWithImpl<CaptureMissed>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CaptureMissed&&(identical(other.reason, reason) || other.reason == reason));
}


@override
int get hashCode => Object.hash(runtimeType,reason);

@override
String toString() {
  return 'CaptureState.missed(reason: $reason)';
}


}

/// @nodoc
abstract mixin class $CaptureMissedCopyWith<$Res> implements $CaptureStateCopyWith<$Res> {
  factory $CaptureMissedCopyWith(CaptureMissed value, $Res Function(CaptureMissed) _then) = _$CaptureMissedCopyWithImpl;
@useResult
$Res call({
 MissedReason reason
});




}
/// @nodoc
class _$CaptureMissedCopyWithImpl<$Res>
    implements $CaptureMissedCopyWith<$Res> {
  _$CaptureMissedCopyWithImpl(this._self, this._then);

  final CaptureMissed _self;
  final $Res Function(CaptureMissed) _then;

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? reason = null,}) {
  return _then(CaptureMissed(
null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as MissedReason,
  ));
}


}

// dart format on
