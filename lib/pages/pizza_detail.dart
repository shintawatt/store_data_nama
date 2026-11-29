import 'package:flutter/material.dart';
import '../model/http_helper.dart';
import '../model/pizza.dart';

class PizzaDetailScreen extends StatefulWidget {
  final Pizza pizza;
  // true untuk tambah baru (POST), false untuk edit (PUT).
  final bool isNew;

  const PizzaDetailScreen({
    super.key,
    required this.pizza,
    required this.isNew,
  });

  @override
  State<PizzaDetailScreen> createState() => _PizzaDetailScreenState();
}

class _PizzaDetailScreenState extends State<PizzaDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  final HttpHelper _helper = HttpHelper();

  final TextEditingController txtId = TextEditingController();
  final TextEditingController txtName = TextEditingController();
  final TextEditingController txtDescription = TextEditingController();
  final TextEditingController txtPrice = TextEditingController();
  final TextEditingController txtImageUrl = TextEditingController();
  final TextEditingController txtCategory = TextEditingController();

  String _operationResult = '';
  bool _isErrorResult = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // Isi kotak teks otomatis saat mode edit.
    if (!widget.isNew) {
      txtId.text = widget.pizza.id?.toString() ?? '';
      txtName.text = widget.pizza.pizzaName ?? '';
      txtDescription.text = widget.pizza.description ?? '';
      txtPrice.text = widget.pizza.price?.toString() ?? '';
      txtImageUrl.text = widget.pizza.imageUrl ?? '';
      txtCategory.text = widget.pizza.category ?? '';
    }
  }

  @override
  void dispose() {
    txtId.dispose();
    txtName.dispose();
    txtDescription.dispose();
    txtPrice.dispose();
    txtImageUrl.dispose();
    txtCategory.dispose();
    super.dispose();
  }

  Future<void> _savePizza() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSaving = true;
      _operationResult = '';
      _isErrorResult = false;
    });

    // Pakai tryParse biar aplikasi tidak error kalau angka kosong.
    final pizza = Pizza(
      id: int.tryParse(txtId.text.trim()),
      pizzaName: txtName.text.trim(),
      description: txtDescription.text.trim(),
      price: double.tryParse(txtPrice.text.trim()),
      imageUrl: txtImageUrl.text.trim(),
      category: txtCategory.text.trim().isEmpty
          ? 'Umum'
          : txtCategory.text.trim(),
    );

    try {
      final result = await (widget.isNew
          ? _helper.postPizza(pizza)
          : _helper.putPizza(pizza));

      if (!mounted) return;
      setState(() {
        _operationResult = result;
        _isErrorResult = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _operationResult = '$e';
        _isErrorResult = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isNew ? 'Tambah Pizza (POST)' : 'Edit Pizza (PUT)'),
        backgroundColor: colorScheme.primaryContainer,
        foregroundColor: colorScheme.onPrimaryContainer,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Penanda mode tambah atau edit.
              Align(
                alignment: Alignment.centerLeft,
                child: Chip(
                  avatar: Icon(
                    widget.isNew
                        ? Icons.add_circle_outline
                        : Icons.edit_note_rounded,
                    size: 18,
                  ),
                  label: Text(
                    widget.isNew
                        ? 'Mode POST • Tambah Pizza Baru'
                        : 'Mode PUT • Perbarui Data Pizza',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_operationResult.isNotEmpty) ...[
                _StatusBanner(
                  message: _operationResult,
                  isError: _isErrorResult,
                ),
                const SizedBox(height: 16),
              ],
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      TextFormField(
                        controller: txtId,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'ID Pizza',
                          hintText: 'Contoh: 101',
                          prefixIcon: Icon(Icons.tag),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: txtName,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Nama Pizza',
                          hintText: 'Contoh: Margherita',
                          prefixIcon: Icon(Icons.local_pizza_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Nama pizza wajib diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: txtDescription,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Deskripsi',
                          hintText: 'Toping atau keterangan singkat',
                          prefixIcon: Icon(Icons.description_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: txtPrice,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Harga (€)',
                          hintText: 'Contoh: 12.50',
                          prefixIcon: Icon(Icons.euro_rounded),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: txtImageUrl,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          labelText: 'URL Gambar',
                          hintText: 'https://...',
                          prefixIcon: Icon(Icons.image_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: txtCategory,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Kategori',
                          hintText: 'Contoh: Vegetarian / Meat / Special',
                          prefixIcon: Icon(Icons.category_outlined),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _isSaving ? null : _savePizza,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(widget.isNew ? Icons.send_rounded : Icons.save_rounded),
                label: Text(
                  _isSaving
                      ? 'Mengirim ke server...'
                      : (widget.isNew ? 'Simpan (POST)' : 'Perbarui (PUT)'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Kotak pesan hasil simpan data (sukses atau gagal).
class _StatusBanner extends StatelessWidget {
  final String message;
  final bool isError;

  const _StatusBanner({
    required this.message,
    required this.isError,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bgColor =
        isError ? colorScheme.errorContainer : Colors.green.shade100;
    final fgColor =
        isError ? colorScheme.onErrorContainer : Colors.green.shade900;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_outline,
            color: fgColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: fgColor, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
