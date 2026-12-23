import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models.dart';
import 'palette.dart';

const phoneRequired = 'براہِ کرم اپنا فون نمبر درج کریں۔';
const phoneInvalid = 'درست فون نمبر درج کریں، مثلاً 03XXXXXXXXX۔';
const saveError = 'ریکارڈ محفوظ نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

void notify(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

String? validatePhone(String? value, {String emptyMessage = phoneRequired}) {
  if (value == null || value.trim().isEmpty) return emptyMessage;
  if (normalizePhone(value) == null) return phoneInvalid;
  return null;
}

IconData skillIcon(String skill) => switch (skill) {
      'electrician' => Icons.bolt_rounded,
      'plumber' => Icons.plumbing_rounded,
      'ac' => Icons.ac_unit_rounded,
      'carpenter' => Icons.handyman_rounded,
      'painter' => Icons.format_paint_rounded,
      'mason' => Icons.construction_rounded,
      _ => Icons.engineering_rounded,
    };

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.store});
  final LocalStore store;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _tab = 0;

  Future<void> _openAdmin(BuildContext context) async {
    final pin = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('ایڈمن لاگ اِن'), content: TextField(controller: pin, obscureText: true, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ایڈمن پن', hintText: 'ایڈمن پن درج کریں')), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('واپس')), FilledButton(onPressed: () => Navigator.pop(ctx, pin.text == widget.store.adminPin), child: const Text('داخل ہوں'))]));
    pin.dispose();
    if (ok == true && mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => AdminPage(store: widget.store)));
    else if (ok == false && mounted) notify(context, 'ایڈمن پن درست نہیں۔');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: deepGreen,
        foregroundColor: Colors.white,
        toolbarHeight: 74,
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFF207849),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(Icons.handyman_rounded, color: Color(0xFFFFC15A), size: 25),
            ),
            const SizedBox(width: 11),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('ہنر مند پاکستان', style: TextStyle(fontSize: 17, height: 1.5, fontWeight: FontWeight.w700)),
                  Text('HUNAR MAND PAKISTAN', textDirection: TextDirection.ltr, style: TextStyle(fontFamily: 'Roboto', fontSize: 9, color: Color(0xFFDAF0E1), letterSpacing: 1.05)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(tooltip: 'ایڈمن پینل', onPressed: () => _openAdmin(context), icon: const Icon(Icons.admin_panel_settings_rounded)),
          IconButton(
            tooltip: 'ایپ کے بارے میں',
            onPressed: () => showAboutDialog(
              context: context,
              applicationName: 'ہنر مند پاکستان',
              applicationVersion: '1.0.0',
              children: const [
                Text('یہ آف لائن نمونہ ہے۔ کارکن، بکنگ اور شکایات اسی آلے پر محفوظ ہوتی ہیں۔ کوئی ریکارڈ سرور یا کارکن کو نہیں بھیجا جاتا۔'),
              ],
            ),
            icon: const Icon(Icons.info_outline_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        top: false,
        child: IndexedStack(
          index: _tab,
          children: [
            HomePage(store: widget.store),
            RegisterPage(
              store: widget.store,
              onRegistered: () => setState(() => _tab = 0),
            ),
            OrdersPage(store: widget.store),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) {
          FocusScope.of(context).unfocus();
          setState(() => _tab = index);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded, color: deepGreen), label: 'صفحۂ اول'),
          NavigationDestination(icon: Icon(Icons.person_add_alt_outlined), selectedIcon: Icon(Icons.person_add_alt_1_rounded, color: deepGreen), label: 'کارکن رجسٹریشن'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long_rounded, color: deepGreen), label: 'آرڈرز'),
        ],
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.store});
  final LocalStore store;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _search = TextEditingController();
  String _skill = 'all';

  static const _cityAliases = {
    'لاہور': 'Lahore',
    'کراچی': 'Karachi',
    'اسلام آباد': 'Islamabad',
    'فیصل آباد': 'Faisalabad',
    'راولپنڈی': 'Rawalpindi',
    'ملتان': 'Multan',
  };

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Worker> _matching() {
    final query = _search.text.trim().toLowerCase();
    return widget.store.workers.where((worker) {
      if (_skill != 'all' && worker.skill != _skill) return false;
      final searchable = [
        worker.name,
        worker.city,
        _cityAliases[worker.city] ?? '',
        skillName(worker.skill, widget.store.categories),
        englishSkills[worker.skill] ?? '',
      ].join(' ').toLowerCase();
      return query.isEmpty || query.split(RegExp(r'\s+')).every(searchable.contains);
    }).toList();
  }

  Future<void> _hire(Worker worker) async {
    FocusScope.of(context).unfocus();
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) => HiringSheet(worker: worker, store: widget.store),
    );
    if (saved == true && mounted) {
      notify(context, 'بکنگ اس فون پر محفوظ ہو گئی۔');
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final workers = _matching();
          return ListView(
            key: const PageStorageKey('home-list'),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(bottom: 20),
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 21, 20, 22),
                decoration: const BoxDecoration(
                  color: deepGreen,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('اپنے شہر کا ہنر مند تلاش کریں', style: TextStyle(color: Colors.white, fontSize: 21, height: 1.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    const Text('نام، شہر یا کام کے ذریعے تلاش کریں۔', style: TextStyle(color: Color(0xFFD7EBDD), height: 1.7, fontSize: 13)),
                    const SizedBox(height: 18),
                    TextField(
                      key: const Key('worker-search'),
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'مثلاً لاہور یا الیکٹریشن',
                        prefixIcon: const Icon(Icons.search_rounded, color: deepGreen),
                        suffixIcon: _search.text.isEmpty ? null : IconButton(
                          tooltip: 'تلاش صاف کریں',
                          onPressed: () => setState(_search.clear),
                          icon: const Icon(Icons.close_rounded),
                        ),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text('کام کی قسم', style: Theme.of(context).textTheme.titleMedium),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    _filterChip('all', 'تمام', Icons.apps_rounded),
                    for (final item in widget.store.categories.entries)
                      _filterChip(item.key, item.value, skillIcon(item.key)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 15, 20, 9),
                child: Row(
                  children: [
                    Expanded(child: Text('دستیاب کارکن', style: Theme.of(context).textTheme.titleLarge)),
                    Text('${workers.length} نتائج', style: const TextStyle(color: mutedInk, fontSize: 12)),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text('نمونہ پروفائل فرضی ہیں۔ رجسٹر شدہ نمبرز کی تصدیق نہیں کی گئی۔', style: TextStyle(color: mutedInk, fontSize: 11, height: 1.8)),
              ),
              if (workers.isEmpty)
                EmptyPanel(
                  icon: Icons.search_off_rounded,
                  title: 'کوئی کارکن نہیں ملا',
                  message: 'تلاش کے الفاظ یا کام کی قسم تبدیل کریں۔',
                  action: OutlinedButton(
                    onPressed: () => setState(() {
                      _search.clear();
                      _skill = 'all';
                    }),
                    child: const Text('تمام کارکن دکھائیں'),
                  ),
                )
              else
                for (final worker in workers)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: WorkerCard(worker: worker, categories: widget.store.categories, onHire: () => _hire(worker)),
                  ),
            ],
          );
        },
      );

  Widget _filterChip(String id, String label, IconData icon) {
    final selected = _skill == id;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        key: Key('filter-$id'),
        label: Text(label),
        avatar: Icon(icon, size: 19, color: selected ? Colors.white : deepGreen),
        selected: selected,
        showCheckmark: false,
        selectedColor: deepGreen,
        backgroundColor: Colors.white,
        labelStyle: TextStyle(color: selected ? Colors.white : deepGreen, fontWeight: FontWeight.w700, height: 1.6),
        side: BorderSide(color: selected ? deepGreen : lineColor),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
        onSelected: (_) => setState(() => _skill = id),
      ),
    );
  }
}

