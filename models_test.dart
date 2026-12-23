import 'package:flutter_test/flutter_test.dart';
import 'package:hunar_mand_pakistan/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Pakistani and international phone formats normalize safely', () {
    expect(normalizePhone('0300-1234567'), '+923001234567');
    expect(normalizePhone('۰۰۹۲ ۳۰۰ ۱۲۳۴۵۶۷'), '+923001234567');
    expect(normalizePhone('+92 (300) 1234567'), '+923001234567');
    expect(normalizePhone('300'), isNull);
    expect(normalizePhone('javascript:alert(1)'), isNull);
    expect(formatRate(12500), '12,500');
  });

  test('registered workers and bookings survive a new LocalStore', () async {
    final prefs = await SharedPreferences.getInstance();
    final store = LocalStore(prefs);
    const worker = Worker(
      id: 'w-test',
      name: 'امتحانی کارکن',
      skill: 'electrician',
      city: 'لاہور',
      phone: '+923001234567',
      whatsapp: '+923001234567',
      rate: 750,
    );
    await store.register(worker);
    final booking = Booking(
      id: 'b-test',
      worker: worker,
      phone: '+923001234567',
      note: 'کال پر تفصیل',
      slot: 'آج ہی',
      createdAt: DateTime(2026),
    );
    await store.book(booking);
    await store.update(booking.copyWith(
      status: BookingStatus.completed,
      issue: 'تفصیل',
    ));
    final reopened = LocalStore(prefs);
    expect(reopened.workers.first.name, worker.name);
    expect(reopened.workers.first.rating, isNull);
    expect(reopened.bookings.single.note, 'کال پر تفصیل');
    expect(reopened.bookings.single.status, BookingStatus.completed);
    expect(reopened.bookings.single.issue, 'تفصیل');
    store.dispose();
    reopened.dispose();
  });
}
