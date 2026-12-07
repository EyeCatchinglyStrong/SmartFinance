import '../../data/local/repositories/account_repository.dart';
import '../parse/normalizers.dart';

class AccountDiscovery {
  const AccountDiscovery(this._accounts);

  final AccountRepository _accounts;

  /// Unidentified messages remain unlinked until an account suffix is known.
  Future<String?> resolve({
    required String accountId,
    required String sender,
    required String? last4,
    String? templateBankId,
    String kind = 'card',
  }) async {
    final suffix = normalizeDigits(last4?.trim() ?? '');
    if (!RegExp(r'^[0-9]{4}$').hasMatch(suffix) || kind == 'cash') return null;
    return _accounts.upsertDiscovered(
      id: accountId,
      senderId: sender,
      last4: suffix,
      bankId: templateBankId,
      kind: kind,
    );
  }
}
