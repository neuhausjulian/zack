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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( CaptureIdle value)?  idle,TResult Function( CaptureCapturing value)?  capturing,TResult Function( CaptureAwaitingSecond value)?  awaitingSecond,TResult Function( CaptureCaptured value)?  captured,TResult Function( CaptureMissed value)?  missed,TResult Function( CapturePersisting value)?  persisting,TResult Function( CapturePersisted value)?  persisted,TResult Function( CaptureReviewing value)?  reviewing,TResult Function( CaptureNeedsFolderPick value)?  needsFolderPick,TResult Function( CaptureFolderUnreachable value)?  folderUnreachable,TResult Function( CapturePersistFailed value)?  persistFailed,required TResult orElse(),}){
final _that = this;
switch (_that) {
case CaptureIdle() when idle != null:
return idle(_that);case CaptureCapturing() when capturing != null:
return capturing(_that);case CaptureAwaitingSecond() when awaitingSecond != null:
return awaitingSecond(_that);case CaptureCaptured() when captured != null:
return captured(_that);case CaptureMissed() when missed != null:
return missed(_that);case CapturePersisting() when persisting != null:
return persisting(_that);case CapturePersisted() when persisted != null:
return persisted(_that);case CaptureReviewing() when reviewing != null:
return reviewing(_that);case CaptureNeedsFolderPick() when needsFolderPick != null:
return needsFolderPick(_that);case CaptureFolderUnreachable() when folderUnreachable != null:
return folderUnreachable(_that);case CapturePersistFailed() when persistFailed != null:
return persistFailed(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( CaptureIdle value)  idle,required TResult Function( CaptureCapturing value)  capturing,required TResult Function( CaptureAwaitingSecond value)  awaitingSecond,required TResult Function( CaptureCaptured value)  captured,required TResult Function( CaptureMissed value)  missed,required TResult Function( CapturePersisting value)  persisting,required TResult Function( CapturePersisted value)  persisted,required TResult Function( CaptureReviewing value)  reviewing,required TResult Function( CaptureNeedsFolderPick value)  needsFolderPick,required TResult Function( CaptureFolderUnreachable value)  folderUnreachable,required TResult Function( CapturePersistFailed value)  persistFailed,}){
final _that = this;
switch (_that) {
case CaptureIdle():
return idle(_that);case CaptureCapturing():
return capturing(_that);case CaptureAwaitingSecond():
return awaitingSecond(_that);case CaptureCaptured():
return captured(_that);case CaptureMissed():
return missed(_that);case CapturePersisting():
return persisting(_that);case CapturePersisted():
return persisted(_that);case CaptureReviewing():
return reviewing(_that);case CaptureNeedsFolderPick():
return needsFolderPick(_that);case CaptureFolderUnreachable():
return folderUnreachable(_that);case CapturePersistFailed():
return persistFailed(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( CaptureIdle value)?  idle,TResult? Function( CaptureCapturing value)?  capturing,TResult? Function( CaptureAwaitingSecond value)?  awaitingSecond,TResult? Function( CaptureCaptured value)?  captured,TResult? Function( CaptureMissed value)?  missed,TResult? Function( CapturePersisting value)?  persisting,TResult? Function( CapturePersisted value)?  persisted,TResult? Function( CaptureReviewing value)?  reviewing,TResult? Function( CaptureNeedsFolderPick value)?  needsFolderPick,TResult? Function( CaptureFolderUnreachable value)?  folderUnreachable,TResult? Function( CapturePersistFailed value)?  persistFailed,}){
final _that = this;
switch (_that) {
case CaptureIdle() when idle != null:
return idle(_that);case CaptureCapturing() when capturing != null:
return capturing(_that);case CaptureAwaitingSecond() when awaitingSecond != null:
return awaitingSecond(_that);case CaptureCaptured() when captured != null:
return captured(_that);case CaptureMissed() when missed != null:
return missed(_that);case CapturePersisting() when persisting != null:
return persisting(_that);case CapturePersisted() when persisted != null:
return persisted(_that);case CaptureReviewing() when reviewing != null:
return reviewing(_that);case CaptureNeedsFolderPick() when needsFolderPick != null:
return needsFolderPick(_that);case CaptureFolderUnreachable() when folderUnreachable != null:
return folderUnreachable(_that);case CapturePersistFailed() when persistFailed != null:
return persistFailed(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  idle,TResult Function( CameraLens lens)?  capturing,TResult Function( CapturedFrame firstFrame)?  awaitingSecond,TResult Function( CaptureRecord record)?  captured,TResult Function( MissedReason reason)?  missed,TResult Function()?  persisting,TResult Function( PersistedEntry entry)?  persisted,TResult Function( PersistedEntry entry,  CaptureRecord record)?  reviewing,TResult Function( CaptureRecord pendingRecord)?  needsFolderPick,TResult Function( CaptureRecord pendingRecord)?  folderUnreachable,TResult Function( StorageFailureKind kind,  CaptureRecord pendingRecord)?  persistFailed,required TResult orElse(),}) {final _that = this;
switch (_that) {
case CaptureIdle() when idle != null:
return idle();case CaptureCapturing() when capturing != null:
return capturing(_that.lens);case CaptureAwaitingSecond() when awaitingSecond != null:
return awaitingSecond(_that.firstFrame);case CaptureCaptured() when captured != null:
return captured(_that.record);case CaptureMissed() when missed != null:
return missed(_that.reason);case CapturePersisting() when persisting != null:
return persisting();case CapturePersisted() when persisted != null:
return persisted(_that.entry);case CaptureReviewing() when reviewing != null:
return reviewing(_that.entry,_that.record);case CaptureNeedsFolderPick() when needsFolderPick != null:
return needsFolderPick(_that.pendingRecord);case CaptureFolderUnreachable() when folderUnreachable != null:
return folderUnreachable(_that.pendingRecord);case CapturePersistFailed() when persistFailed != null:
return persistFailed(_that.kind,_that.pendingRecord);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  idle,required TResult Function( CameraLens lens)  capturing,required TResult Function( CapturedFrame firstFrame)  awaitingSecond,required TResult Function( CaptureRecord record)  captured,required TResult Function( MissedReason reason)  missed,required TResult Function()  persisting,required TResult Function( PersistedEntry entry)  persisted,required TResult Function( PersistedEntry entry,  CaptureRecord record)  reviewing,required TResult Function( CaptureRecord pendingRecord)  needsFolderPick,required TResult Function( CaptureRecord pendingRecord)  folderUnreachable,required TResult Function( StorageFailureKind kind,  CaptureRecord pendingRecord)  persistFailed,}) {final _that = this;
switch (_that) {
case CaptureIdle():
return idle();case CaptureCapturing():
return capturing(_that.lens);case CaptureAwaitingSecond():
return awaitingSecond(_that.firstFrame);case CaptureCaptured():
return captured(_that.record);case CaptureMissed():
return missed(_that.reason);case CapturePersisting():
return persisting();case CapturePersisted():
return persisted(_that.entry);case CaptureReviewing():
return reviewing(_that.entry,_that.record);case CaptureNeedsFolderPick():
return needsFolderPick(_that.pendingRecord);case CaptureFolderUnreachable():
return folderUnreachable(_that.pendingRecord);case CapturePersistFailed():
return persistFailed(_that.kind,_that.pendingRecord);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  idle,TResult? Function( CameraLens lens)?  capturing,TResult? Function( CapturedFrame firstFrame)?  awaitingSecond,TResult? Function( CaptureRecord record)?  captured,TResult? Function( MissedReason reason)?  missed,TResult? Function()?  persisting,TResult? Function( PersistedEntry entry)?  persisted,TResult? Function( PersistedEntry entry,  CaptureRecord record)?  reviewing,TResult? Function( CaptureRecord pendingRecord)?  needsFolderPick,TResult? Function( CaptureRecord pendingRecord)?  folderUnreachable,TResult? Function( StorageFailureKind kind,  CaptureRecord pendingRecord)?  persistFailed,}) {final _that = this;
switch (_that) {
case CaptureIdle() when idle != null:
return idle();case CaptureCapturing() when capturing != null:
return capturing(_that.lens);case CaptureAwaitingSecond() when awaitingSecond != null:
return awaitingSecond(_that.firstFrame);case CaptureCaptured() when captured != null:
return captured(_that.record);case CaptureMissed() when missed != null:
return missed(_that.reason);case CapturePersisting() when persisting != null:
return persisting();case CapturePersisted() when persisted != null:
return persisted(_that.entry);case CaptureReviewing() when reviewing != null:
return reviewing(_that.entry,_that.record);case CaptureNeedsFolderPick() when needsFolderPick != null:
return needsFolderPick(_that.pendingRecord);case CaptureFolderUnreachable() when folderUnreachable != null:
return folderUnreachable(_that.pendingRecord);case CapturePersistFailed() when persistFailed != null:
return persistFailed(_that.kind,_that.pendingRecord);case _:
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


class CaptureAwaitingSecond implements CaptureState {
  const CaptureAwaitingSecond(this.firstFrame);
  

 final  CapturedFrame firstFrame;

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CaptureAwaitingSecondCopyWith<CaptureAwaitingSecond> get copyWith => _$CaptureAwaitingSecondCopyWithImpl<CaptureAwaitingSecond>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CaptureAwaitingSecond&&(identical(other.firstFrame, firstFrame) || other.firstFrame == firstFrame));
}


@override
int get hashCode => Object.hash(runtimeType,firstFrame);

@override
String toString() {
  return 'CaptureState.awaitingSecond(firstFrame: $firstFrame)';
}


}

/// @nodoc
abstract mixin class $CaptureAwaitingSecondCopyWith<$Res> implements $CaptureStateCopyWith<$Res> {
  factory $CaptureAwaitingSecondCopyWith(CaptureAwaitingSecond value, $Res Function(CaptureAwaitingSecond) _then) = _$CaptureAwaitingSecondCopyWithImpl;
@useResult
$Res call({
 CapturedFrame firstFrame
});


$CapturedFrameCopyWith<$Res> get firstFrame;

}
/// @nodoc
class _$CaptureAwaitingSecondCopyWithImpl<$Res>
    implements $CaptureAwaitingSecondCopyWith<$Res> {
  _$CaptureAwaitingSecondCopyWithImpl(this._self, this._then);

  final CaptureAwaitingSecond _self;
  final $Res Function(CaptureAwaitingSecond) _then;

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? firstFrame = null,}) {
  return _then(CaptureAwaitingSecond(
null == firstFrame ? _self.firstFrame : firstFrame // ignore: cast_nullable_to_non_nullable
as CapturedFrame,
  ));
}

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CapturedFrameCopyWith<$Res> get firstFrame {
  
  return $CapturedFrameCopyWith<$Res>(_self.firstFrame, (value) {
    return _then(_self.copyWith(firstFrame: value));
  });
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

/// @nodoc


class CapturePersisting implements CaptureState {
  const CapturePersisting();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CapturePersisting);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'CaptureState.persisting()';
}


}




/// @nodoc


class CapturePersisted implements CaptureState {
  const CapturePersisted(this.entry);
  

 final  PersistedEntry entry;

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CapturePersistedCopyWith<CapturePersisted> get copyWith => _$CapturePersistedCopyWithImpl<CapturePersisted>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CapturePersisted&&(identical(other.entry, entry) || other.entry == entry));
}


