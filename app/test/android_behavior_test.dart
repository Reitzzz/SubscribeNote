import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dingxiaoyue/main.dart';
import 'package:dingxiaoyue/pages.dart';
import 'package:dingxiaoyue/store.dart';
import 'package:dingxiaoyue/ui.dart';

// Platform behavior that only shows up on Android: system back handling,
// large font settings and the navigation-bar inset.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadAssets();
    final iconFont = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await iconFont.load();
    final font = File('C:/Windows/Fonts/msyh.ttc');
    if (await font.exists()) {
      final loader = FontLoader('Roboto')
        ..addFont(
          font.readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
        );
      await loader.load();
    }
  });

  Future<ProviderContainer> pumpApp(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    await tester.runAsync(() => container.read(storeProvider.future));
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    router.go('/');
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const DingApp()),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('large system font stays inside the fixed-height rows', (
    tester,
  ) async {
    final container = await pumpApp(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final id = container
        .read(storeProvider)
        .requireValue
        .subscriptions
        .first
        .id;
    for (final path in [
      '/',
      '/statistics',
      '/library',
      '/alternatives',
      '/settings',
      '/add',
      '/detail/$id',
    ]) {
      router.go(path);
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'layout overflow at $path',
      );
    }
  });

  testWidgets('system back on a bottom tab returns to home', (tester) async {
    await pumpApp(tester);
    router.go('/statistics');
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/');
    expect(find.byType(HomePage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('scroll content clears the system navigation bar', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(bottom: 48);
    tester.view.viewPadding = const FakeViewPadding(bottom: 48);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await pumpApp(tester);
    router.go('/settings');
    await tester.pumpAndSettle();
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    final footer = tester.getRect(find.textContaining('当前版本 0.1.0'));
    expect(footer.bottom, lessThanOrEqualTo(844 - 48));
  });
}
