import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dingxiaoyue/domain.dart';
import 'package:dingxiaoyue/pages.dart';
import 'package:dingxiaoyue/store.dart';

class DatedStore extends Store {
  DatedStore(this.date);
  final DateTime date;
  @override
  DateTime get today => date;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const rates = {'CNY': 1000000, 'USD': 9000000};

  for (final marchDay in [28, 31]) {
    test(
      'date-keyed ledger on March $marchDay survives upgrade and reopen',
      () async {
        final temp = await Directory.systemTemp.createTemp('billing-upgrade-');
        final file = File('${temp.path}/ledger.sqlite');
        var db = AppDatabase(NativeDatabase(file));
        ProviderContainer? container;
        addTearDown(() async {
          container?.dispose();
          await db.close();
          await temp.delete(recursive: true);
        });
        final subscription = Subscription(
          id: 'month-end',
          name: 'Month end',
          category: '其他',
          start: DateTime.utc(2026, 1, 31),
          amount: 1000,
          currency: 'USD',
          events: [
            PlanEvent(
              id: 'price-change',
              type: 'change',
              date: DateTime.utc(2026, 2, 28),
              amount: 2000,
              currency: 'USD',
            ),
          ],
        );
        await db.customStatement(
          'INSERT INTO subscriptions(id,payload,device_id) VALUES (?,?,?)',
          [subscription.id, encode(subscription.toJson()), 'test-device'],
        );
        final event = subscription.events.single;
        await db.customStatement(
          'INSERT INTO events(id,subscription_id,payload) VALUES (?,?,?)',
          [
            event.id,
            subscription.id,
            encode({...event.toJson(), 'subscriptionId': subscription.id}),
          ],
        );
        for (final setting in {
          'initialized': true,
          'deviceId': 'test-device',
          'rates': rates,
        }.entries) {
          await db.customStatement(
            'INSERT INTO settings(id,payload) VALUES (?,?)',
            [setting.key, encode(setting.value)],
          );
        }
        final oldPayloads = <String, String>{};
        for (final (date, amount) in [
          (DateTime.utc(2026, 1, 31), 1000),
          (DateTime.utc(2026, 2, 28), 2000),
          (DateTime.utc(2026, 3, marchDay), 2000),
        ]) {
          final charge = Charge(
            '${subscription.id}:${dateText(date)}',
            subscription.id,
            date,
            amount,
            'USD',
            amount * 7,
            7000000,
          );
          final payload = encode(charge.toJson());
          oldPayloads[charge.id] = payload;
          await db.customStatement(
            'INSERT INTO charges(id,subscription_id,payload) VALUES (?,?,?)',
            [charge.id, subscription.id, payload],
          );
        }
        await db.close();
        db = AppDatabase(NativeDatabase(file));

        Future<AppData> openAt(DateTime now) async {
          container = ProviderContainer(
            overrides: [
              databaseProvider.overrideWithValue(db),
              storeProvider.overrideWith(() => DatedStore(now)),
            ],
          );
          return container!.read(storeProvider.future);
        }

        final firstDate = DateTime.utc(2026, 3, marchDay);
        var data = await openAt(firstDate);
        expect(data.charges, hasLength(3));
        expect(data.charges.fold<int>(0, (sum, c) => sum + c.amount), 5000);
        expect(data.charges.fold<int>(0, (sum, c) => sum + c.cny!), 35000);
        expect(
          data.entries(DateTime.utc(2026, 3, 31), firstDate),
          hasLength(3),
        );
        expect(
          nextDate(data.subscriptions.single, data, firstDate),
          DateTime.utc(2026, 4, 30),
        );

        for (final now in [
          DateTime.utc(2026, 3, 31),
          DateTime.utc(2026, 4, 30),
          DateTime.utc(2026, 4, 30),
        ]) {
          container!.dispose();
          container = null;
          await db.close();
          db = AppDatabase(NativeDatabase(file));
          data = await openAt(now);
          expect(data.charges, hasLength(now.month == 3 ? 3 : 4));
          expect(data.entries(now, now), hasLength(data.charges.length));
          final rows = await db
              .customSelect('SELECT id,payload FROM charges')
              .get();
          final payloads = {
            for (final row in rows)
              row.read<String>('id'): row.read<String>('payload'),
          };
          for (final old in oldPayloads.entries) {
            expect(
              payloads[old.key],
              old.value,
              reason: 'Historical date, amount and FX must remain unchanged',
            );
          }
        }
        final april = data.charges.singleWhere(
          (c) => c.date == DateTime.utc(2026, 4, 30),
        );
        expect(april.amount, 2000);
        expect(april.cny, 18000);
        expect(april.rate, 9000000);
      },
    );
  }