class WorkerCard extends StatelessWidget {
  const WorkerCard({super.key, required this.worker, required this.categories, required this.onHire});
  final Worker worker;
  final Map<String, String> categories;
  final VoidCallback onHire;

  Future<void> _contact(BuildContext context, {required bool whatsapp}) async {
    if (worker.demo) {
      notify(context, 'یہ فرضی پروفائل ہے۔ رابطے کے لیے حقیقی نمبر والا کارکن رجسٹر کریں۔');
      return;
    }
    final number = normalizePhone(whatsapp ? worker.whatsapp : worker.phone);
    if (number == null) {
      notify(context, 'درست رابطہ نمبر موجود نہیں ہے۔');
      return;
    }
    final uri = whatsapp
        ? Uri.https('wa.me', '/${number.substring(1)}')
        : Uri(scheme: 'tel', path: number);
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && context.mounted) {
        notify(context, whatsapp ? 'واٹس ایپ یا براؤزر نہیں کھل سکا۔' : 'فون ڈائلر نہیں کھل سکا۔');
      }
    } catch (_) {
      if (context.mounted) notify(context, 'رابطہ کھولنے میں مسئلہ پیش آیا۔');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkillAvatar(skill: worker.skill),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(worker.name, style: Theme.of(context).textTheme.titleLarge),
                    Text(skillName(worker.skill, categories), style: const TextStyle(color: deepGreen, fontWeight: FontWeight.w700, height: 1.7)),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined, size: 15, color: mutedInk),
                        const SizedBox(width: 4),
                        Expanded(child: Text(worker.city, style: const TextStyle(color: mutedInk, fontSize: 12, height: 1.7))),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star_rounded, color: warmGold, size: 20),
                      const SizedBox(width: 3),
                      Text(worker.rating?.toStringAsFixed(1) ?? 'نیا', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                  if (worker.demo)
                    const Text('نمونہ', style: TextStyle(color: mutedInk, fontSize: 10, height: 1.7)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(color: lightSurface, borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                const Expanded(child: Text('وزٹ فیس', style: TextStyle(color: mutedInk, fontSize: 12))),
                Text('روپے ${formatRate(worker.rate)}', style: const TextStyle(color: deepGreen, fontSize: 17, fontWeight: FontWeight.w700, height: 1.7)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _contact(context, whatsapp: false),
                  icon: const Icon(Icons.call_outlined, size: 18),
                  label: const Text('کال کریں'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _contact(context, whatsapp: true),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                  label: const Text('واٹس ایپ'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: Key('hire-${worker.id}'),
              onPressed: onHire,
              icon: const Icon(Icons.calendar_month_outlined, size: 19),
              label: const Text('بک کریں'),
            ),
          ),
        ],
      ),
    );
  }
}

