import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hunar_mand_pakistan/main.dart';
import 'package:hunar_mand_pakistan/models.dart';
import 'package:hunar_mand_pakistan/screens.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('search and skill filter show a clear empty state', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = LocalStore(await SharedPreferences.getInstance());
    tester.view.physicalSize = const Size(450, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(HunarMandApp(store: store));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('worker-search')), 'no-such-worker');
    await tester.pumpAndSettle();
    expect(find.text('کوئی کارکن نہیں ملا'), findsOneWidget);
    await tester.ensureVisible(find.text('تمام کارکن دکھائیں'));
    await tester.tap(find.text('تمام کارکن دکھائیں'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter-electrician')));
    await tester.pumpAndSettle();
    expect(find.text('1 نتائج'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    store.dispose();
  });

  testWidgets('phone required; valid booking persists without premature close', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = LocalStore(await SharedPreferences.getInstance());
    tester.view.physicalSize = const Size(450, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(HunarMandApp(store: store));
    await tester.pumpAndSettle();
    final hire = find.byKey(const Key('hire-demo-1'));
    await tester.ensureVisible(hire);
    await tester.tap(hire);
    await tester.pumpAndSettle();

    final confirm = find.byKey(const Key('confirm-booking'));
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.text(phoneRequired), findsOneWidget);
    expect(find.byType(HiringSheet), findsOneWidget);
    expect(store.bookings, isEmpty);

    await tester.ensureVisible(find.byKey(const Key('booking-phone')));
    await tester.enterText(find.byKey(const Key('booking-phone')), '03001234567');
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.byType(HiringSheet), findsNothing);
    expect(store.bookings.single.phone, '+923001234567');
    expect(store.bookings.single.note, 'کال پر تفصیل');
    expect(store.bookings.single.status, BookingStatus.pending);
    await tester.pumpWidget(const SizedBox.shrink());
    store.dispose();
  });
}