  test('legacy cycle matching does not hide a separate upgrade payment', () {
    final now = DateTime.utc(2026, 3, 31);
    final subscription = Subscription(
      id: 'upgrade-boundary',
      name: 'Upgrade boundary',
      category: '其他',
      start: DateTime.utc(2026, 1, 31),
      amount: 1000,
      events: [
        PlanEvent(
          id: 'change',
          type: 'change',
          date: DateTime.utc(2026, 2, 28),
          amount: 2000,
        ),
        PlanEvent(
          id: 'upgrade',
          type: 'upgrade',
          date: DateTime.utc(2026, 3, 28),
          amount: 3000,
          difference: 500,
        ),
      ],
    );
    final old = Charge(
      '${subscription.id}:2026.03.28',
      subscription.id,
      DateTime.utc(2026, 3, 28),
      3000,
      'CNY',
      3000,
      1000000,
    );
    final data = AppData([subscription], [old], {'rates': rates});
    expect(
      data
          .unbooked(subscription, now)
          .where((c) => c.id == '${subscription.id}:upgrade'),
      hasLength(1),
    );
    expect(
      data.unbooked(subscription, now).where((c) => c.date == now),
      isEmpty,
    );
  });

  test('cycle identities stay distinct across reset and trial boundaries', () {
    final now = DateTime.utc(2026, 4, 30);
    final subscription = Subscription(
      id: 'reset-boundary',
      name: 'Reset boundary',
      category: '其他',
      start: DateTime.utc(2026, 1, 1),
      amount: 1000,
      trialCount: 7,
      trialDays: true,
      events: [
        PlanEvent(
          id: 'reset',
          type: 'upgrade',
          date: DateTime.utc(2026, 1, 20),
          amount: 2000,
          difference: 500,
          reset: true,
        ),
      ],
    );
    final charges = schedule(subscription, now, rates);
    expect(charges.map((c) => dateText(c.date)), [
      '2026.01.01',
      '2026.01.08',
      '2026.01.20',
      '2026.02.20',
      '2026.03.20',
      '2026.04.20',
    ]);
    expect(charges.map((c) => c.id).toSet(), hasLength(charges.length));
    final booked = charges.where((c) => c.date.month <= 2).toList();
    final data = AppData([subscription], booked, {'rates': rates});
    expect(data.unbooked(subscription, now).map((c) => dateText(c.date)), [
      '2026.03.20',
      '2026.04.20',
    ]);
  });

  test(
    'fresh booking preserves trial and upgrade charges in the same month',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final now = DateTime.utc(2026, 3, 31);
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          storeProvider.overrideWith(() => DatedStore(now)),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await db.close();
      });
      await container.read(storeProvider.future);
      final subscription = Subscription(
        id: 'fresh',
        name: 'Trial and upgrade',
        category: '其他',
        start: DateTime.utc(2026, 1, 1),
        amount: 1000,
        trialCount: 7,
        trialDays: true,
        trialAmount: 0,
        events: [
          PlanEvent(
            id: 'upgrade',
            type: 'upgrade',
            date: DateTime.utc(2026, 1, 15),
            amount: 2000,
            difference: 500,
          ),
        ],
      );
      final store = container.read(storeProvider.notifier);
      await store.save(subscription);
      await store.save(subscription.copy(note: 'metadata only'));
      final charges =
          container
              .read(storeProvider)
              .requireValue
              .charges
              .where((c) => c.subscriptionId == subscription.id)
              .toList()
            ..sort((a, b) => a.date.compareTo(b.date));
      expect(charges.map((c) => dateText(c.date)), [
        '2026.01.01',
        '2026.01.08',
        '2026.01.15',
        '2026.02.08',
        '2026.03.08',
      ]);
      expect(charges.map((c) => c.amount), [0, 1000, 500, 2000, 2000]);
      expect(charges.map((c) => c.id).toSet(), hasLength(5));
    },
  );
}
