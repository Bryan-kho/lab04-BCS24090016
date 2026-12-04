import 'dart:typed_data';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:style_ts/database.dart';
import 'package:style_ts/models.dart';
import 'package:style_ts/theme_prefs.dart';

void main() {
  // Initialize FFI database factory so SQLite runs in memory on desktop tests
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late AppDatabase appDb;

  setUp(() async {
    // Mock Android Keystore in memory for unit tests
    FlutterSecureStorage.setMockInitialValues({});
    appDb = await AppDatabase.open(path: inMemoryDatabasePath);
  });

  tearDown(() async {
    await appDb.close();
  });

  test('Register and login flow with password hashing & keystore aesthetic', () async {
    // 1. Register a new user
    final user = await appDb.register('Demo@Test.com', 'secret1');
    expect(user.email, 'demo@test.com');
    expect(user.aesthetic, isNull);

    // 2. Reject duplicate email
    expect(
          () => appDb.register('demo@test.com', 'secret1'),
      throwsA(isA<AuthException>()),
    );

    // 3. Reject wrong password
    expect(
          () => appDb.login('demo@test.com', 'wrongpass'),
      throwsA(isA<AuthException>()),
    );

    // 4. Save aesthetic to mocked Android Keystore and verify persistence on login
    await appDb.setAesthetic(user.id, 'rock_punk');
    final loggedIn = await appDb.login('demo@test.com', 'secret1');
    expect(loggedIn.aesthetic, 'rock_punk');
  });

  test('Wardrobe CRUD operations with BLOB images and category filtering', () async {
    final user = await appDb.register('wardrobe@test.com', 'secret1');
    final sampleImage = Uint8List.fromList([137, 80, 78, 71]);

    // 1. Add outfits across different aesthetics
    final fit1 = await appDb.addOutfit(
      userId: user.id,
      category: 'rock_punk',
      title: 'Friday gig fit',
      notes: 'Leather jacket & boots',
      image: sampleImage,
    );
    await appDb.addOutfit(
      userId: user.id,
      category: 'y2k',
      title: 'Baggy jeans look',
      image: sampleImage,
    );

    // 2. Query filtered by aesthetic
    final punkFits = await appDb.outfits(user.id, category: 'rock_punk');
    expect(punkFits.length, 1);
    expect(punkFits.first.title, 'Friday gig fit');
    expect(punkFits.first.image, sampleImage);

    // 3. Delete outfit and verify removal
    await appDb.deleteOutfit(user.id, fit1.id);
    final afterDelete = await appDb.outfits(user.id, category: 'rock_punk');
    expect(afterDelete, isEmpty);
  });
  test('ThemePrefs persists dark and light mode in Android Keystore', () async {
    // 1. Default theme should be dark (true)
    expect(await ThemePrefs.loadThemeMode(), isTrue);

    // 2. Save light mode and verify persistence
    await ThemePrefs.saveThemeMode(false);
    expect(await ThemePrefs.loadThemeMode(), isFalse);

    // 3. Save dark mode again and verify persistence
    await ThemePrefs.saveThemeMode(true);
    expect(await ThemePrefs.loadThemeMode(), isTrue);
  });
}