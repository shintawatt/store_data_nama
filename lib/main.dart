import 'package:flutter/material.dart';
import 'model/http_helper.dart';
import 'model/pizza.dart';
import 'pages/pizza_detail.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: Colors.deepOrange,
      brightness: Brightness.light,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'JSON Pizza - Shinta',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        cardTheme: CardThemeData(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: colorScheme.surfaceContainerLow,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      home: const MyHomePage(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final HttpHelper _helper = HttpHelper();
  late Future<List<Pizza>> _pizzasFuture;

  @override
  void initState() {
    super.initState();
    // Ambil data pizza saat halaman pertama kali dibuka.
    _pizzasFuture = _helper.getPizzaList();
  }

  Future<void> _refreshPizzas() async {
    final future = _helper.getPizzaList();
    setState(() {
      _pizzasFuture = future;
    });
    await future;
  }

  Future<void> _openDetail({required Pizza pizza, required bool isNew}) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => PizzaDetailScreen(
          pizza: pizza,
          isNew: isNew,
        ),
      ),
    );
    if (changed == true && mounted) {
      await _refreshPizzas();
    }
  }

  Future<void> _handleDelete(
    List<Pizza> pizzas,
    int position,
    Pizza item,
  ) async {
    final deletedId = item.id;
    setState(() {
      pizzas.removeAt(position);
    });

    if (deletedId == null) return;

    try {
      final message = await _helper.deletePizza(deletedId);
      if (!mounted) return;
      _showSnackBar(message);
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Gagal hapus: $e', isError: true);
      // Muat ulang daftar jika hapus di server gagal.
      await _refreshPizzas();
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('JSON Pizza - Shinta'),
        backgroundColor: colorScheme.primaryContainer,
        foregroundColor: colorScheme.onPrimaryContainer,
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _refreshPizzas,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<List<Pizza>>(
        future: _pizzasFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Memuat daftar pizza...'),
                ],
              ),
            );
          }

          if (snapshot.hasError) {
            return _ErrorStateView(
              message: '${snapshot.error}',
              onRetry: _refreshPizzas,
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final pizzas = snapshot.data!;
          if (pizzas.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refreshPizzas,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 140),
                  Icon(Icons.local_pizza_outlined, size: 56, color: Colors.grey),
                  SizedBox(height: 12),
                  Center(child: Text('Belum ada data pizza tersedia.')),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refreshPizzas,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
              itemCount: pizzas.length,
              itemBuilder: (context, position) {
                final item = pizzas[position];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Dismissible(
                    key: ValueKey('${item.id ?? 'pizza'}_$position'),
                    direction: DismissDirection.endToStart,
                    onDismissed: (_) => _handleDelete(pizzas, position, item),
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: colorScheme.error,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.delete_outline_rounded,
                            color: colorScheme.onError,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Hapus',
                            style: TextStyle(
                              color: colorScheme.onError,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    child: _PizzaCard(
                      pizza: item,
                      onTap: () => _openDetail(pizza: item, isNew: false),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openDetail(pizza: Pizza(), isNew: true),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Pizza'),
      ),
    );
  }
}

// Tampilan kartu untuk satu data pizza.
class _PizzaCard extends StatelessWidget {
  final Pizza pizza;
  final VoidCallback onTap;

  const _PizzaCard({
    required this.pizza,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final categoryText =
        (pizza.category != null && pizza.category!.trim().isNotEmpty)
            ? pizza.category!.trim()
            : 'Umum';
    final priceText = pizza.price != null
        ? '€ ${pizza.price!.toStringAsFixed(2)}'
        : 'Harga belum tersedia';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _PizzaThumbnail(imageUrl: pizza.imageUrl),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            pizza.pizzaName?.trim().isNotEmpty == true
                                ? pizza.pizzaName!
                                : 'Pizza Tanpa Nama',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _CategoryBadge(label: categoryText),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      pizza.description?.trim().isNotEmpty == true
                          ? pizza.description!
                          : 'Tidak ada deskripsi.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          priceText,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Gambar pizza, diganti ikon kalau gambar gagal dimuat.
class _PizzaThumbnail extends StatelessWidget {
  final String? imageUrl;

  const _PizzaThumbnail({this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final url = imageUrl?.trim() ?? '';
    final isHttpUrl = url.startsWith('http://') || url.startsWith('https://');

    Widget fallbackIcon() => Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: colorScheme.secondaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.local_pizza_rounded,
            size: 32,
            color: colorScheme.onSecondaryContainer,
          ),
        );

    if (!isHttpUrl) return fallbackIcon();

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        url,
        width: 64,
        height: 64,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallbackIcon(),
      ),
    );
  }
}

// Label warna untuk kategori pizza.
class _CategoryBadge extends StatelessWidget {
  final String label;

  const _CategoryBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final normalized = label.toLowerCase();

    final (bgColor, fgColor) = switch (normalized) {
      'vegetarian' || 'veggie' => (
          Colors.green.shade100,
          Colors.green.shade900,
        ),
      'meat' || 'spicy' => (
          Colors.red.shade100,
          Colors.red.shade900,
        ),
      'special' || 'premium' => (
          Colors.amber.shade100,
          Colors.amber.shade900,
        ),
      _ => (
          colorScheme.tertiaryContainer,
          colorScheme.onTertiaryContainer,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fgColor,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

// Tampilan kalau gagal ambil data dari server.
class _ErrorStateView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorStateView({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 56, color: colorScheme.error),
            const SizedBox(height: 12),
            Text(
              'Terjadi Kesalahan',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
