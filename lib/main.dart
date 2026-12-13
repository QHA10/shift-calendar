import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';

String keyOf(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class ShiftType {
  String id, name;
  int color;
  double hours;
  ShiftType(this.id, this.name, this.color, this.hours);
  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'color': color, 'hours': hours};
  factory ShiftType.fromJson(Map j) => ShiftType(
      j['id'], j['name'], j['color'], (j['hours'] as num).toDouble());
}

class Store extends ChangeNotifier {
  String start = keyOf(DateTime.now());
  double std = 8;
  List<ShiftType> types = [
    ShiftType('m', 'صباحي', 0xFF2563EB, 12),
    ShiftType('n', 'ليلي', 0xFF7C3AED, 12),
    ShiftType('o', 'إجازة', 0xFF16A34A, 0),
  ];
  List<String> pattern = [
    ...List.filled(7, 'm'),
    ...List.filled(4, 'o'),
    ...List.filled(7, 'n'),
    ...List.filled(3, 'o'),
  ];
  bool seventh = true;
  double ramStd = 6;
  Map<String, Map<String, dynamic>> over = {};

  ShiftType type(String id) =>
      types.firstWhere((t) => t.id == id, orElse: () => types.first);

  int _days(String s) {
    final p = s.split('-').map(int.parse).toList();
    return DateTime.utc(p[0], p[1], p[2]).difference(DateTime.utc(1970)).inDays;
  }

  String? shiftOf(DateTime d) {
    final k = keyOf(d);
    final o = over[k]?['shift'];
    if (o != null) return o;
    if (pattern.isEmpty) return null;
    final diff = _days(k) - _days(start);
    return pattern[((diff % pattern.length) + pattern.length) % pattern.length];
  }

  static const official = <int, List<String>>{
    2027: [
      '2027-01-10', '2027-02-21', '2027-02-22', '2027-03-09', '2027-03-10',
      '2027-03-11', '2027-03-12', '2027-03-14', '2027-05-15', '2027-05-16',
      '2027-05-17', '2027-05-18', '2027-05-19', '2027-08-22', '2027-09-22',
      '2027-11-21',
    ],
  };

  DateTime _add(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

  bool _h(DateTime d, int m, int day) {
    final h = HijriCalendar.fromDate(d);
    return h.hMonth == m && h.hDay == day;
  }

  bool autoHol(DateTime d) {
    final list = official[d.year];
    if (list != null) return list.contains(keyOf(d));
    if (d.month == 2 && d.day == 22) return true;
    if (d.month == 9 && d.day == 23) return true;
    for (var j = 1; j <= 4; j++) {
      if (_h(_add(d, -j), 9, 29)) return true; // Eid al-Fitr: 4 days
    }
    for (var j = 0; j <= 3; j++) {
      if (_h(_add(d, -j), 12, 9)) return true; // Eid al-Adha: from Arafat
    }
    return false;
  }

  bool isHol(DateTime d) {
    final o = over[keyOf(d)]?['hol'];
    return o is bool ? o : autoHol(d);
  }

  bool isRamadan(DateTime d) => HijriCalendar.fromDate(d).hMonth == 9;

  double hoursOf(DateTime d) {
    final id = shiftOf(d);
    return id == null ? 0.0 : type(id).hours;
  }

  double overtime(DateTime d) {
    final h = hoursOf(d);
    final extra = (over[keyOf(d)]?['extra'] ?? 0).toDouble();
    if (h <= 0) return extra;
    if (isHol(d)) return h + extra;
    if (seventh) {
      var all = true;
      for (var i = 1; i <= 6; i++) {
        if (hoursOf(_add(d, -i)) <= 0) {
          all = false;
          break;
        }
      }
      if (all) return h + extra;
    }
    final base = isRamadan(d) ? ramStd : std;
    return (h > base ? h - base : 0.0) + extra;
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('data');
    if (raw == null) return;
    try {
      final j = jsonDecode(raw);
      start = j['start'];
      std = (j['std'] as num).toDouble();
      seventh = j['seventh'] ?? true;
      ramStd = ((j['ramStd'] ?? 6) as num).toDouble();
      types = (j['types'] as List).map((e) => ShiftType.fromJson(e)).toList();
      pattern = List<String>.from(j['pattern']);
      over = (j['over'] as Map).map(
          (k, v) => MapEntry(k as String, Map<String, dynamic>.from(v)));
    } catch (_) {}
    notifyListeners();
  }

  Future<void> save() async {
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'data',
        jsonEncode({
          'start': start,
          'std': std,
          'types': types.map((t) => t.toJson()).toList(),
          'pattern': pattern,
          'seventh': seventh,
          'ramStd': ramStd,
          'over': over,
        }));
  }
}

