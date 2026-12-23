import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const defaultSkills = <String, String>{
  'electrician': 'الیکٹریشن',
  'plumber': 'پلمبر',
  'ac': 'اے سی ٹیکنیشن',
  'carpenter': 'بڑھئی',
  'painter': 'پینٹر',
  'mason': 'راج مستری',
};

const englishSkills = <String, String>{
  'electrician': 'Electrician',
  'plumber': 'Plumber',
  'ac': 'AC Technician',
  'carpenter': 'Carpenter',
  'painter': 'Painter',
  'mason': 'Mason',
};

const timeSlots = ['آج ہی', 'کل صبح', 'شام میں'];

String skillName(String skill, [Map<String, String>? categories]) => (categories ?? defaultSkills)[skill] ?? skill;

// Backwards-compatible built-in list used by older callers/tests.
Map<String, String> get skills => defaultSkills;

String formatRate(int rate) {
  final digits = rate.toString();
  return digits.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
}

/// Accepts common Pakistani mobile/landline formats, or explicit international
/// numbers. Returns a +countrycode number suitable for tel/WhatsApp links.
String? normalizePhone(String input) {
  const urduDigits = '۰۱۲۳۴۵۶۷۸۹';
  const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
  var number = input.trim();
  for (var i = 0; i < 10; i++) {
    number = number.replaceAll(urduDigits[i], '$i');
    number = number.replaceAll(arabicDigits[i], '$i');
  }
  number = number.replaceAll(RegExp(r'[\s()\-]'), '');
  if (number.startsWith('00')) {
    number = '+${number.substring(2)}';
  } else if (RegExp(r'^0[1-9]\d{8,10}$').hasMatch(number)) {
    number = '+92${number.substring(1)}';
  } else if (RegExp(r'^92\d{9,10}$').hasMatch(number)) {
    number = '+$number';
  }
  return RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(number) ? number : null;
}

class Worker {
  const Worker({
    required this.id,
    required this.name,
    required this.skill,
    required this.city,
    required this.phone,
    required this.whatsapp,
    required this.rate,
    this.rating,
    this.demo = false,
  });

  final String id, name, skill, city, phone, whatsapp;
  final int rate;
  final double? rating;
  final bool demo;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'skill': skill,
        'city': city,
        'phone': phone,
        'whatsapp': whatsapp,
        'rate': rate,
        'rating': rating,
        'demo': demo,
      };

  factory Worker.fromJson(Map<String, dynamic> json) => Worker(
        id: json['id'] as String,
        name: json['name'] as String,
        skill: json['skill'] as String,
        city: json['city'] as String,
        phone: json['phone'] as String,
        whatsapp: json['whatsapp'] as String,
        rate: (json['rate'] as num).toInt(),
        rating: (json['rating'] as num?)?.toDouble(),
        demo: json['demo'] as bool? ?? false,
      );
}

// Fictional listings: no live numbers and no misleading verification badges.
const demoWorkers = [
  Worker(id: 'demo-1', name: 'محمد عدنان', skill: 'electrician', city: 'لاہور', phone: '', whatsapp: '', rate: 800, rating: 4.8, demo: true),
  Worker(id: 'demo-2', name: 'علی رضا', skill: 'plumber', city: 'کراچی', phone: '', whatsapp: '', rate: 1000, rating: 4.7, demo: true),
  Worker(id: 'demo-3', name: 'احمد خان', skill: 'ac', city: 'اسلام آباد', phone: '', whatsapp: '', rate: 1500, rating: 4.9, demo: true),
  Worker(id: 'demo-4', name: 'بلال احمد', skill: 'carpenter', city: 'فیصل آباد', phone: '', whatsapp: '', rate: 1200, rating: 4.6, demo: true),
  Worker(id: 'demo-5', name: 'حسن علی', skill: 'painter', city: 'راولپنڈی', phone: '', whatsapp: '', rate: 900, rating: 4.5, demo: true),
  Worker(id: 'demo-6', name: 'عثمان محمود', skill: 'mason', city: 'ملتان', phone: '', whatsapp: '', rate: 1000, rating: 4.7, demo: true),
];

enum BookingStatus {
  pending('زیرِ التوا', 'Pending'),
  completed('مکمل', 'Completed'),
  cancelled('منسوخ', 'Cancelled');

  const BookingStatus(this.urdu, this.english);
  final String urdu, english;
}

class Booking {
  const Booking({
    required this.id,
    required this.worker,
    required this.phone,
    required this.note,
    required this.slot,
    required this.createdAt,
    this.status = BookingStatus.pending,
    this.issue = '',
  });

  final String id, phone, note, slot, issue;
  final Worker worker;
  final DateTime createdAt;
  final BookingStatus status;