class HiringSheet extends StatefulWidget {
  const HiringSheet({super.key, required this.worker, required this.store});
  final Worker worker;
  final LocalStore store;

  @override
  State<HiringSheet> createState() => _HiringSheetState();
}

class _HiringSheetState extends State<HiringSheet> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _note = TextEditingController();
  String _slot = timeSlots.first;
  bool _saving = false;

  @override
  void dispose() {
    _phone.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final now = DateTime.now();
    final booking = Booking(
      id: 'b-${now.microsecondsSinceEpoch}',
      worker: widget.worker,
      phone: normalizePhone(_phone.text)!,
      note: _note.text.trim().isEmpty ? 'کال پر تفصیل' : _note.text.trim(),
      slot: _slot,
      createdAt: now,
    );
    try {
      await widget.store.book(booking);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        notify(context, saveError);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final worker = widget.worker;
    return PopScope(
      canPop: !_saving,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('بکنگ کی تفصیل', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: softGreen, borderRadius: BorderRadius.circular(15)),
                    child: Row(
                      children: [
                        SkillAvatar(skill: worker.skill),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(worker.name, style: Theme.of(context).textTheme.titleMedium),
                              Text('${skillName(worker.skill, widget.store.categories)} · ${worker.city}', style: const TextStyle(color: mutedInk, fontSize: 11, height: 1.8)),
                              Text('وزٹ فیس: روپے ${formatRate(worker.rate)}', style: const TextStyle(color: deepGreen, fontWeight: FontWeight.w700, height: 1.7)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const FieldLabel('آپ کا فون نمبر *'),
                  TextFormField(
                    key: const Key('booking-phone'),
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.left,
                    decoration: const InputDecoration(hintText: '03001234567', prefixIcon: Icon(Icons.phone_outlined), errorMaxLines: 3, counterText: ''),
                    validator: validatePhone,
                    maxLength: 22,
                  ),
                  const SizedBox(height: 13),
                  const FieldLabel('پتہ یا کام کی تفصیل (اختیاری)'),
                  TextFormField(
                    key: const Key('booking-note'),
                    controller: _note,
                    maxLines: 2,
                    maxLength: 300,
                    decoration: const InputDecoration(hintText: 'کال پر تفصیل', counterText: ''),
                  ),
                  const SizedBox(height: 14),
                  const FieldLabel('مطلوبہ وقت'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final slot in timeSlots)
                        ChoiceChip(
                          key: Key('slot-$slot'),
                          label: Text(slot),
                          selected: _slot == slot,
                          selectedColor: softGreen,
                          onSelected: _saving ? null : (_) => setState(() => _slot = slot),
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('یہ درخواست صرف اس فون پر محفوظ ہوگی؛ کارکن کو اطلاع نہیں بھیجی جائے گی۔', style: TextStyle(color: mutedInk, fontSize: 11, height: 1.8)),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const Key('confirm-booking'),
                      onPressed: _saving ? null : _submit,
                      child: Text(_saving ? 'محفوظ ہو رہی ہے…' : 'بکنگ کی تصدیق کریں'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, required this.store, required this.onRegistered});
  final LocalStore store;
  final VoidCallback onRegistered;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _city = TextEditingController();
  final _phone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _rate = TextEditingController();
  String? _skill;
  bool _saving = false;

  @override
  void dispose() {
    for (final controller in [_name, _city, _phone, _whatsapp, _rate]) {
      controller.dispose();
    }
    super.dispose();
  }

  int? _parseRate(String input) {
    var value = input.trim();
    const urdu = '۰۱۲۳۴۵۶۷۸۹';
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    for (var i = 0; i < 10; i++) {
      value = value.replaceAll(urdu[i], '$i').replaceAll(arabic[i], '$i');
    }
    return int.tryParse(value);
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final worker = Worker(
      id: 'w-${DateTime.now().microsecondsSinceEpoch}',
      name: _name.text.trim(),
      city: _city.text.trim(),
      skill: _skill!,
      phone: normalizePhone(_phone.text)!,
      whatsapp: normalizePhone(_whatsapp.text)!,
      rate: _parseRate(_rate.text)!,
    );
    try {
      await widget.store.register(worker);
      if (!mounted) return;
      _form.currentState!.reset();
      for (final controller in [_name, _city, _phone, _whatsapp, _rate]) {
        controller.clear();
      }
      setState(() {
        _skill = null;
        _saving = false;
      });
      notify(context, 'کارکن کا ریکارڈ محفوظ ہو گیا۔');
      widget.onRegistered();
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        notify(context, saveError);
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
        children: [
          Text('کارکن کی رجسٹریشن', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.7)),
          const SizedBox(height: 6),
          const Text('اپنا ہنر اور رابطہ نمبر درج کریں۔ ریکارڈ صرف اس فون میں رہے گا۔', style: TextStyle(color: mutedInk, height: 1.8)),
          const SizedBox(height: 18),
          SurfaceCard(
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FieldLabel('پورا نام *'),
                  TextFormField(
                    key: const Key('register-name'),
                    controller: _name,
                    maxLength: 60,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(hintText: 'اپنا نام درج کریں', counterText: '', errorMaxLines: 2),
                    validator: (value) => value == null || value.trim().isEmpty ? 'براہِ کرم نام درج کریں۔' : null,
                  ),
                  const SizedBox(height: 13),
                  const FieldLabel('ہنر / کام کی قسم *'),
                  DropdownButtonFormField<String>(
                    key: const Key('register-skill'),
                    isExpanded: true,
                    decoration: const InputDecoration(hintText: 'ہنر منتخب کریں', errorMaxLines: 2),
                    items: widget.store.categories.entries.map((skill) => DropdownMenuItem(
                      value: skill.key,
                      child: Text(skill.value),
                    )).toList(),
                    onChanged: _saving ? null : (value) => setState(() => _skill = value),
                    validator: (value) => value == null ? 'براہِ کرم ہنر منتخب کریں۔' : null,
                  ),
                  const SizedBox(height: 13),
                  const FieldLabel('شہر *'),
                  TextFormField(
                    key: const Key('register-city'),
                    controller: _city,
                    maxLength: 50,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(hintText: 'مثلاً کراچی', counterText: '', errorMaxLines: 2),
                    validator: (value) => value == null || value.trim().isEmpty ? 'براہِ کرم شہر درج کریں۔' : null,
                  ),
                  const SizedBox(height: 13),
                  const FieldLabel('فون نمبر *'),
                  TextFormField(
                    key: const Key('register-phone'),
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    maxLength: 22,
                    decoration: const InputDecoration(hintText: '03001234567', counterText: '', errorMaxLines: 3),
                    validator: validatePhone,
                  ),
                  const SizedBox(height: 13),
                  const FieldLabel('واٹس ایپ نمبر *'),
                  TextFormField(
                    key: const Key('register-whatsapp'),
                    controller: _whatsapp,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    maxLength: 22,
                    decoration: const InputDecoration(hintText: '+923001234567', counterText: '', errorMaxLines: 3),
                    validator: (value) => validatePhone(value, emptyMessage: 'براہِ کرم واٹس ایپ نمبر درج کریں۔'),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: _saving ? null : () => setState(() => _whatsapp.text = _phone.text),
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('فون نمبر ہی استعمال کریں'),
                    ),
                  ),
                  const SizedBox(height: 5),
                  const FieldLabel('وزٹ فیس (پاکستانی روپے) *'),
                  TextFormField(
                    key: const Key('register-rate'),
                    controller: _rate,
                    keyboardType: TextInputType.number,
                    textDirection: TextDirection.ltr,
                    maxLength: 7,
                    decoration: const InputDecoration(hintText: '1000', counterText: '', errorMaxLines: 2),
                    validator: (value) {
                      final rate = _parseRate(value ?? '');
                      return rate == null || rate <= 0 || rate > 9999999
                          ? 'صفر سے زیادہ درست رقم درج کریں۔'
                          : null;
                    },
                  ),
                  const SizedBox(height: 17),
                  const Text('صرف وہ نمبر درج کریں جو آپ کو استعمال کرنے کی اجازت ہے۔ اس نمبر کی OTP سے تصدیق نہیں ہوگی۔', style: TextStyle(color: mutedInk, fontSize: 11, height: 1.8)),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('register-submit'),
                      onPressed: _saving ? null : _submit,
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: Text(_saving ? 'محفوظ ہو رہا ہے…' : 'رجسٹریشن مکمل کریں'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
}

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key, required this.store});
  final LocalStore store;

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  final Set<String> _saving = {};

  Future<void> _update(Booking booking, {String? success}) async {
    if (_saving.contains(booking.id)) return;
    setState(() => _saving.add(booking.id));
    try {
      await widget.store.update(booking);
      if (mounted && success != null) notify(context, success);
    } catch (_) {
      if (mounted) notify(context, saveError);
    } finally {
      if (mounted) setState(() => _saving.remove(booking.id));
    }
  }

  Future<void> _report(Booking booking) async {
    final note = await showDialog<String>(
      context: context,
      builder: (context) => IssueDialog(initialNote: booking.issue),
    );
    if (!mounted || note == null) return;
    await _update(booking.copyWith(issue: note), success: 'شکایت اس فون پر محفوظ ہو گئی۔');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final bookings = widget.store.bookings;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
            children: [
              Text('میرے آرڈرز', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.7)),
              const SizedBox(height: 6),
              const Text('یہ بکنگز صرف اسی فون پر محفوظ ہیں۔', style: TextStyle(color: mutedInk, height: 1.7)),
              const SizedBox(height: 15),
              if (bookings.isEmpty)
                const EmptyPanel(
                  icon: Icons.receipt_long_outlined,
                  title: 'ابھی کوئی بکنگ نہیں ہے',
                  message: 'صفحۂ اول سے کارکن منتخب کرکے پہلی بکنگ کریں۔',
                )
              else
                for (final booking in bookings)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: OrderCard(
                      booking: booking,
                      categories: widget.store.categories,
                      disabled: _saving.contains(booking.id),
                      onReport: () => _report(booking),
                      onStatus: (status) => _update(booking.copyWith(status: status), success: 'آرڈر کی حالت محفوظ ہو گئی۔'),
                    ),
                  ),
            ],
          );
        },
      );
}

class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.booking,
    required this.categories,
    required this.disabled,
    required this.onReport,
    required this.onStatus,
  });
  final Booking booking;
  final Map<String, String> categories;
  final bool disabled;
  final VoidCallback onReport;
  final ValueChanged<BookingStatus> onStatus;

  @override
  Widget build(BuildContext context) {
    final status = booking.status;
    final statusBg = switch (status) {
      BookingStatus.pending => const Color(0xFFFFEDC9),
      BookingStatus.completed => softGreen,
      BookingStatus.cancelled => const Color(0xFFFBE4E2),
    };
    final statusColor = switch (status) {
      BookingStatus.pending => const Color(0xFF79500A),
      BookingStatus.completed => deepGreen,
      BookingStatus.cancelled => const Color(0xFF963B36),
    };
    final date = booking.createdAt.toLocal();
    final dateLabel = '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SkillAvatar(skill: booking.worker.skill),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(booking.worker.name, style: Theme.of(context).textTheme.titleMedium),
                    Text('${skillName(booking.worker.skill, categories)} · ${booking.worker.city}', style: const TextStyle(color: mutedInk, fontSize: 11, height: 1.8)),
                    if (booking.worker.demo)
                      const Text('نمونہ بکنگ', style: TextStyle(color: mutedInk, fontSize: 11)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(10)),
                child: Column(
                  children: [
                    Text(status.urdu, style: TextStyle(color: statusColor, fontWeight: FontWeight.w700, fontSize: 12, height: 1.6)),
                    Text(status.english, textDirection: TextDirection.ltr, style: TextStyle(color: statusColor, fontFamily: 'Roboto', fontSize: 10)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: lineColor),
          _detail(Icons.calendar_today_outlined, 'تاریخ', dateLabel),
          _detail(Icons.schedule_rounded, 'مطلوبہ وقت', booking.slot),
          _detail(Icons.call_outlined, 'فون نمبر', booking.phone),
          _detail(Icons.notes_rounded, 'کام کی تفصیل', booking.note),
          _detail(Icons.payments_outlined, 'وزٹ فیس', 'روپے ${formatRate(booking.worker.rate)}'),
          if (booking.issue.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.only(top: 10),
              decoration: BoxDecoration(color: const Color(0xFFFFF3DE), borderRadius: BorderRadius.circular(10)),
              child: Text('درج شکایت: ${booking.issue}', style: const TextStyle(color: Color(0xFF79500A), height: 1.8)),
            ),
          const SizedBox(height: 12),
          if (status == BookingStatus.pending)
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: disabled ? null : () => onStatus(BookingStatus.completed),
                    child: const Text('مکمل کریں'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: disabled ? null : () => onStatus(BookingStatus.cancelled),
                    child: const Text('منسوخ کریں'),
                  ),
                ),
              ],
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: disabled ? null : onReport,
              icon: const Icon(Icons.flag_outlined, size: 18),
              label: Text(booking.issue.isEmpty ? 'مسئلے کی رپورٹ' : 'شکایت میں تبدیلی'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detail(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(padding: const EdgeInsets.only(top: 4), child: Icon(icon, color: mutedInk, size: 17)),
            const SizedBox(width: 7),
            Text('$label: ', style: const TextStyle(color: mutedInk, fontSize: 12, height: 1.8)),
            Expanded(child: Text(value, style: const TextStyle(fontSize: 12, height: 1.8))),
          ],
        ),
      );
}

