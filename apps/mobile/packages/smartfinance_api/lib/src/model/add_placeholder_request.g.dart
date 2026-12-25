// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'add_placeholder_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AddPlaceholderRequest extends AddPlaceholderRequest {
  @override
  final String nickname;

  factory _$AddPlaceholderRequest(
          [void Function(AddPlaceholderRequestBuilder)? updates]) =>
      (AddPlaceholderRequestBuilder()..update(updates))._build();

  _$AddPlaceholderRequest._({required this.nickname}) : super._();
  @override
  AddPlaceholderRequest rebuild(
          void Function(AddPlaceholderRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  AddPlaceholderRequestBuilder toBuilder() =>
      AddPlaceholderRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AddPlaceholderRequest && nickname == other.nickname;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, nickname.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AddPlaceholderRequest')
          ..add('nickname', nickname))
        .toString();
  }
}

class AddPlaceholderRequestBuilder
    implements Builder<AddPlaceholderRequest, AddPlaceholderRequestBuilder> {
  _$AddPlaceholderRequest? _$v;

  String? _nickname;
  String? get nickname => _$this._nickname;
  set nickname(String? nickname) => _$this._nickname = nickname;

  AddPlaceholderRequestBuilder() {
    AddPlaceholderRequest._defaults(this);
  }

  AddPlaceholderRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _nickname = $v.nickname;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AddPlaceholderRequest other) {
    _$v = other as _$AddPlaceholderRequest;
  }

  @override
  void update(void Function(AddPlaceholderRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AddPlaceholderRequest build() => _build();

  _$AddPlaceholderRequest _build() {
    final _$result = _$v ??
        _$AddPlaceholderRequest._(
          nickname: BuiltValueNullFieldError.checkNotNull(
              nickname, r'AddPlaceholderRequest', 'nickname'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
