import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/crypto_repository.dart';
import 'package:smartfinance/features/crypto/public_address.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AppDatabase openInMemoryDb() {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    return db;
  }

  CryptoAssetsCompanion assetDraft({
    required String id,
    required String symbol,
    required String balanceRaw,
    required int decimals,
    int? priceIrrMinor,
    int? priceUsdCents,
    String? contractAddress,
    int isStale = 0,
  }) {
    return CryptoAssetsCompanion.insert(
      id: id,
      walletId: 'placeholder',
      symbol: symbol,
      contractAddress: Value(contractAddress),
      balanceRaw: balanceRaw,
      decimals: decimals,
      priceIrrMinor: Value(priceIrrMinor),
      priceUsdCents: Value(priceUsdCents),
      isStale: isStale,
      updatedAt: 0,
    );
  }

  group('CryptoRepository wallet uniqueness & validation', () {
    test(
      'rejects duplicate wallet within same (chain, network, address) regardless of EIP-55 casing, while allowing other networks',
      () async {
        final db = openInMemoryDb();
        final repo = CryptoRepository(db);

        const addr1 = '0x1111111111111111111111111111111111111111';
        await repo.addWallet(
          id: 'w-eth-1',
          chain: 'evm',
          network: 'ethereum',
          address: addr1,
          label: 'Main ETH',
          addressFormat: 'eoa',
        );

        await expectLater(
          () => repo.addWallet(
            id: 'w-eth-dup',
            chain: 'evm',
            network: 'ethereum',
            address: addr1,
            label: 'Duplicate ETH',
          ),
          throwsA(isA<SqliteException>()),
        );

        // Also test an address containing a-f hex digits across lowercase,
        // uppercase, and mixed-case EIP-55 checksum forms.
        const addrHexLower = '0xabcdefabcdefabcdefabcdefabcdefabcdefabcd';
        final addrHexChecksum = publicAddress(addrHexLower, 'ethereum');
        final addrHexUpper = '0x${addrHexLower.substring(2).toUpperCase()}';
        expect(addrHexChecksum, isNot(equals(addrHexLower)));
        expect(addrHexChecksum, isNot(equals(addrHexUpper)));

        await repo.addWallet(
          id: 'w-hex-lower',
          chain: 'evm',
          network: 'ethereum',
          address: addrHexLower,
          label: 'Hex Lower',
        );

        await expectLater(
          () => repo.addWallet(
            id: 'w-hex-checksum',
            chain: 'evm',
            network: 'ethereum',
            address: addrHexChecksum,
            label: 'Hex Checksum Dup',
          ),
          throwsA(isA<SqliteException>()),
        );

        await expectLater(
          () => repo.addWallet(
            id: 'w-hex-upper',
            chain: 'evm',
            network: 'ethereum',
            address: addrHexUpper,
            label: 'Hex Upper Dup',
          ),
          throwsA(isA<SqliteException>()),
        );

        // Same address on a different network succeeds.
        await repo.addWallet(
          id: 'w-arb-1',
          chain: 'evm',
          network: 'arbitrum',
          address: addr1,
          label: 'Arbitrum Wallet',
        );

        final wallets = await db.select(db.cryptoWallets).get();
        expect(
          wallets.map((w) => (w.id, w.network, w.address)),
          containsAll([
            ('w-eth-1', 'ethereum', addr1),
            ('w-arb-1', 'arbitrum', addr1),
          ]),
        );
        expect(
          wallets.where((w) => w.address == addr1).length,
          2,
        );
      },
    );

    test(
      'throws ArgumentError on mismatched chain/network or invalid public address',
      () async {
        final db = openInMemoryDb();
        final repo = CryptoRepository(db);

        await expectLater(
          () => repo.addWallet(
            id: 'bad-chain-1',
            chain: 'bitcoin',
            network: 'ethereum',
            address: '0x1111111111111111111111111111111111111111',
            label: 'Mismatch',
          ),
          throwsArgumentError,
        );

        await expectLater(
          () => repo.addWallet(
            id: 'bad-chain-2',
            chain: 'evm',
            network: 'bitcoin',
            address: '1A1zP1eP5QGefi2DMPTfTL5SLmv7DivfNa',
            label: 'Mismatch 2',
          ),
          throwsArgumentError,
        );

        await expectLater(
          () => repo.addWallet(
            id: 'bad-addr-1',
            chain: 'evm',
            network: 'ethereum',
            address: 'not-a-valid-address',
            label: 'Invalid',
          ),
          throwsArgumentError,
        );

        await expectLater(
          () => repo.addWallet(
            id: 'bad-addr-2',
            chain: 'evm',
            network: 'ethereum',
            // Invalid mixed-case EIP-55 checksum.
            address: '0xAbCdEfAbCdEfAbCdEfAbCdEfAbCdEfAbCdEfAbCd',
            label: 'Invalid Checksum',
          ),
          throwsArgumentError,
        );

        expect(await db.select(db.cryptoWallets).get(), isEmpty);
      },
    );

    test(
      'allows re-adding same (chain, network, address) when previous wallet is soft-deleted',
      () async {
        final db = openInMemoryDb();
        final repo = CryptoRepository(db);
        const addr = '0x2222222222222222222222222222222222222222';

        await repo.addWallet(
          id: 'w-deleted',
          chain: 'evm',
          network: 'ethereum',
          address: addr,
          label: 'Old Wallet',
        );
        await (db.update(
          db.cryptoWallets,
        )..where((row) => row.id.equals('w-deleted'))).write(
          const CryptoWalletsCompanion(deletedAt: Value(1000)),
        );

        await repo.addWallet(
          id: 'w-restored',
          chain: 'evm',
          network: 'ethereum',
          address: addr,
          label: 'Restored Wallet',
        );

        final portfolio = await repo.watchPortfolio().first;
        expect(portfolio.keys.map((w) => w.id), ['w-restored']);
      },
    );
  });

  group('CryptoRepository replaceAssets & integer valuation', () {
    test(
      'replaces prior assets, computes exact BigInt integer valuations, sorts by symbol, and increments wallet version',
      () async {
        final db = openInMemoryDb();
        final repo = CryptoRepository(db);

        await repo.addWallet(
          id: 'w-1',
          chain: 'evm',
          network: 'ethereum',
          address: '0x1111111111111111111111111111111111111111',
          label: 'Portfolio Wallet',
        );

        // Seed an initial asset directly so wallet starts at version 1 with
        // lastSyncedAt == null before replaceAssets is invoked.
        await db.into(db.cryptoAssets).insert(
              CryptoAssetsCompanion.insert(
                id: 'asset-old',
                walletId: 'w-1',
                symbol: 'DAI',
                balanceRaw: '1000000000000000000',
                decimals: 18,
                isStale: 0,
                updatedAt: 1000,
              ),
            );

        final beforeWallet = await (db.select(
          db.cryptoWallets,
        )..where((row) => row.id.equals('w-1'))).getSingle();
        expect(beforeWallet.version, 1);
        expect(beforeWallet.lastSyncedAt, isNull);

        // Pass USDT before ETH to verify watchPortfolio() orders by symbol ASC.
        await repo.replaceAssets('w-1', [
          assetDraft(
            id: 'asset-usdt',
            symbol: 'USDT',
            contractAddress: '0xdAC17F958D2ee523a2206206994597C13D831ec7',
            balanceRaw: '371000000',
            decimals: 6,
            priceIrrMinor: 672500,
            priceUsdCents: 100,
          ),
          assetDraft(
            id: 'asset-eth',
            symbol: 'ETH',
            balanceRaw: '1500000000000000000',
            decimals: 18,
            priceIrrMinor: 200000000000,
            priceUsdCents: 300000,
          ),
        ]);

        final portfolio = await repo.watchPortfolio().first;
        expect(portfolio.keys, hasLength(1));

        final wallet = portfolio.keys.single;
        expect(wallet.id, 'w-1');
        expect(wallet.version, 2);
        expect(wallet.lastSyncedAt, isNotNull);

        final assets = portfolio[wallet]!;
        expect(assets.map((a) => a.symbol).toList(), ['ETH', 'USDT']);

        final eth = assets[0];
        expect(eth.id, 'asset-eth');
        expect(eth.valueIrrMinor, 300000000000);
        expect(eth.valueUsdCents, 450000);
        expect(eth.valueOverflow, 0);

        final usdt = assets[1];
        expect(usdt.id, 'asset-usdt');
        expect(usdt.valueIrrMinor, 249497500);
        expect(usdt.valueUsdCents, 37100);
        expect(usdt.valueOverflow, 0);

        // Old asset was deleted.
        final oldRows = await (db.select(
          db.cryptoAssets,
        )..where((row) => row.id.equals('asset-old'))).get();
        expect(oldRows, isEmpty);
      },
    );

    test(
      'handles signed 64-bit integer overflow and exact maxInt64 boundary',
      () async {
        final db = openInMemoryDb();
        final repo = CryptoRepository(db);

        await repo.addWallet(
          id: 'w-overflow',
          chain: 'evm',
          network: 'ethereum',
          address: '0x3333333333333333333333333333333333333333',
          label: 'Overflow Wallet',
        );

        await repo.replaceAssets('w-overflow', [
          assetDraft(
            id: 'a-over-with-usd',
            symbol: 'BIG1',
            balanceRaw: '1000000000000000000000', // 10^21 -> 1000 units at 18 decimals
            decimals: 18,
            priceIrrMinor: 10000000000000000, // 10^16 -> 10^19 > maxInt64
            priceUsdCents: 100, // 1000 * 100 = 100000 (within int64)
          ),
          assetDraft(
            id: 'a-over-null-usd',
            symbol: 'BIG2',
            balanceRaw: '1000000000000000000000',
            decimals: 18,
            priceIrrMinor: 10000000000000000,
            priceUsdCents: null,
          ),
          assetDraft(
            id: 'a-boundary-max',
            symbol: 'MAX64',
            balanceRaw: '9223372036854775807', // 2^63 - 1
            decimals: 0,
            priceIrrMinor: 1,
            priceUsdCents: null,
          ),
          assetDraft(
            id: 'a-boundary-over',
            symbol: 'OVER64',
            balanceRaw: '9223372036854775808', // 2^63 (maxInt64 + 1)
            decimals: 0,
            priceIrrMinor: 1,
            priceUsdCents: null,
          ),
        ]);

        final portfolio = await repo.watchPortfolio().first;
        final byId = {
          for (final asset in portfolio.values.single) asset.id: asset,
        };

        final overWithUsd = byId['a-over-with-usd']!;
        expect(overWithUsd.valueIrrMinor, isNull);
        expect(overWithUsd.valueUsdCents, 100000);
        expect(overWithUsd.valueOverflow, 1);

        final overNullUsd = byId['a-over-null-usd']!;
        expect(overNullUsd.valueIrrMinor, isNull);
        expect(overNullUsd.valueUsdCents, isNull);
        expect(overNullUsd.valueOverflow, 1);

        final boundaryMax = byId['a-boundary-max']!;
        expect(boundaryMax.valueIrrMinor, 9223372036854775807);
        expect(boundaryMax.valueUsdCents, isNull);
        expect(boundaryMax.valueOverflow, 0);

        final boundaryOver = byId['a-boundary-over']!;
        expect(boundaryOver.valueIrrMinor, isNull);
        expect(boundaryOver.valueUsdCents, isNull);
        expect(boundaryOver.valueOverflow, 1);
      },
    );
  });
}
