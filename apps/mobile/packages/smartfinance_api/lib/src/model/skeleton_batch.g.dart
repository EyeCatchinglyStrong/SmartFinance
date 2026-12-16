// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'skeleton_batch.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SkeletonBatch extends SkeletonBatch {
  @override
  final int bundleVersion;
  @override
  final BuiltList<SkeletonItem> skeletons;

  factory _$SkeletonBatch([void Function(SkeletonBatchBuilder)? updates]) =>
      (SkeletonBatchBuilder()..update(updates))._build();

  _$SkeletonBatch._({required this.bundleVersion, required this.skeletons})
      : super._();
  @override
  SkeletonBatch rebuild(void Function(SkeletonBatchBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SkeletonBatchBuilder toBuilder() => SkeletonBatchBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SkeletonBatch &&
        bundleVersion == other.bundleVersion &&
        skeletons == other.skeletons;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, bundleVersion.hashCode);
    _$hash = $jc(_$hash, skeletons.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SkeletonBatch')
          ..add('bundleVersion', bundleVersion)
          ..add('skeletons', skeletons))
        .toString();
  }
}

class SkeletonBatchBuilder
    implements Builder<SkeletonBatch, SkeletonBatchBuilder> {
  _$SkeletonBatch? _$v;

  int? _bundleVersion;
  int? get bundleVersion => _$this._bundleVersion;
  set bundleVersion(int? bundleVersion) =>
      _$this._bundleVersion = bundleVersion;

  ListBuilder<SkeletonItem>? _skeletons;
  ListBuilder<SkeletonItem> get skeletons =>
      _$this._skeletons ??= ListBuilder<SkeletonItem>();
  set skeletons(ListBuilder<SkeletonItem>? skeletons) =>
      _$this._skeletons = skeletons;

  SkeletonBatchBuilder() {
    SkeletonBatch._defaults(this);
  }

  SkeletonBatchBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _bundleVersion = $v.bundleVersion;
      _skeletons = $v.skeletons.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SkeletonBatch other) {
    _$v = other as _$SkeletonBatch;
  }

  @override
  void update(void Function(SkeletonBatchBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SkeletonBatch build() => _build();

  _$SkeletonBatch _build() {
    _$SkeletonBatch _$result;
    try {
      _$result = _$v ??
          _$SkeletonBatch._(
            bundleVersion: BuiltValueNullFieldError.checkNotNull(
                bundleVersion, r'SkeletonBatch', 'bundleVersion'),
            skeletons: skeletons.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'skeletons';
        skeletons.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'SkeletonBatch', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
