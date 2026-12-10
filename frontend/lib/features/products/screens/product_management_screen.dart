import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/product_thumbnail.dart';
import '../../../data/models/product_model.dart';
import '../../../providers/product_provider.dart';

/// Halaman manajemen katalog menu dan stok produk (Admin).
class ProductManagementScreen extends StatefulWidget {
  const ProductManagementScreen({super.key, this.onBackToMenu});

  final VoidCallback? onBackToMenu;

  @override
  State<ProductManagementScreen> createState() =>
      _ProductManagementScreenState();
}

class _ProductManagementScreenState extends State<ProductManagementScreen> {
  StockFilter _filter = StockFilter.all;
  MenuCategory _categoryFilter = MenuCategory.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ProductProvider>().loadProducts(includeInactive: true);
      }
    });
  }

  Future<void> _onFilterChanged(StockFilter next) async {
    setState(() => _filter = next);
    final provider = context.read<ProductProvider>();
    if (next == StockFilter.lowStock) {
      await provider.loadLowStockProducts();
    } else {
      await provider.loadProducts(includeInactive: true);
    }
  }

  Future<void> _showProductForm(
    BuildContext context, {
    ProductModel? existing,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => _ProductFormDialog(existing: existing),
    );
  }

  Future<void> _confirmDeactivate(
    BuildContext context,
    ProductModel product,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nonaktifkan Menu'),
        content: Text(
          'Nonaktifkan "${product.name}"? Riwayat transaksi lama tetap aman tersimpan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Nonaktifkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<ProductProvider>().removeProduct(product.id);
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('${product.name} dinonaktifkan')),
      );
    } catch (e) {
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Gagal menonaktifkan: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();

    final baseProducts = switch (_filter) {
      StockFilter.all => provider.activeProducts,
      StockFilter.lowStock => provider.lowStockProducts,
      StockFilter.inactive =>
        provider.products.where((p) => !p.isActive).toList(),
    };
    final displayedProducts = _categoryFilter == MenuCategory.all
        ? baseProducts
        : baseProducts
            .where((p) => p.resolvedCategory == _categoryFilter)
            .toList();

    return Scaffold(
      appBar: AppBar(
        leading: widget.onBackToMenu != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Kembali ke Menu',
                onPressed: widget.onBackToMenu,
              )
            : null,
        title: const Text('Kelola Menu & Stok'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: () => _showProductForm(context),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah'),
            ),
          ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Row(
                    children: [
                      _FilterChipItem(
                        label: 'Aktif',
                        selected: _filter == StockFilter.all,
                        onSelected: () => _onFilterChanged(StockFilter.all),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipItem(
                        label: 'Stok Menipis',
                        selected: _filter == StockFilter.lowStock,
                        onSelected: () =>
                            _onFilterChanged(StockFilter.lowStock),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipItem(
                        label: 'Nonaktif',
                        selected: _filter == StockFilter.inactive,
                        onSelected: () =>
                            _onFilterChanged(StockFilter.inactive),
                      ),
                    ],
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
                  child: Row(
                    children: MenuCategory.values.map((category) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _FilterChipItem(
                          label: category.label,
                          selected: _categoryFilter == category,
                          onSelected: () =>
                              setState(() => _categoryFilter = category),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              Expanded(
                child: provider.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : displayedProducts.isEmpty
                    ? const Center(
                        child: Text(
                          'Tidak ada menu pada filter ini',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: displayedProducts.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final product = displayedProducts[index];
                          return _ProductListItem(
                            product: product,
                            onEdit: () =>
                                _showProductForm(context, existing: product),
                            onDelete: () =>
                                _confirmDeactivate(context, product),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: AppColors.primaryLight,
      backgroundColor: AppColors.surface,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        color: selected ? AppColors.primaryDark : AppColors.textSecondary,
      ),
      side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      showCheckmark: false,
    );
  }
}

class _ProductListItem extends StatelessWidget {
  const _ProductListItem({
    required this.product,
    required this.onEdit,
    required this.onDelete,
  });

  final ProductModel product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        leading: ProductThumbnail(
          imagePath: product.resolvedAssetImage,
          imageUrl: product.imageUrl,
          width: 50,
          height: 50,
          borderRadius: 10,
          iconSize: 24,
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                product.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            if (!product.isActive)
              Container(
                margin: const EdgeInsets.only(left: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.dangerSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Nonaktif',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.danger,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Text(
          '${product.resolvedCategory.label} • ${CurrencyFormatter.format(product.price)} • Stok: ${product.stock}',
          style: TextStyle(
            color: product.stock <= 5
                ? AppColors.warning
                : AppColors.textSecondary,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(
                Icons.edit_outlined,
                color: AppColors.textPrimary,
              ),
              onPressed: onEdit,
            ),
            if (product.isActive)
              IconButton(
                icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                onPressed: onDelete,
              ),
          ],
        ),
      ),
    );
  }
}

class _ProductFormDialog extends StatefulWidget {
  const _ProductFormDialog({this.existing});

  final ProductModel? existing;

  @override
  State<_ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<_ProductFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _stockCtrl;
  late final TextEditingController _imageUrlCtrl;
  late MenuCategory _selectedCategory;
  late bool _isActive;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameCtrl = TextEditingController(text: existing?.name ?? '');
    _priceCtrl = TextEditingController(
      text: existing != null
          ? CurrencyFormatter.formatNumber(existing.price)
          : '',
    );
    _stockCtrl = TextEditingController(
      text: existing != null ? existing.stock.toString() : '',
    );
    _imageUrlCtrl = TextEditingController(text: existing?.imageUrl ?? '');
    final initialCat = existing?.resolvedCategory;
    _selectedCategory = initialCat == MenuCategory.drink
        ? MenuCategory.drink
        : MenuCategory.food;
    _isActive = existing?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    _imageUrlCtrl.dispose();
    super.dispose();
  }

  int? _parseNonNegativeInt(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    final parsed = int.tryParse(digits);
    if (parsed == null || parsed < 0) return null;
    return parsed;
  }

  String? _validateNonNegativeInt(String? value, String errorMessage) {
    if (_parseNonNegativeInt(value) == null) {
      return errorMessage;
    }
    return null;
  }

  String? _validateOptionalImageUrl(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.length > 255) return 'URL maksimal 255 karakter';
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return 'URL harus diawali http:// atau https://';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final provider = context.read<ProductProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final existing = widget.existing;
    final trimmedImageUrl = _imageUrlCtrl.text.trim();

    final payload = ProductModel(
      id: existing?.id ?? 0,
      categoryId: existing?.categoryId,
      categoryName: _selectedCategory.label,
      name: _nameCtrl.text.trim(),
      price: _parseNonNegativeInt(_priceCtrl.text)!,
      stock: _parseNonNegativeInt(_stockCtrl.text)!,
      isActive: _isActive,
      imageUrl: trimmedImageUrl.isEmpty ? null : trimmedImageUrl,
    );

    try {
      if (existing == null) {
        await provider.addProduct(payload);
      } else {
        await provider.editProduct(existing.id, payload);
      }
      if (mounted) {
        navigator.pop();
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            existing == null
                ? 'Menu berhasil ditambahkan'
                : 'Menu berhasil diperbarui',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
      }
      messenger.showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Edit Menu' : 'Tambah Menu'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameCtrl,
                  maxLines: 1,
                  decoration: const InputDecoration(labelText: 'Nama Menu'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Kategori',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<MenuCategory>(
                      value: _selectedCategory,
                      isExpanded: true,
                      borderRadius: BorderRadius.circular(12),
                      items: const [
                        DropdownMenuItem(
                          value: MenuCategory.food,
                          child: Text('Makanan'),
                        ),
                        DropdownMenuItem(
                          value: MenuCategory.drink,
                          child: Text('Minuman'),
                        ),
                      ],
                      onChanged: _saving
                          ? null
                          : (val) {
                              if (val != null) {
                                setState(() => _selectedCategory = val);
                              }
                            },
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _priceCtrl,
                  maxLines: 1,
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandsSeparatorInputFormatter()],
                  decoration: const InputDecoration(
                    labelText: 'Harga (Rp)',
                    hintText: 'Contoh: 15.000',
                  ),
                  validator: (v) =>
                      _validateNonNegativeInt(v, 'Harga tidak valid'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _stockCtrl,
                  maxLines: 1,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Stok'),
                  validator: (v) =>
                      _validateNonNegativeInt(v, 'Stok tidak valid'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _imageUrlCtrl,
                  maxLines: 1,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'URL Gambar (Opsional)',
                    hintText: 'https://contoh.com/foto-menu.jpg',
                  ),
                  validator: _validateOptionalImageUrl,
                ),
                if (_isEditing) ...[
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Menu Aktif'),
                    value: _isActive,
                    onChanged: (v) => setState(() => _isActive = v),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
        ),
      ],
    );
  }
}