  Booking copyWith({BookingStatus? status, String? issue}) => Booking(
        id: id,
        worker: worker,
        phone: phone,
        note: note,
        slot: slot,
        createdAt: createdAt,
        status: status ?? this.status,
        issue: issue ?? this.issue,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'worker': worker.toJson(),
        'phone': phone,
        'note': note,
        'slot': slot,
        'createdAt': createdAt.toIso8601String(),
        'status': status.name,
        'issue': issue,
      };

  factory Booking.fromJson(Map<String, dynamic> json) => Booking(
        id: json['id'] as String,
        worker: Worker.fromJson(Map<String, dynamic>.from(json['worker'] as Map)),
        phone: json['phone'] as String,
        note: json['note'] as String,
        slot: json['slot'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        status: BookingStatus.values.firstWhere(
          (value) => value.name == json['status'],
          orElse: () => BookingStatus.pending,
        ),
        issue: json['issue'] as String? ?? '',
      );
}

class LocalStore extends ChangeNotifier {
  LocalStore(this._prefs) {
    _registered = _read('workers_v1', Worker.fromJson);
    _bookings = _read('bookings_v1', Booking.fromJson);
    _categories = _readCategories();
    _suspended = (_prefs.getStringList('suspended_workers_v1') ?? <String>[]).toSet();
  }

  final SharedPreferences _prefs;
  late List<Worker> _registered;
  late List<Booking> _bookings;
  late Map<String, String> _categories;
  late Set<String> _suspended;

  Map<String, String> get categories => Map.unmodifiable(_categories);
  List<Worker> get workers => List.unmodifiable([..._registered, ...demoWorkers].where((w) => !_suspended.contains(w.id)));
  List<Worker> get allWorkers => List.unmodifiable([..._registered, ...demoWorkers]);
  bool isSuspended(String id) => _suspended.contains(id);
  String get adminPin => _prefs.getString('admin_pin_v1') ?? '2468';
  Future<void> changeAdminPin(String pin) async { await _prefs.setString('admin_pin_v1', pin); notifyListeners(); }

  Map<String, String> _readCategories() {
    final raw = _prefs.getString('categories_v1');
    if (raw == null) return Map<String, String>.from(defaultSkills);
    try { return Map<String, String>.from(jsonDecode(raw) as Map); }
    catch (_) { return Map<String, String>.from(defaultSkills); }
  }

  Future<void> saveCategory(String key, String name) async {
    final next = Map<String, String>.from(_categories)..[key] = name;
    await _prefs.setString('categories_v1', jsonEncode(next));
    _categories = next; notifyListeners();
  }

  Future<void> removeCategory(String key) async {
    if ([..._registered, ...demoWorkers].any((w) => w.skill == key)) throw StateError('category-in-use');
    final next = Map<String, String>.from(_categories)..remove(key);
    await _prefs.setString('categories_v1', jsonEncode(next));
    _categories = next; notifyListeners();
  }

  Future<void> toggleWorker(String id) async {
    if (_suspended.contains(id)) { _suspended.remove(id); } else { _suspended.add(id); }
    await _prefs.setStringList('suspended_workers_v1', _suspended.toList()); notifyListeners();
  }

  Future<void> deleteWorker(String id) async {
    _registered.removeWhere((w) => w.id == id); _suspended.remove(id);
    await _write('workers_v1', _registered.map((w) => w.toJson()).toList());
    await _prefs.setStringList('suspended_workers_v1', _suspended.toList()); notifyListeners();
  }

  Future<void> updateWorker(Worker worker) async {
    final index = _registered.indexWhere((w) => w.id == worker.id);
    if (index < 0) return; _registered[index] = worker;
    await _write('workers_v1', _registered.map((w) => w.toJson()).toList()); notifyListeners();
  }
  List<Booking> get bookings => List.unmodifiable(_bookings);

  List<T> _read<T>(String key, T Function(Map<String, dynamic>) decode) {
    final raw = _prefs.getString(key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((item) => decode(Map<String, dynamic>.from(item as Map)))
          .toList();
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> _write(String key, List<Map<String, dynamic>> data) async {
    if (!await _prefs.setString(key, jsonEncode(data))) {
      throw StateError('Local save failed');
    }
  }

  Future<void> register(Worker worker) async {
    final next = [worker, ..._registered];
    await _write('workers_v1', next.map((item) => item.toJson()).toList());
    _registered = next;
    notifyListeners();
  }

  Future<void> book(Booking booking) async {
    final next = [booking, ..._bookings];
    await _write('bookings_v1', next.map((item) => item.toJson()).toList());
    _bookings = next;
    notifyListeners();
  }

  Future<void> update(Booking booking) async {
    final next = _bookings
        .map((item) => item.id == booking.id ? booking : item)
        .toList();
    await _write('bookings_v1', next.map((item) => item.toJson()).toList());
    _bookings = next;
    notifyListeners();
  }
}
