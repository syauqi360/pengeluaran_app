import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../db/database_helper.dart';
import '../models/expense.dart';
import '../models/label.dart';
import 'form_page.dart';

class DailyEditPage extends StatefulWidget {
  final String date; // yyyy-MM-dd
  const DailyEditPage({super.key, required this.date});

  @override
  State<DailyEditPage> createState() => _DailyEditPageState();
}

class _DailyEditPageState extends State<DailyEditPage> {
  final _db = DatabaseHelper.instance;
  List<Expense> _items = [];
  List<Label> _labels = [];
  bool _loading = true;

  final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final items = await _db.getExpensesByDate(widget.date);
    final labels = await _db.getAllLabels();
    if (!mounted) return;
    setState(() {
      _items = items;
      _labels = labels;
      _loading = false;
    });
  }

  Label? _labelById(int? id) {
    if (id == null) return null;
    try {
      return _labels.firstWhere((l) => l.id == id);
    } catch (_) {
      return null;
    }
  }

  String get _dateLabel =>
      DateFormat('dd/MM/yyyy').format(DateTime.parse(widget.date));

  double get _dayTotal => _items.fold(0, (s, e) => s + e.amount);

  Future<void> _confirmDelete(Expense e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus item?'),
        content: Text('Hapus "${e.name}" dari daftar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _db.deleteExpense(e.id!);
      _load();
    }
  }

  Future<void> _editItem(Expense e) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => FormPage(initialExpense: e)),
    );
    _load();
  }

  Future<void> _addItem() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FormPage(initialDate: widget.date),
      ),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Tanggal: $_dateLabel'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: _items.isEmpty
                      ? const Center(child: Text('Belum ada item'))
                      : SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SingleChildScrollView(
                            child: DataTable(
                              columnSpacing: 16,
                              columns: const [
                                DataColumn(label: Text('Hapus')),
                                DataColumn(label: Text('Nama')),
                                DataColumn(label: Text('Harga')),
                                DataColumn(label: Text('Label')),
                                DataColumn(label: Text('Catatan')),
                              ],
                              rows: _items.map((e) {
                                final lbl = _labelById(e.labelId);
                                return DataRow(
                                  onSelectChanged: (_) => _editItem(e),
                                  cells: [
                                    DataCell(
                                      IconButton(
                                        icon: const Icon(Icons.delete,
                                            color: Colors.red),
                                        onPressed: () => _confirmDelete(e),
                                      ),
                                    ),
                                    DataCell(Text(e.name)),
                                    DataCell(Text(_currency.format(e.amount))),
                                    DataCell(
                                      lbl == null
                                          ? const Text('-')
                                          : Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                color: Color(lbl.color),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Text(lbl.name,
                                                  style: const TextStyle(
                                                      fontSize: 11)),
                                            ),
                                    ),
                                    DataCell(
                                      SizedBox(
                                        width: 160,
                                        child: Text(
                                          e.note.isEmpty ? '-' : e.note,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  color: const Color(0xFFE3EEF5),
                  child: Text(
                    'Total hari ini: ${_currency.format(_dayTotal)}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addItem,
        child: const Icon(Icons.add),
      ),
    );
  }
}