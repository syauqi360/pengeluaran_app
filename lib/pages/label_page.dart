import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/label.dart';

class LabelPage extends StatefulWidget {
  const LabelPage({super.key});

  @override
  State<LabelPage> createState() => _LabelPageState();
}

class _LabelPageState extends State<LabelPage> {
  final _db = DatabaseHelper.instance;
  List<Label> _labels = [];
  bool _loading = true;

  // Pilihan warna pastel
  static const List<int> _palette = [
    0xFFA8D0E6, // biru pastel (default)
    0xFFF7C6C7, // pink pastel
    0xFFB5EAD7, // hijau pastel
    0xFFFFDAC1, // oranye pastel
    0xFFE2C2FF, // ungu pastel
    0xFFFFF1A8, // kuning pastel
    0xFFC7CEEA, // lavender
    0xFFD3D3D3, // abu pastel
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final labels = await _db.getAllLabels();
    if (!mounted) return;
    setState(() {
      _labels = labels;
      _loading = false;
    });
  }

  Future<void> _showAddDialog() async {
    final nameCtrl = TextEditingController();
    int selectedColor = _palette.first;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Tambah Label'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Nama label',
                  hintText: 'Contoh: Makan, Transport',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Warna',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _palette.map((c) {
                  final selected = c == selectedColor;
                  return GestureDetector(
                    onTap: () => setDialogState(() => selectedColor = c),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected ? Colors.black54 : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: selected
                          ? const Icon(Icons.check,
                              size: 20, color: Colors.black54)
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFA8D0E6),
                foregroundColor: const Color(0xFF333333),
              ),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      final name = nameCtrl.text.trim();
      if (name.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Nama label tidak boleh kosong')),
          );
        }
        return;
      }
      // Cegah duplikat nama (case-insensitive)
      final dup = _labels.any(
          (l) => l.name.toLowerCase() == name.toLowerCase());
      if (dup) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Label dengan nama itu sudah ada')),
          );
        }
        return;
      }
      await _db.insertLabel(Label(name: name, color: selectedColor));
      _load();
    }
    nameCtrl.dispose();
  }

  Future<void> _confirmDelete(Label l) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus label?'),
        content: Text(
            'Hapus label "${l.name}"? Pengeluaran yang memakai label ini '
            'akan menjadi tanpa label.'),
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
      await _db.deleteLabel(l.id!);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Label'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _labels.isEmpty
              ? const Center(
                  child: Text('Belum ada label. Tambah dengan tombol +'))
              : ListView.separated(
                  itemCount: _labels.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final l = _labels[i];
                    return ListTile(
                      leading: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Color(l.color),
                          shape: BoxShape.circle,
                        ),
                      ),
                      title: Text(l.name),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _confirmDelete(l),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}