@override
int get hashCode => Object.hash(runtimeType,entry);

@override
String toString() {
  return 'CaptureState.persisted(entry: $entry)';
}


}

/// @nodoc
abstract mixin class $CapturePersistedCopyWith<$Res> implements $CaptureStateCopyWith<$Res> {
  factory $CapturePersistedCopyWith(CapturePersisted value, $Res Function(CapturePersisted) _then) = _$CapturePersistedCopyWithImpl;
@useResult
$Res call({
 PersistedEntry entry
});




}
/// @nodoc
class _$CapturePersistedCopyWithImpl<$Res>
    implements $CapturePersistedCopyWith<$Res> {
  _$CapturePersistedCopyWithImpl(this._self, this._then);

  final CapturePersisted _self;
  final $Res Function(CapturePersisted) _then;

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? entry = null,}) {
  return _then(CapturePersisted(
null == entry ? _self.entry : entry // ignore: cast_nullable_to_non_nullable
as PersistedEntry,
  ));
}


}

/// @nodoc


class CaptureReviewing implements CaptureState {
  const CaptureReviewing(this.entry, this.record);
  

 final  PersistedEntry entry;
 final  CaptureRecord record;

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CaptureReviewingCopyWith<CaptureReviewing> get copyWith => _$CaptureReviewingCopyWithImpl<CaptureReviewing>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CaptureReviewing&&(identical(other.entry, entry) || other.entry == entry)&&(identical(other.record, record) || other.record == record));
}


