import 'dart:io';

import 'package:csv/csv.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../data/models/service_log.dart';
import '../../state/service_provider.dart';

enum StatusFilter { all, ok, soon, overdue }

class CalendarScreen extends StatefulWidget {
  final DateTime? initialDay;

  const CalendarScreen({
    super.key,
    this.initialDay,
  });

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _focused;
  late DateTime _selected;

  @override
  void initState() {
    super.initState();

    final d = widget.initialDay ?? DateTime.now();
    final day = DateTime(d.year, d.month, d.day);

    _focused = day;
    _selected = day;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final eventsMap = context.read<ServiceProvider>().calendarEvents;
      final events = _eventsForDay(eventsMap, day);
      if (events.isNotEmpty) {
        _openDayEvents(context, day, events);
      }
    });
  }

  // Filters
  final Set<String> _selectedCategories = {
    'fluids',
    'filters',
    'diesel',
    'tires',
    'safety',
    'electrical',
    'parts',
    'other',
  };
  StatusFilter _statusFilter = StatusFilter.all;
  String _query = '';
  bool _showLegend = true;

  // Category colors
  Color _catColor(String c) {
    switch (c) {
      case 'fluids':
        return Colors.blue;
      case 'filters':
        return Colors.green;
      case 'diesel':
        return Colors.deepOrange;
      case 'tires':
        return Colors.purple;
      case 'safety':
        return Colors.red;
      case 'electrical':
        return Colors.teal;
      case 'parts':
        return Colors.brown;
      default:
        return Colors.grey;
    }
  }

  String _catName(String c) => switch (c) {
        'fluids' => 'ของเหลว',
        'filters' => 'กรอง',
        'diesel' => 'ดีเซล/DPF/EGR',
        'tires' => 'ยาง/ล้อ',
        'safety' => 'ช่วงล่าง/เบรก',
        'electrical' => 'ไฟฟ้า',
        'parts' => 'อะไหล่',
        _ => 'อื่น ๆ',
      };

  String _statusName(StatusFilter s) => switch (s) {
        StatusFilter.all => 'ทั้งหมด',
        StatusFilter.ok => 'OK',
        StatusFilter.soon => 'ใกล้ถึง',
        StatusFilter.overdue => 'เกินกำหนด',
      };

  // Map status values to filter
  StatusFilter _logStatus(ServiceLog log) {
    final s = (log.status ?? 'ok').toString().toLowerCase().trim();

    if (s.contains('overdue') ||
        s == 'over' ||
        s == 'late' ||
        s == 'เกินกำหนด' ||
        s == 'เลยกำหนด' ||
        s == '2') {
      return StatusFilter.overdue;
    }
    if (s.contains('soon') ||
        s == 'near' ||
        s == 'ใกล้ถึง' ||
        s == 'ใกล้ครบ' ||
        s == '1') {
      return StatusFilter.soon;
    }
    return StatusFilter.ok;
  }

  bool _matchFilters(ServiceLog log) {
    final cat = (log.category ?? 'other').toString();
    if (!_selectedCategories.contains(cat)) return false;

    if (_statusFilter != StatusFilter.all) {
      if (_logStatus(log) != _statusFilter) return false;
    }

    if (_query.trim().isNotEmpty) {
      final q = _query.trim().toLowerCase();
      final title = (log.title ?? '').toLowerCase();
      final shop = (log.shopName ?? '').toLowerCase();
      if (!title.contains(q) && !shop.contains(q)) return false;
    }

    return true;
  }

  DateTime _dayKey(DateTime d) => DateTime(d.year, d.month, d.day);

  List<ServiceLog> _eventsForDay(
    Map<DateTime, List<ServiceLog>> eventsMap,
    DateTime day,
  ) {
    final list = eventsMap[_dayKey(day)] ?? [];
    return list.where(_matchFilters).toList();
  }

  Future<void> _exportMonthCSV(
    BuildContext context,
    List<ServiceLog> Function(DateTime day) eventsForDay,
  ) async {
    final rows = <List<String>>[
      ['วันที่', 'รายการ', 'หมวด', 'สถานะ', 'ร้าน', 'เลขไมล์'],
    ];

    for (final d in _daysInMonth(_focused)) {
      for (final e in eventsForDay(d)) {
        rows.add([
          '${d.day}/${d.month}/${d.year}',
          e.title ?? '',
          (e.category ?? 'other').toString(),
          (e.status ?? 'ok').toString(),
          e.shopName ?? '',
          e.odo.toString(),
        ]);
      }
    }

    if (rows.length == 1) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ไม่มีข้อมูลในเดือนนี้')),
      );
      return;
    }

    final csv = const ListToCsvConverter().convert(rows);
    final dir = await getApplicationDocumentsDirectory();
    final file = File(
      '${dir.path}/maintenance_${_focused.year}_${_focused.month.toString().padLeft(2, '0')}.csv',
    );
    await file.writeAsString(csv);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Export แล้ว: ${file.path}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<ServiceProvider>();
    final eventsMap = sp.calendarEvents;

    List<ServiceLog> eventsForDay(DateTime day) =>
        _eventsForDay(eventsMap, day);

    // Monthly summary (after filters)
    final monthDays = _daysInMonth(_focused);
    int monthCount = 0;
    for (final d in monthDays) {
      monthCount += eventsForDay(d).length;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('ปฏิทินการบำรุงรักษา'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: 'Export เดือนนี้ (CSV)',
            onPressed: () => _exportMonthCSV(context, eventsForDay),
          ),
          IconButton(
            tooltip: _showLegend ? 'ซ่อน Legend' : 'แสดง Legend',
            icon: Icon(_showLegend ? Icons.visibility_off : Icons.visibility),
            onPressed: () => setState(() => _showLegend = !_showLegend),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search + Status filter
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'ค้นหา: ชื่อรายการ / ร้าน',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<StatusFilter>(
                        value: _statusFilter,
                        decoration: const InputDecoration(
                          labelText: 'สถานะ',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: StatusFilter.values
                            .map((s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(_statusName(s)),
                                ))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _statusFilter = v ?? StatusFilter.all),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Chip(
                      label: Text('เดือนนี้: $monthCount งาน'),
                      avatar: const Icon(Icons.event_note, size: 18),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _query = '';
                          _statusFilter = StatusFilter.all;
                          _selectedCategories
                            ..clear()
                            ..addAll({
                              'fluids',
                              'filters',
                              'diesel',
                              'tires',
                              'safety',
                              'electrical',
                              'other',
                            });
                        });
                      },
                      child: const Text('รีเซ็ต'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Preset filters
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        setState(() => _statusFilter = StatusFilter.overdue),
                    icon: const Icon(Icons.warning_amber, color: Colors.redAccent),
                    label: const Text('เฉพาะเกินกำหนด'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() {
                      _statusFilter = StatusFilter.all;
                      _query = '';
                      _selectedCategories
                        ..clear()
                        ..addAll([
                          'fluids',
                          'filters',
                          'diesel',
                          'tires',
                          'safety',
                          'electrical',
                          'other',
                        ]);
                    }),
                    icon: const Icon(Icons.refresh, color: Colors.grey),
                    label: const Text('รีเซ็ตทั้งหมด'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.grey,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Category filter chips
          SizedBox(
            height: 46,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              scrollDirection: Axis.horizontal,
              children: [
                _catChip('fluids'),
                _catChip('filters'),
                _catChip('diesel'),
                _catChip('tires'),
                _catChip('safety'),
                _catChip('electrical'),
                _catChip('other'),
              ],
            ),
          ),

          if (_showLegend)
            _LegendCard(
              catName: _catName,
              catColor: _catColor,
              selected: _selectedCategories,
              onToggle: (cat) {
                setState(() {
                  if (_selectedCategories.contains(cat)) {
                    if (_selectedCategories.length > 1) {
                      _selectedCategories.remove(cat);
                    }
                  } else {
                    _selectedCategories.add(cat);
                  }
                });
              },
            ),

          const SizedBox(height: 6),

          // Calendar
          TableCalendar<ServiceLog>(
            firstDay: DateTime(2010),
            lastDay: DateTime(2035),
            focusedDay: _focused,
            calendarFormat: CalendarFormat.month,
            selectedDayPredicate: (d) => _dayKey(d) == _dayKey(_selected),
            eventLoader: eventsForDay,
            onDaySelected: (selected, focused) {
              setState(() {
                _selected = selected;
                _focused = focused;
              });
              final list = eventsForDay(selected);
              _openDayEvents(context, selected, list);
            },
            onPageChanged: (focused) => setState(() => _focused = focused),
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
            ),
            calendarBuilders: CalendarBuilders<ServiceLog>(
              // badge count + category dots
              markerBuilder: (context, day, events) {
                if (events.isEmpty) return null;

                final count = events.length;
                final hasOverdue =
                    events.any((e) => _logStatus(e) == StatusFilter.overdue);
                final hasSoon =
                    events.any((e) => _logStatus(e) == StatusFilter.soon);

                final badgeColor = hasOverdue
                    ? Colors.redAccent
                    : hasSoon
                        ? Colors.orange
                        : Colors.green;

                final colors = <Color>[];
                for (final e in events) {
                  final c = _catColor((e.category ?? 'other').toString());
                  if (!colors.contains(c)) colors.add(c);
                  if (colors.length >= 3) break;
                }

                return Positioned(
                  top: 2,
                  right: 2,
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _selected = day;
                            _focused = day;
                          });
                          _openDayEvents(context, day, events);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            count > 9 ? '9+' : '$count',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final c in colors)
                            Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration:
                                  BoxDecoration(color: c, shape: BoxShape.circle),
                            ),
                          if (events.length > 3)
                            const Padding(
                              padding: EdgeInsets.only(left: 2),
                              child: Text('…', style: TextStyle(fontSize: 10)),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },

              // overdue border
              defaultBuilder: (context, day, focusedDay) {
                final list = eventsForDay(day);
                if (list.isEmpty) return null;

                final hasOverdue =
                    list.any((e) => _logStatus(e) == StatusFilter.overdue);
                if (!hasOverdue) return null;

                return Container(
                  margin: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.redAccent, width: 1.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Text('${day.day}'),
                );
              },
            ),
          ),

          const SizedBox(height: 6),

          // Day preview list
          Expanded(
            child: _DayList(
              day: _selected,
              items: eventsForDay(_selected),
              catName: _catName,
              catColor: _catColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _catChip(String cat) {
    final selected = _selectedCategories.contains(cat);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(_catName(cat)),
        selected: selected,
        avatar: CircleAvatar(backgroundColor: _catColor(cat), radius: 6),
        onSelected: (v) {
          setState(() {
            if (v) {
              _selectedCategories.add(cat);
            } else {
              if (_selectedCategories.length > 1) _selectedCategories.remove(cat);
            }
          });
        },
      ),
    );
  }

  void _openDayEvents(BuildContext context, DateTime day, List<ServiceLog> items) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => _DayList(
        day: day,
        items: items,
        catName: _catName,
        catColor: _catColor,
      ),
    );
  }

  List<DateTime> _daysInMonth(DateTime focused) {
    final first = DateTime(focused.year, focused.month, 1);
    final next = DateTime(focused.year, focused.month + 1, 1);
    final days = <DateTime>[];
    for (var d = first; d.isBefore(next); d = d.add(const Duration(days: 1))) {
      days.add(d);
    }
    return days;
  }
}

