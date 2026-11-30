import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../db/database_helper.dart';
import '../models/expense.dart';
import '../models/label.dart';
import 'form_page.dart';
import 'daily_edit_page.dart';
import 'filter_page.dart';
import 'label_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _db = DatabaseHelper.instance;
  List<Expense> _expenses = [];
  List<Label> _labels = [];
  double _monthlyTotal = 0;
  bool _loading = true;

  final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final now = DateTime.now();
    final ym = DateFormat('yyyy-MM').format(now);
    final expenses = await _db.getAllExpenses();
    final labels = await _db.getAllLabels();
    final total = await _db.getMonthlyTotal(ym);
    if (!mounted) return;
    setState(() {
      _expenses = expenses;
      _labels = labels;
      _monthlyTotal = total;
      _loading = false;
    });
  }

  // Kelompokkan expenses per tanggal
  Map<String, List<Expense>> get _grouped {
    final map = <String, List<Expense>>{};
    for (final e in _expenses) {
      map.putIfAbsent(e.date, () => []).add(e);
    }
    return map;
  }

  String _formatDateHeader(String isoDate) {
    final d = DateTime.parse(isoDate);
    return DateFormat('dd/MM/yyyy').format(d);
  }

  Label? _labelById(int? id) {
    if (id == null) return null;
    try {
      return _labels.firstWhere((l) => l.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> _openForm() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const FormPage()),
    );
    _loadData();
  }

  Future<void> _openDailyEdit(String date) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DailyEditPage(date: date)),
    );
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final grouped = _grouped;
    final dates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Total Bulan Ini: ${_currency.format(_monthlyTotal)}',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) async {
              if (value == 'filter') {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FilterPage()),
                );
              } else if (value == 'label') {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LabelPage()),
                );
                _loadData();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'filter', child: Text('Filter')),
              PopupMenuItem(value: 'label', child: Text('Kelola Label')),
            ],
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : dates.isEmpty
              ? const Center(child: Text('Belum ada pengeluaran'))
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 120),
                  itemCount: dates.length,
                  itemBuilder: (context, i) {
                    final date = dates[i];
                    final items = grouped[date]!;
                    final dayTotal = items.fold<double>(
                        0, (s, e) => s + e.amount);
                    return _DayGroup(
                      dateLabel: _formatDateHeader(date),
                      total: _currency.format(dayTotal),
                      items: items,
                      currency: _currency,
                      labelById: _labelById,
                      onHeaderTap: () => _openDailyEdit(date),
                    );
                  },
                ),
      floatingActionButton: SizedBox(
        width: 72,
        height: 72,
        child: FloatingActionButton(
          onPressed: _openForm,
          shape: const CircleBorder(),
          child: const Icon(Icons.add, size: 36),
        ),
      ),
    );
  }
}

class _DayGroup extends StatelessWidget {
  final String dateLabel;
  final String total;
  final List<Expense> items;
  final NumberFormat currency;
  final Label? Function(int?) labelById;
  final VoidCallback onHeaderTap;

  const _DayGroup({
    required this.dateLabel,
    required this.total,
    required this.items,
    required this.currency,
    required this.labelById,
    required this.onHeaderTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onHeaderTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: const Color(0xFFE3EEF5),
            child: Text(
              '($dateLabel) — Total: $total',
              style: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
        ),
        ...items.map((e) {
          final lbl = labelById(e.labelId);
          return ListTile(
            dense: true,
            title: Text(e.name),
            subtitle: e.note.isEmpty
                ? null
                : Text(e.note,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (lbl != null) ...[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Color(lbl.color),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(lbl.name,
                        style: const TextStyle(fontSize: 11)),
                  ),
                  const SizedBox(width: 8),
                ],
                Text(currency.format(e.amount),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          );
        }),
        const Divider(height: 1),
      ],
    );
  }
}