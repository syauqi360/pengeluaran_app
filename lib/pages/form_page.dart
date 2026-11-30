import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../db/database_helper.dart';
import '../models/expense.dart';
import '../models/label.dart';

class FormPage extends StatefulWidget {
  final Expense? initialExpense;
  final String? initialDate;

  const FormPage({super.key, this.initialExpense, this.initialDate});

  @override
  State<FormPage> createState() => _FormPageState();
}

class _FormPageState extends State<FormPage> {
  final _db = DatabaseHelper.instance;
  final _nameCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _newLabelCtrl = TextEditingController();

  DateTime _date = DateTime.now();
  int? _selectedLabelId;
  List<Label> _labels = [];
  bool _saving = false;

  // true = user sedang mengetik label baru
  bool _creatingNewLabel = false;

  bool get _isEditMode => widget.initialExpense != null;

  @override
  void initState() {
    super.initState();
    if (widget.initialExpense != null) {
      final e = widget.initialExpense!;
      _nameCtrl.text = e.name;
      _amountCtrl.text = e.amount.toStringAsFixed(0);
      _noteCtrl.text = e.note;
      _selectedLabelId = e.labelId;
      _date = DateTime.parse(e.date);
    } else if (widget.initialDate != null) {
      _date = DateTime.parse(widget.initialDate!);
    }
    _loadLabels();
  }

  Future<void> _loadLabels() async {
    final labels = await _db.getAllLabels();
    if (!mounted) return;
    setState(() => _labels = labels);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    _newLabelCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  bool _isFormEmpty() {
    return _nameCtrl.text.trim().isEmpty &&
        _amountCtrl.text.trim().isEmpty &&
        _noteCtrl.text.trim().isEmpty &&
        _selectedLabelId == null &&
        _newLabelCtrl.text.trim().isEmpty;
  }

  void _resetForm() {
    _nameCtrl.clear();
    _amountCtrl.clear();
    _noteCtrl.clear();
    _newLabelCtrl.clear();
    setState(() {
      _date = DateTime.now();
      _selectedLabelId = null;
      _creatingNewLabel = false;
    });
  }

  Future<bool> _save() async {
    final name = _nameCtrl.text.trim();
    final amountText = _amountCtrl.text.trim();

    if (name.isEmpty) {
      _showSnack('Nama wajib diisi');
      return false;
    }
    final amount = double.tryParse(amountText.replaceAll(',', '.'));
    if (amount == null || amount <= 0) {
      _showSnack('Harga harus angka > 0');
      return false;
    }

    setState(() => _saving = true);

    int? labelId;
    if (_creatingNewLabel) {
      // Mode label baru: pakai isi field ketik
      final newLabelName = _newLabelCtrl.text.trim();
      if (newLabelName.isNotEmpty) {
        final existing = _labels.where(
            (l) => l.name.toLowerCase() == newLabelName.toLowerCase());
        if (existing.isNotEmpty) {
          labelId = existing.first.id;
        } else {
          labelId = await _db.insertLabel(
            Label(name: newLabelName, color: 0xFFA8D0E6),
          );
          await _loadLabels();
        }
      }
    } else {
      // Mode pilih label existing
      labelId = _selectedLabelId;
    }

    final expense = Expense(
      id: _isEditMode ? widget.initialExpense!.id : null,
      name: name,
      amount: amount,
      note: _noteCtrl.text.trim(),
      date: DateFormat('yyyy-MM-dd').format(_date),
      labelId: labelId,
    );

    if (_isEditMode) {
      await _db.updateExpense(expense);
    } else {
      await _db.insertExpense(expense);
    }

    if (!mounted) return false;
    setState(() => _saving = false);
    return true;
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _onNext() async {
    if (_isEditMode) {
      final ok = await _save();
      if (ok && mounted) Navigator.pop(context);
      return;
    }
    if (_isFormEmpty()) {
      Navigator.pop(context);
      return;
    }
    final ok = await _save();
    if (ok && mounted) {
      _resetForm();
      _showSnack('Tersimpan. Isi item berikutnya.');
    }
  }

  Future<void> _onDone() async {
    if (!_isEditMode && _isFormEmpty()) {
      Navigator.pop(context);
      return;
    }
    final ok = await _save();
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat('dd/MM/yyyy').format(_date);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Pengeluaran' : 'Tambah Pengeluaran'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : _onDone,
            child: const Text('Selesai'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Tanggal',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            InkWell(
              onTap: _pickDate,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(dateLabel),
                    const Icon(Icons.calendar_today, size: 18),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ================= LABEL =================
            const Text('Label',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            // Dropdown hanya menampilkan label yang SUDAH ADA
            // Opsi terakhir: "+ Label baru"
            DropdownButtonFormField<int?>(
              key: ValueKey('label_dd_${_creatingNewLabel}_$_selectedLabelId'),
              initialValue: _creatingNewLabel ? null : _selectedLabelId,
              decoration: const InputDecoration(
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              ),
              hint: const Text('Pilih label (opsional)'),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('— Tanpa label —'),
                ),
                ..._labels.map((l) => DropdownMenuItem<int?>(
                      value: l.id,
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: Color(l.color),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(l.name),
                        ],
                      ),
                    )),
                const DropdownMenuItem<int?>(
                  value: -1, // penanda "label baru"
                  child: Text('+ Label baru…',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ],
              onChanged: (v) {
                setState(() {
                  if (v == -1) {
                    // pilih mode label baru
                    _creatingNewLabel = true;
                    _selectedLabelId = null;
                  } else {
                    // pilih label existing / tanpa label
                    _creatingNewLabel = false;
                    _selectedLabelId = v;
                    _newLabelCtrl.clear();
                  }
                });
              },
            ),

            // Field ketik label baru HANYA muncul kalau mode label baru
            if (_creatingNewLabel) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _newLabelCtrl,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Ketik nama label baru',
                  filled: true,
                  fillColor: Colors.white,
                  border: const OutlineInputBorder(),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 12),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      setState(() {
                        _creatingNewLabel = false;
                        _newLabelCtrl.clear();
                      });
                    },
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            // =============== END LABEL ===============

            const Text('Nama',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                hintText: 'Contoh: Makan siang',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            const Text('Harga',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                hintText: 'Contoh: 35000',
                prefixText: 'Rp ',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            const Text('Catatan',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(
              controller: _noteCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Catatan tambahan (opsional)',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _saving ? null : _onNext,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFA8D0E6),
                  foregroundColor: const Color(0xFF333333),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_isEditMode ? 'Simpan' : 'Next',
                        style: const TextStyle(fontSize: 16)),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                _isEditMode
                    ? 'Simpan perubahan'
                    : 'Next = simpan & isi item berikutnya\nSelesai = simpan & kembali',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }
}