@override
int get hashCode => Object.hash(runtimeType,entry,record);

@override
String toString() {
  return 'CaptureState.reviewing(entry: $entry, record: $record)';
}


}

/// @nodoc
abstract mixin class $CaptureReviewingCopyWith<$Res> implements $CaptureStateCopyWith<$Res> {
  factory $CaptureReviewingCopyWith(CaptureReviewing value, $Res Function(CaptureReviewing) _then) = _$CaptureReviewingCopyWithImpl;
@useResult
$Res call({
 PersistedEntry entry, CaptureRecord record
});


$CaptureRecordCopyWith<$Res> get record;

}
/// @nodoc
class _$CaptureReviewingCopyWithImpl<$Res>
    implements $CaptureReviewingCopyWith<$Res> {
  _$CaptureReviewingCopyWithImpl(this._self, this._then);

  final CaptureReviewing _self;
  final $Res Function(CaptureReviewing) _then;

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? entry = null,Object? record = null,}) {
  return _then(CaptureReviewing(
null == entry ? _self.entry : entry // ignore: cast_nullable_to_non_nullable
as PersistedEntry,null == record ? _self.record : record // ignore: cast_nullable_to_non_nullable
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


class CaptureNeedsFolderPick implements CaptureState {
  const CaptureNeedsFolderPick(this.pendingRecord);
  

 final  CaptureRecord pendingRecord;

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CaptureNeedsFolderPickCopyWith<CaptureNeedsFolderPick> get copyWith => _$CaptureNeedsFolderPickCopyWithImpl<CaptureNeedsFolderPick>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CaptureNeedsFolderPick&&(identical(other.pendingRecord, pendingRecord) || other.pendingRecord == pendingRecord));
}


@override
int get hashCode => Object.hash(runtimeType,pendingRecord);

@override
String toString() {
  return 'CaptureState.needsFolderPick(pendingRecord: $pendingRecord)';
}


}

/// @nodoc
abstract mixin class $CaptureNeedsFolderPickCopyWith<$Res> implements $CaptureStateCopyWith<$Res> {
  factory $CaptureNeedsFolderPickCopyWith(CaptureNeedsFolderPick value, $Res Function(CaptureNeedsFolderPick) _then) = _$CaptureNeedsFolderPickCopyWithImpl;
@useResult
$Res call({
 CaptureRecord pendingRecord
});


$CaptureRecordCopyWith<$Res> get pendingRecord;

}
/// @nodoc
class _$CaptureNeedsFolderPickCopyWithImpl<$Res>
    implements $CaptureNeedsFolderPickCopyWith<$Res> {
  _$CaptureNeedsFolderPickCopyWithImpl(this._self, this._then);

  final CaptureNeedsFolderPick _self;
  final $Res Function(CaptureNeedsFolderPick) _then;

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? pendingRecord = null,}) {
  return _then(CaptureNeedsFolderPick(
null == pendingRecord ? _self.pendingRecord : pendingRecord // ignore: cast_nullable_to_non_nullable
as CaptureRecord,
  ));
}

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CaptureRecordCopyWith<$Res> get pendingRecord {
  
  return $CaptureRecordCopyWith<$Res>(_self.pendingRecord, (value) {
    return _then(_self.copyWith(pendingRecord: value));
  });
}
}