final store = Store()..load();

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'تقويم الورديات',
        theme: ThemeData(colorSchemeSeed: Colors.blue, useMaterial3: true),
        darkTheme: ThemeData(
            colorSchemeSeed: Colors.blue,
            brightness: Brightness.dark,
            useMaterial3: true),
        builder: (c, w) =>
            Directionality(textDirection: TextDirection.rtl, child: w!),
        home: const Home(),
      );
}

const months = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
];
const wds = ['س', 'ح', 'ن', 'ث', 'ر', 'خ', 'ج'];

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  DateTime cur = DateTime(DateTime.now().year, DateTime.now().month);

  void _day(DateTime d) {
    final k = keyOf(d);
    var hol = store.isHol(d);
    final extra = TextEditingController(
        text: '${store.over[k]?['extra'] ?? 0}');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, MediaQuery.of(c).viewInsets.bottom + 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(k, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: store.types
                  .map((t) => ActionChip(
                        label: Text(t.name),
                        backgroundColor:
                            store.shiftOf(d) == t.id ? Color(t.color) : null,
                        onPressed: () {
                          store.over[k] = {...?store.over[k], 'shift': t.id};
                          store.save();
                          Navigator.pop(c);
                        },
                      ))
                  .toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: extra,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: 'ساعات إضافية يدوية'),
            ),
            const SizedBox(height: 12),
            StatefulBuilder(
                builder: (c2, set) => CheckboxListTile(
                      title: const Text('إجازة رسمية (كل الساعات إضافي)'),
                      value: hol,
                      onChanged: (v) => set(() => hol = v ?? false),
                    )),
            Row(children: [
              FilledButton(
                  onPressed: () {
                    final Map<String, dynamic> ov = {
                      ...?store.over[k],
                      'extra': double.tryParse(extra.text) ?? 0
                    };
                    if (hol != store.autoHol(d)) {
                      ov['hol'] = hol;
                    } else {
                      ov.remove('hol');
                    }
                    store.over[k] = ov;
                    store.save();
                    Navigator.pop(c);
                  },
                  child: const Text('حفظ')),
              const SizedBox(width: 8),
              OutlinedButton(
                  onPressed: () {
                    store.over.remove(k);
                    store.save();
                    Navigator.pop(c);
                  },
                  child: const Text('إرجاع للأصل')),
            ]),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final n = DateTime(cur.year, cur.month + 1, 0).day;
        final off = (cur.weekday + 1) % 7;
        double total = 0;
        final counts = <String, int>{};
        final cells = <Widget>[];
        for (var i = 0; i < off; i++) {
          cells.add(const SizedBox());
        }
        for (var d = 1; d <= n; d++) {
          final date = DateTime(cur.year, cur.month, d);
          final id = store.shiftOf(date);
          final ot = store.overtime(date);
          total += ot;
          if (id != null) counts[id] = (counts[id] ?? 0) + 1;
          final isToday = keyOf(date) == keyOf(DateTime.now());
          cells.add(InkWell(
            onTap: () => _day(date),
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(
                    color: isToday
                        ? Theme.of(context).colorScheme.primary
                        : Colors.grey.withOpacity(.3),
                    width: isToday ? 2 : 1),
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.all(3),
              child: Column(children: [
                Text('$d',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                if (id != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                        color: Color(store.type(id).color),
                        borderRadius: BorderRadius.circular(6)),
                    child: Text(store.type(id).name,
                        style:
                            const TextStyle(fontSize: 10, color: Colors.white),
                        overflow: TextOverflow.clip,
                        maxLines: 1),
                  ),
                if (store.isHol(date))
                  const Text('رسمية',
                      style: TextStyle(fontSize: 10, color: Colors.orange)),
                if (ot > 0)
                  Text('+$ot',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary)),
              ]),
            ),
          ));
        }
        return Scaffold(
          appBar: AppBar(
            title: const Text('تقويم الورديات'),
            actions: [
              IconButton(
                icon: const Icon(Icons.settings),
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const SettingsPage())),
              ),
            ],
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(children: [
                Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                          icon: const Icon(Icons.chevron_right),
                          onPressed: () => setState(() =>
                              cur = DateTime(cur.year, cur.month - 1))),
                      Text('${months[cur.month - 1]} ${cur.year}',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      IconButton(
                          icon: const Icon(Icons.chevron_left),
                          onPressed: () => setState(() =>
                              cur = DateTime(cur.year, cur.month + 1))),
                    ]),
                Row(
                    children: wds
                        .map((w) => Expanded(
                            child: Center(
                                child: Text(w,
                                    style: const TextStyle(
                                        color: Colors.grey, fontSize: 12)))))
                        .toList()),
                const SizedBox(height: 4),
                Expanded(
                  child: GridView.count(
                    crossAxisCount: 7,
                    mainAxisSpacing: 4,
                    crossAxisSpacing: 4,
                    childAspectRatio: .75,
                    children: cells,
                  ),
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('العمل الإضافي هذا الشهر',
                              style: TextStyle(color: Colors.grey)),
                          Text('$total ساعة',
                              style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      Theme.of(context).colorScheme.primary)),
                          Wrap(
                              spacing: 12,
                              children: store.types
                                  .map((t) => Text(
                                      '${t.name}: ${counts[t.id] ?? 0}',
                                      style: TextStyle(
                                          color: Color(t.color),
                                          fontSize: 12)))
                                  .toList()),
                        ]),
                  ),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final std = TextEditingController(text: '${store.std}');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          ListTile(
            title: const Text('بداية دورة الورديات'),
            subtitle: Text(store.start),
            trailing: const Icon(Icons.calendar_today),
            onTap: () async {
              final p = store.start.split('-').map(int.parse).toList();
              final d = await showDatePicker(
                  context: context,
                  initialDate: DateTime(p[0], p[1], p[2]),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100));
              if (d != null) {
                store.start = keyOf(d);
                await store.save();
                setState(() {});
              }
            },
          ),
          TextField(
            controller: std,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
                labelText: 'ساعات الدوام الرسمي اليومي'),
            onChanged: (v) {
              store.std = double.tryParse(v) ?? store.std;
              store.save();
            },
          ),
          const SizedBox(height: 16),
          SwitchListTile(
              title: const Text('اليوم السابع على التوالي: كل ساعاته إضافي'),
              value: store.seventh,
              onChanged: (v) {
                store.seventh = v;
                store.save();
                setState(() {});
              }),
          TextFormField(
              initialValue: '${store.ramStd}',
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                  labelText: 'ساعات الدوام الرسمي في رمضان'),
              onChanged: (v) {
                store.ramStd = double.tryParse(v) ?? store.ramStd;
                store.save();
              }),
          const SizedBox(height: 16),
          const Text('أنواع الورديات (الاسم والساعات)'),
          ...store.types.map((t) => Row(children: [
                Container(
                    width: 16,
                    height: 16,
                    margin: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                        color: Color(t.color), shape: BoxShape.circle)),
                Expanded(
                    child: TextFormField(
                        initialValue: t.name,
                        onChanged: (v) {
                          t.name = v;
                          store.save();
                        })),
                const SizedBox(width: 8),
                SizedBox(
                    width: 70,
                    child: TextFormField(
                        initialValue: '${t.hours}',
                        keyboardType: TextInputType.number,
                        onChanged: (v) {
                          t.hours = double.tryParse(v) ?? t.hours;
                          store.save();
                        })),
              ])),
          const SizedBox(height: 16),
          const Text('نمط الدورة (اضغط لإضافة يوم)'),
          Wrap(
              spacing: 8,
              children: store.types
                  .map((t) => ActionChip(
                        label: Text('+ ${t.name}'),
                        onPressed: () {
                          store.pattern.add(t.id);
                          store.save();
                          setState(() {});
                        },
                      ))
                  .toList()),
          const SizedBox(height: 8),
          Wrap(
              spacing: 4,
              children: [
            for (var i = 0; i < store.pattern.length; i++)
              Chip(
                  label: Text('${i + 1}. ${store.type(store.pattern[i]).name}',
                      style: const TextStyle(color: Colors.white)),
                  backgroundColor: Color(store.type(store.pattern[i]).color))
          ]),
          TextButton(
              onPressed: () {
                if (store.pattern.isNotEmpty) store.pattern.removeLast();
                store.save();
                setState(() {});
              },
              child: const Text('حذف آخر يوم')),
        ]),
      ),
    );
  }
}
