// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'skeleton_item.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SkeletonItem extends SkeletonItem {
  @override
  final String bankId;
  @override
  final String senderId;
  @override
  final String skeletonText;
  @override
  final String skeletonHash;

  factory _$SkeletonItem([void Function(SkeletonItemBuilder)? updates]) =>
      (SkeletonItemBuilder()..update(updates))._build();

  _$SkeletonItem._(
      {required this.bankId,
      required this.senderId,
      required this.skeletonText,
      required this.skeletonHash})
      : super._();
  @override
  SkeletonItem rebuild(void Function(SkeletonItemBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SkeletonItemBuilder toBuilder() => SkeletonItemBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SkeletonItem &&
        bankId == other.bankId &&
        senderId == other.senderId &&
        skeletonText == other.skeletonText &&
        skeletonHash == other.skeletonHash;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, bankId.hashCode);
    _$hash = $jc(_$hash, senderId.hashCode);
    _$hash = $jc(_$hash, skeletonText.hashCode);
    _$hash = $jc(_$hash, skeletonHash.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SkeletonItem')
          ..add('bankId', bankId)
          ..add('senderId', senderId)
          ..add('skeletonText', skeletonText)
          ..add('skeletonHash', skeletonHash))
        .toString();
  }
}

class SkeletonItemBuilder
    implements Builder<SkeletonItem, SkeletonItemBuilder> {
  _$SkeletonItem? _$v;

  String? _bankId;
  String? get bankId => _$this._bankId;
  set bankId(String? bankId) => _$this._bankId = bankId;

  String? _senderId;
  String? get senderId => _$this._senderId;
  set senderId(String? senderId) => _$this._senderId = senderId;

  String? _skeletonText;
  String? get skeletonText => _$this._skeletonText;
  set skeletonText(String? skeletonText) => _$this._skeletonText = skeletonText;

  String? _skeletonHash;
  String? get skeletonHash => _$this._skeletonHash;
  set skeletonHash(String? skeletonHash) => _$this._skeletonHash = skeletonHash;

  SkeletonItemBuilder() {
    SkeletonItem._defaults(this);
  }

  SkeletonItemBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _bankId = $v.bankId;
      _senderId = $v.senderId;
      _skeletonText = $v.skeletonText;
      _skeletonHash = $v.skeletonHash;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SkeletonItem other) {
    _$v = other as _$SkeletonItem;
  }

  @override
  void update(void Function(SkeletonItemBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SkeletonItem build() => _build();

  _$SkeletonItem _build() {
    final _$result = _$v ??
        _$SkeletonItem._(
          bankId: BuiltValueNullFieldError.checkNotNull(
              bankId, r'SkeletonItem', 'bankId'),
          senderId: BuiltValueNullFieldError.checkNotNull(
              senderId, r'SkeletonItem', 'senderId'),
          skeletonText: BuiltValueNullFieldError.checkNotNull(
              skeletonText, r'SkeletonItem', 'skeletonText'),
          skeletonHash: BuiltValueNullFieldError.checkNotNull(
              skeletonHash, r'SkeletonItem', 'skeletonHash'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