/// @nodoc


class CaptureFolderUnreachable implements CaptureState {
  const CaptureFolderUnreachable(this.pendingRecord);
  

 final  CaptureRecord pendingRecord;

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CaptureFolderUnreachableCopyWith<CaptureFolderUnreachable> get copyWith => _$CaptureFolderUnreachableCopyWithImpl<CaptureFolderUnreachable>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CaptureFolderUnreachable&&(identical(other.pendingRecord, pendingRecord) || other.pendingRecord == pendingRecord));
}


@override
int get hashCode => Object.hash(runtimeType,pendingRecord);

@override
String toString() {
  return 'CaptureState.folderUnreachable(pendingRecord: $pendingRecord)';
}


}

/// @nodoc
abstract mixin class $CaptureFolderUnreachableCopyWith<$Res> implements $CaptureStateCopyWith<$Res> {
  factory $CaptureFolderUnreachableCopyWith(CaptureFolderUnreachable value, $Res Function(CaptureFolderUnreachable) _then) = _$CaptureFolderUnreachableCopyWithImpl;
@useResult
$Res call({
 CaptureRecord pendingRecord
});


$CaptureRecordCopyWith<$Res> get pendingRecord;

}
/// @nodoc
class _$CaptureFolderUnreachableCopyWithImpl<$Res>
    implements $CaptureFolderUnreachableCopyWith<$Res> {
  _$CaptureFolderUnreachableCopyWithImpl(this._self, this._then);

  final CaptureFolderUnreachable _self;
  final $Res Function(CaptureFolderUnreachable) _then;

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? pendingRecord = null,}) {
  return _then(CaptureFolderUnreachable(
null == pendingRecord ? _self.pendingRecord : pendingRecord // ignore: cast_nullable_to_non_nullable
as CaptureRecord,
  ));
}

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CaptureRecordCopyWith<$Res> get pendingRecord {
  
  return $CaptureRecordCopyWith<$Res>(_self.pendingRecord, (value) {
    return _then(_self.copyWith(pendingRecord: value));
  });
}
}

