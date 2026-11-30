import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../db/database_helper.dart';
import '../models/expense.dart';
import '../models/label.dart';

class FilterPage extends StatefulWidget {
  const FilterPage({super.key});

  @override
  State<FilterPage> createState() => _FilterPageState();
}

class _FilterPageState extends State<FilterPage> {
  final _db = DatabaseHelper.instance;
  List<Expense> _results = [];
  List<Label> _labels = [];
  bool _loading = true;
  bool _filterOpen = false;

  // Filter state
  final Set<int> _selectedLabelIds = {};
  String _rangeType = 'bulan'; // 'hari' | 'bulan' | 'tahun' | 'custom'
  DateTime _startDate = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _endDate = DateTime.now();

  final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _loadLabels();
    _applyFilter();
  }

  Future<void> _loadLabels() async {
    final labels = await _db.getAllLabels();
    if (!mounted) return;
    setState(() => _labels = labels);
  }

  Future<void> _applyFilter() async {
    setState(() => _loading = true);

    // Tentukan rentang berdasarkan rangeType
    DateTime start = _startDate;
    DateTime end = _endDate;
    final now = DateTime.now();
    if (_rangeType == 'hari') {
      start = DateTime(now.year, now.month, now.day);
      end = start;
    } else if (_rangeType == 'bulan') {
      start = DateTime(now.year, now.month, 1);
      end = DateTime(now.year, now.month + 1, 0);
    } else if (_rangeType == 'tahun') {
      start = DateTime(now.year, 1, 1);
      end = DateTime(now.year, 12, 31);
    }
    _startDate = start;
    _endDate = end;

    final all = await _db.getAllExpenses();
    final startStr = DateFormat('yyyy-MM-dd').format(start);
    final endStr = DateFormat('yyyy-MM-dd').format(end);

    final filtered = all.where((e) {
      final inRange = e.date.compareTo(startStr) >= 0 &&
          e.date.compareTo(endStr) <= 0;
      final labelOk = _selectedLabelIds.isEmpty ||
          (e.labelId != null && _selectedLabelIds.contains(e.labelId));
      return inRange && labelOk;
    }).toList();

    if (!mounted) return;
    setState(() {
      _results = filtered;
      _loading = false;
    });
  }

  Map<String, List<Expense>> get _grouped {
    final map = <String, List<Expense>>{};
    for (final e in _results) {
      map.putIfAbsent(e.date, () => []).add(e);
    }
    return map;
  }

  double get _filteredTotal =>
      _results.fold(0, (s, e) => s + e.amount);

  Label? _labelById(int? id) {
    if (id == null) return null;
    try {
      return _labels.firstWhere((l) => l.id == id);
    } catch (_) {
      return null;
    }
  }

  String _formatDate(String iso) =>
      DateFormat('dd/MM/yyyy').format(DateTime.parse(iso));

  Future<void> _pickDate({required bool isStart}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _startDate : _endDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
        _rangeType = 'custom';
      });
    }
  }

  String get _rangeLabel {
    switch (_rangeType) {
      case 'hari':
        return 'Hari ini';
      case 'bulan':
        return 'Bulan ini';
      case 'tahun':
        return 'Tahun ini';
      default:
        return '${DateFormat('dd/MM/yy').format(_startDate)} - '
            '${DateFormat('dd/MM/yy').format(_endDate)}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final grouped = _grouped;
    final dates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      appBar: AppBar(
        title: Text('Total: ${_currency.format(_filteredTotal)}'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // Bar filter menempel di bawah AppBar
          Material(
            color: const Color(0xFFE3EEF5),
            child: InkWell(
              onTap: () => setState(() => _filterOpen = !_filterOpen),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    const Icon(Icons.filter_list, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Filter: $_rangeLabel'
                        '${_selectedLabelIds.isEmpty ? '' : ' • ${_selectedLabelIds.length} label'}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Icon(_filterOpen
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down),
                  ],
                ),
              ),
            ),
          ),

          // Panel dropdown filter
          if (_filterOpen)
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Pilihan rentang cepat
                  Wrap(
                    spacing: 8,
                    children: [
                      _chip('Hari', 'hari'),
                      _chip('Bulan', 'bulan'),
                      _chip('Tahun', 'tahun'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickDate(isStart: true),
                          icon: const Icon(Icons.calendar_today, size: 16),
                          label: Text(
                              'Dari: ${DateFormat('dd/MM/yy').format(_startDate)}'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickDate(isStart: false),
                          icon: const Icon(Icons.calendar_today, size: 16),
                          label: Text(
                              'Sampai: ${DateFormat('dd/MM/yy').format(_endDate)}'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text('Label',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  if (_labels.isEmpty)
                    const Text('Belum ada label',
                        style: TextStyle(color: Colors.grey))
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: _labels.map((l) {
                        final selected = _selectedLabelIds.contains(l.id);
                        return FilterChip(
                          label: Text(l.name),
                          selected: selected,
                          selectedColor: Color(l.color),
                          onSelected: (v) {
                            setState(() {
                              if (v) {
                                _selectedLabelIds.add(l.id!);
                              } else {
                                _selectedLabelIds.remove(l.id);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() => _filterOpen = false);
                        _applyFilter();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFA8D0E6),
                        foregroundColor: const Color(0xFF333333),
                      ),
                      child: const Text('Terapkan Filter'),
                    ),
                  ),
                ],
              ),
            ),

          // Hasil
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : dates.isEmpty
                    ? const Center(child: Text('Tidak ada data untuk filter ini'))
                    : ListView.builder(
                        itemCount: dates.length,
                        itemBuilder: (context, i) {
                          final date = dates[i];
                          final items = grouped[date]!;
                          final dayTotal =
                              items.fold<double>(0, (s, e) => s + e.amount);
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 10),
                                color: const Color(0xFFE3EEF5),
                                child: Text(
                                  '(${_formatDate(date)}) — Total: '
                                  '${_currency.format(dayTotal)}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14),
                                ),
                              ),
                              ...items.map((e) {
                                final lbl = _labelById(e.labelId);
                                return ListTile(
                                  dense: true,
                                  title: Text(e.name),
                                  subtitle: e.note.isEmpty
                                      ? null
                                      : Text(e.note,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (lbl != null) ...[
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Color(lbl.color),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Text(lbl.name,
                                              style: const TextStyle(
                                                  fontSize: 11)),
                                        ),
                                        const SizedBox(width: 8),
                                      ],
                                      Text(_currency.format(e.amount),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                );
                              }),
                              const Divider(height: 1),
                            ],
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, String type) {
    final active = _rangeType == type;
    return ChoiceChip(
      label: Text(label),
      selected: active,
      onSelected: (_) {
        setState(() => _rangeType = type);
        _applyFilter();
      },
    );
  }
}