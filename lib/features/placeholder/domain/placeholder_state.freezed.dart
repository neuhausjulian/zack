// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'placeholder_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PlaceholderState {

 String get label;
/// Create a copy of PlaceholderState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlaceholderStateCopyWith<PlaceholderState> get copyWith => _$PlaceholderStateCopyWithImpl<PlaceholderState>(this as PlaceholderState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlaceholderState&&(identical(other.label, label) || other.label == label));
}


@override
int get hashCode => Object.hash(runtimeType,label);

@override
String toString() {
  return 'PlaceholderState(label: $label)';
}


}

/// @nodoc
abstract mixin class $PlaceholderStateCopyWith<$Res>  {
  factory $PlaceholderStateCopyWith(PlaceholderState value, $Res Function(PlaceholderState) _then) = _$PlaceholderStateCopyWithImpl;
@useResult
$Res call({
 String label
});




}
/// @nodoc
class _$PlaceholderStateCopyWithImpl<$Res>
    implements $PlaceholderStateCopyWith<$Res> {
  _$PlaceholderStateCopyWithImpl(this._self, this._then);

  final PlaceholderState _self;
  final $Res Function(PlaceholderState) _then;

/// Create a copy of PlaceholderState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? label = null,}) {
  return _then(_self.copyWith(
label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [PlaceholderState].
extension PlaceholderStatePatterns on PlaceholderState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlaceholderState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlaceholderState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlaceholderState value)  $default,){
final _that = this;
switch (_that) {
case _PlaceholderState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlaceholderState value)?  $default,){
final _that = this;
switch (_that) {
case _PlaceholderState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String label)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlaceholderState() when $default != null:
return $default(_that.label);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String label)  $default,) {final _that = this;
switch (_that) {
case _PlaceholderState():
return $default(_that.label);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String label)?  $default,) {final _that = this;
switch (_that) {
case _PlaceholderState() when $default != null:
return $default(_that.label);case _:
  return null;

}
}

}

/// @nodoc


class _PlaceholderState implements PlaceholderState {
  const _PlaceholderState({required this.label});
  

@override final  String label;

/// Create a copy of PlaceholderState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlaceholderStateCopyWith<_PlaceholderState> get copyWith => __$PlaceholderStateCopyWithImpl<_PlaceholderState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlaceholderState&&(identical(other.label, label) || other.label == label));
}


@override
int get hashCode => Object.hash(runtimeType,label);

@override
String toString() {
  return 'PlaceholderState(label: $label)';
}


}

/// @nodoc
abstract mixin class _$PlaceholderStateCopyWith<$Res> implements $PlaceholderStateCopyWith<$Res> {
  factory _$PlaceholderStateCopyWith(_PlaceholderState value, $Res Function(_PlaceholderState) _then) = __$PlaceholderStateCopyWithImpl;
@override @useResult
$Res call({
 String label
});




}
/// @nodoc
class __$PlaceholderStateCopyWithImpl<$Res>
    implements _$PlaceholderStateCopyWith<$Res> {
  __$PlaceholderStateCopyWithImpl(this._self, this._then);

  final _PlaceholderState _self;
  final $Res Function(_PlaceholderState) _then;

/// Create a copy of PlaceholderState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? label = null,}) {
  return _then(_PlaceholderState(
label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