/// @nodoc


class CapturePersistFailed implements CaptureState {
  const CapturePersistFailed(this.kind, this.pendingRecord);
  

 final  StorageFailureKind kind;
 final  CaptureRecord pendingRecord;

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CapturePersistFailedCopyWith<CapturePersistFailed> get copyWith => _$CapturePersistFailedCopyWithImpl<CapturePersistFailed>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CapturePersistFailed&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.pendingRecord, pendingRecord) || other.pendingRecord == pendingRecord));
}


@override
int get hashCode => Object.hash(runtimeType,kind,pendingRecord);

@override
String toString() {
  return 'CaptureState.persistFailed(kind: $kind, pendingRecord: $pendingRecord)';
}


}

/// @nodoc
abstract mixin class $CapturePersistFailedCopyWith<$Res> implements $CaptureStateCopyWith<$Res> {
  factory $CapturePersistFailedCopyWith(CapturePersistFailed value, $Res Function(CapturePersistFailed) _then) = _$CapturePersistFailedCopyWithImpl;
@useResult
$Res call({
 StorageFailureKind kind, CaptureRecord pendingRecord
});


$CaptureRecordCopyWith<$Res> get pendingRecord;

}
/// @nodoc
class _$CapturePersistFailedCopyWithImpl<$Res>
    implements $CapturePersistFailedCopyWith<$Res> {
  _$CapturePersistFailedCopyWithImpl(this._self, this._then);

  final CapturePersistFailed _self;
  final $Res Function(CapturePersistFailed) _then;

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? pendingRecord = null,}) {
  return _then(CapturePersistFailed(
null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as StorageFailureKind,null == pendingRecord ? _self.pendingRecord : pendingRecord // ignore: cast_nullable_to_non_nullable
as CaptureRecord,
  ));
}

/// Create a copy of CaptureState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CaptureRecordCopyWith<$Res> get pendingRecord {
  
  return $CaptureRecordCopyWith<$Res>(_self.pendingRecord, (value) {
    return _then(_self.copyWith(pendingRecord: value));
  });
}
}

// dart format on