class _LegendCard extends StatelessWidget {
  final String Function(String) catName;
  final Color Function(String) catColor;
  final Set<String> selected;
  final void Function(String cat) onToggle;

  const _LegendCard({
    required this.catName,
    required this.catColor,
    required this.selected,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final cats = ['fluids', 'filters', 'diesel', 'tires', 'safety', 'electrical', 'other'];

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              const Text('Legend:', style: TextStyle(fontWeight: FontWeight.w600)),
              const Text('Badge = จำนวนงานในวันนั้น'),

              ...cats.map((c) {
                final isOn = selected.contains(c);
                return InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => onToggle(c),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: isOn ? catColor(c) : Colors.black12),
                      color: isOn ? catColor(c).withOpacity(0.12) : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration:
                              BoxDecoration(color: catColor(c), shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 6),
                        Text(catName(c)),
                        const SizedBox(width: 6),
                        Icon(isOn ? Icons.check : Icons.close, size: 14),
                      ],
                    ),
                  ),
                );
              }),

              const SizedBox(width: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  SizedBox(width: 10, height: 10),
                  SizedBox(width: 6),
                  Text('กรอบแดง = มีรายการ “เกินกำหนด”'),
                ],
              ),
              const Text('🔴 Badge = มี Overdue'),
              const Text('🟠 Badge = มี Soon'),
              const Text('🟢 Badge = มีแต่ OK'),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayList extends StatelessWidget {
  final DateTime day;
  final List<ServiceLog> items;
  final String Function(String) catName;
  final Color Function(String) catColor;

  const _DayList({
    required this.day,
    required this.items,
    required this.catName,
    required this.catColor,
  });

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text('ไม่มีรายการในวันที่ ${_fmt(day)} (ตาม filter ที่เลือกไว้)'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final it = items[i];
        final cat = (it.category ?? 'other').toString();
        final title = it.title ?? 'รายการ';

        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: catColor(cat),
              child: const Icon(Icons.build, color: Colors.white, size: 18),
            ),
            title: Text(title),
            subtitle: Text(
              it.shopName == null
                  ? catName(cat)
                  : '${catName(cat)} • ร้าน: ${it.shopName}',
            ),
            trailing: Text('${it.odo} km'),
            onTap: () {
              Navigator.pop(context);
            },
          ),
        );
      },
    );
  }
}