class IssueDialog extends StatefulWidget {
  const IssueDialog({super.key, required this.initialNote});
  final String initialNote;

  @override
  State<IssueDialog> createState() => _IssueDialogState();
}

class _IssueDialogState extends State<IssueDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _note;

  @override
  void initState() {
    super.initState();
    _note = TextEditingController(text: widget.initialNote);
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('مسئلے کی رپورٹ'),
        scrollable: true,
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('شکایت صرف اسی فون پر محفوظ ہوگی۔', style: TextStyle(color: mutedInk, height: 1.7, fontSize: 12)),
              const SizedBox(height: 10),
              TextFormField(
                key: const Key('issue-note'),
                controller: _note,
                maxLines: 3,
                maxLength: 300,
                decoration: const InputDecoration(hintText: 'مسئلے کی تفصیل', errorMaxLines: 2),
                validator: (value) => value == null || value.trim().isEmpty ? 'براہِ کرم مسئلہ درج کریں۔' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('واپس')),
          FilledButton(
            key: const Key('save-issue'),
            onPressed: () {
              if (_form.currentState!.validate()) Navigator.pop(context, _note.text.trim());
            },
            child: const Text('محفوظ کریں'),
          ),
        ],
      );
}

class AdminPage extends StatefulWidget {
  const AdminPage({super.key, required this.store});
  final LocalStore store;
  @override State<AdminPage> createState() => _AdminPageState();
}
class _AdminPageState extends State<AdminPage> {
  Future<void> _categoryDialog([String? key, String? oldName]) async {
    final name = TextEditingController(text: oldName ?? '');
    final id = TextEditingController(text: key ?? '');
    final result = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text(key == null ? 'نئی کیٹیگری' : 'کیٹیگری تبدیل کریں'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: name, decoration: const InputDecoration(labelText: 'کیٹیگری کا نام')), if (key == null) TextField(controller: id, decoration: const InputDecoration(labelText: 'منفرد شناخت (مثلاً welder)'), textDirection: TextDirection.ltr)]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('منسوخ')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('محفوظ کریں'))],
    ));
    if (result == true && name.text.trim().isNotEmpty) {
      final categoryKey = (key ?? id.text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_'));
      if (categoryKey.isNotEmpty) { await widget.store.saveCategory(categoryKey, name.text.trim()); if (mounted) notify(context, 'کیٹیگری محفوظ ہو گئی۔'); }
    }
    name.dispose(); id.dispose();
  }
  Future<void> _removeCategory(String key) async {
    try { await widget.store.removeCategory(key); }
    catch (_) { if (mounted) notify(context, 'اس کیٹیگری میں کارکن موجود ہیں، پہلے ان کا ہنر تبدیل کریں۔'); }
  }
  Future<void> _changePin() async {
    final controller = TextEditingController();
    final result = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('ایڈمن پن تبدیل کریں'), content: TextField(controller: controller, keyboardType: TextInputType.number, obscureText: true, decoration: const InputDecoration(labelText: 'نیا پن (کم از کم 4 ہندسے)')), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('منسوخ')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('محفوظ کریں'))]));
    if (result == true && RegExp(r'^\d{4,8}$').hasMatch(controller.text)) { await widget.store.changeAdminPin(controller.text); if (mounted) notify(context, 'ایڈمن پن تبدیل ہو گیا۔'); } else if (result == true && mounted) { notify(context, 'پن 4 سے 8 ہندسوں کا ہونا چاہیے۔'); }
    controller.dispose();
  }

  Future<void> _editWorker(Worker worker) async {
    final name = TextEditingController(text: worker.name), city = TextEditingController(text: worker.city), rate = TextEditingController(text: worker.rate.toString()), phone = TextEditingController(text: worker.phone), whatsapp = TextEditingController(text: worker.whatsapp);
    final result = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('کارکن کی معلومات تبدیل کریں'), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: name, decoration: const InputDecoration(labelText: 'نام')), TextField(controller: city, decoration: const InputDecoration(labelText: 'شہر')), TextField(controller: rate, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'وزٹ فیس')), TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'فون نمبر')), TextField(controller: whatsapp, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'واٹس ایپ نمبر'))])), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('واپس')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('محفوظ کریں'))]));
    if (result == true && name.text.trim().isNotEmpty && city.text.trim().isNotEmpty && (int.tryParse(rate.text) ?? 0) > 0) { await widget.store.updateWorker(Worker(id: worker.id, name: name.text.trim(), city: city.text.trim(), skill: worker.skill, phone: normalizePhone(phone.text) ?? worker.phone, whatsapp: normalizePhone(whatsapp.text) ?? worker.whatsapp, rate: int.parse(rate.text))); if (mounted) notify(context, 'کارکن کی معلومات تبدیل ہو گئیں۔'); }
    [name, city, rate, phone, whatsapp].forEach((c) => c.dispose());
  }

  Future<void> _workerAction(Worker worker) async {
    showModalBottomSheet(context: context, builder: (ctx) => SafeArea(child: Wrap(children: [if (!worker.demo) ListTile(leading: const Icon(Icons.edit_outlined), title: const Text('معلومات تبدیل کریں'), onTap: () { Navigator.pop(ctx); _editWorker(worker); }), ListTile(leading: Icon(widget.store.isSuspended(worker.id) ? Icons.check_circle : Icons.pause_circle), title: Text(widget.store.isSuspended(worker.id) ? 'دوبارہ فعال کریں' : 'معطل کریں'), onTap: () async { Navigator.pop(ctx); await widget.store.toggleWorker(worker.id); }), if (!worker.demo) ListTile(leading: const Icon(Icons.delete_outline, color: Colors.red), title: const Text('مستقل ڈیلیٹ کریں'), onTap: () async { Navigator.pop(ctx); await widget.store.deleteWorker(worker.id); })])));
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ایڈمن پینل'), backgroundColor: deepGreen, foregroundColor: Colors.white),
    body: ListenableBuilder(listenable: widget.store, builder: (context, _) => ListView(padding: const EdgeInsets.all(16), children: [
      Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(gradient: const LinearGradient(colors: [deepGreen, Color(0xFF168052)]), borderRadius: BorderRadius.circular(18)), child: Row(children: [const Icon(Icons.admin_panel_settings, color: Colors.white, size: 34), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('انتظامی کنٹرول', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)), Text('${widget.store.allWorkers.length} کارکن • ${widget.store.categories.length} کیٹیگریز', style: const TextStyle(color: Color(0xFFDDF2E5), fontSize: 12))]))])),
      const SizedBox(height: 18), Row(children: [Expanded(child: Text('کام کی کیٹیگریز', style: Theme.of(context).textTheme.titleLarge)), IconButton.filled(onPressed: _categoryDialog, icon: const Icon(Icons.add))]),
      ...widget.store.categories.entries.map((entry) => Card(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13), side: const BorderSide(color: lineColor)), child: ListTile(leading: CircleAvatar(backgroundColor: softGreen, child: Icon(skillIcon(entry.key), color: deepGreen)), title: Text(entry.value, style: const TextStyle(fontSize: 14)), subtitle: Text(entry.key, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 10)), trailing: Wrap(children: [IconButton(onPressed: () => _categoryDialog(entry.key, entry.value), icon: const Icon(Icons.edit_outlined)), IconButton(onPressed: () => _removeCategory(entry.key), icon: const Icon(Icons.delete_outline, color: Colors.red))])))),
      const SizedBox(height: 14), Card(color: Colors.white, elevation: 0, child: ListTile(leading: const Icon(Icons.lock_reset, color: deepGreen), title: const Text('ایڈمن پن تبدیل کریں'), trailing: const Icon(Icons.chevron_left), onTap: _changePin)),
      const SizedBox(height: 18), Row(children: [Expanded(child: Text('کارکنوں کا انتظام', style: Theme.of(context).textTheme.titleLarge)), FilledButton.tonalIcon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RegisterPage(store: widget.store, onRegistered: () => Navigator.pop(context)))), icon: const Icon(Icons.person_add_alt_1, size: 18), label: const Text('نیا کارکن'))]), const SizedBox(height: 8),
      ...widget.store.allWorkers.map((worker) => Card(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13), side: const BorderSide(color: lineColor)), child: ListTile(leading: SkillAvatar(skill: worker.skill), title: Text(worker.name, style: const TextStyle(fontSize: 14)), subtitle: Text('${skillName(worker.skill, widget.store.categories)} • ${worker.city} • ${worker.demo ? 'نمونہ' : 'رجسٹرڈ'}', style: const TextStyle(fontSize: 11)), trailing: IconButton(onPressed: () => _workerAction(worker), icon: Icon(widget.store.isSuspended(worker.id) ? Icons.pause_circle_filled : Icons.more_vert, color: widget.store.isSuspended(worker.id) ? Colors.orange : deepGreen))))),
      const SizedBox(height: 18), const Text('نوٹ: یہ ورژن مقامی ڈیٹا استعمال کرتا ہے۔ ابتدائی ایڈمن پن 2468 ہے؛ عوامی طور پر جاری کرنے سے پہلے سرور پر محفوظ ایڈمن لاگ اِن لازمی بنائیں۔', style: TextStyle(color: mutedInk, fontSize: 11, height: 1.7)),
    ])),
  );
}

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: lineColor),
          borderRadius: BorderRadius.circular(19),
          boxShadow: const [BoxShadow(color: Color(0x071B4430), blurRadius: 10, offset: Offset(0, 3))],
        ),
        child: child,
      );
}

class SkillAvatar extends StatelessWidget {
  const SkillAvatar({super.key, required this.skill});
  final String skill;

  @override
  Widget build(BuildContext context) => Container(
        width: 54,
        height: 54,
        decoration: BoxDecoration(color: softGreen, borderRadius: BorderRadius.circular(15)),
        child: Icon(skillIcon(skill), color: deepGreen, size: 28),
      );
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, height: 1.7)),
      );
}

class EmptyPanel extends StatelessWidget {
  const EmptyPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });
  final IconData icon;
  final String title, message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(12),
        child: SurfaceCard(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
            child: Column(
              children: [
                Container(
                  width: 65,
                  height: 65,
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: softGreen),
                  child: Icon(icon, size: 32, color: deepGreen),
                ),
                const SizedBox(height: 14),
                Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(message, textAlign: TextAlign.center, style: const TextStyle(color: mutedInk, height: 1.8)),
                if (action != null) ...[const SizedBox(height: 16), action!],
              ],
            ),
          ),
        ),
      );
}
