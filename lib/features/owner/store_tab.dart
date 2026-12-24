import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/image_url_helper.dart';
import '../../data/models/models.dart';

/// POS Store Catalog for Gym Owners (Add, Edit, Stock +/-, Toggle Visibility, Delete).
/// Mirrors `AllProducts.jsx` on gymstack.in.
class StoreTab extends StatefulWidget {
  const StoreTab({super.key});

  @override
  State<StoreTab> createState() => _StoreTabState();
}

class _StoreTabState extends State<StoreTab> {
  List<Product> _products = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() => _loading = true);
    try {
      final list = await ApiService.instance.getProducts();
      if (!mounted) return;
      setState(() {
        _products = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Store error: ${ApiService.extractError(e)}')),
      );
    }
  }

  Future<void> _openProductEditor({Product? existing}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        fullscreenDialog: true,
        builder: (_) => ProductEditorScreen(existing: existing),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing != null
                ? 'Product updated successfully!'
                : 'New product added to POS Catalog!',
          ),
          backgroundColor: const Color(0xFF027A48),
        ),
      );
      _loadProducts();
    }
  }

  Future<void> _adjustStock(Product p, int delta) async {
    try {
      await ApiService.instance.updateProductStock(p.id, delta);
      _loadProducts();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ApiService.extractError(e))),
      );
    }
  }

  Future<void> _toggleVisibility(Product p) async {
    try {
      await ApiService.instance.toggleProductVisibility(p.id);
      _loadProducts();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ApiService.extractError(e))),
      );
    }
  }

  Future<void> _deleteProduct(Product p) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Product?'),
        content: Text("Delete '${p.name}' permanently from your POS catalog?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB42318),
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ApiService.instance.deleteProduct(p.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product removed from catalog.'),
          backgroundColor: Color(0xFF027A48),
        ),
      );
      _loadProducts();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ApiService.extractError(e)),
          backgroundColor: const Color(0xFFB42318),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'POS Store Catalog',
                      style: TextStyle(
                        color: AppColors.textMain,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_products.length} product${_products.length == 1 ? '' : 's'} in inventory',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _openProductEditor(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.welcomeTextMain,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.add, size: 18),
                label: const Text(
                  'Add Product',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.welcomeTextMain,
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadProducts,
                    child: _products.isEmpty
                        ? ListView(
                            children: [
                              const SizedBox(height: 80),
                              Center(
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.storefront_outlined,
                                      size: 46,
                                      color: Colors.grey.shade400,
                                    ),
                                    const SizedBox(height: 10),
                                    const Text(
                                      'No POS products added yet.',
                                      style: TextStyle(
                                        color: AppColors.textMain,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Tap + Add Product to list supplements, gear, or passes.',
                                      style: TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            itemCount: _products.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (_, i) {
                              final p = _products[i];
                              final imageUrl =
                                  ImageUrlHelper.resolveLogoUrl(p.imagePath) ??
                                      '';
                              final isOut = p.stock <= 0;
                              final isLow = !isOut && p.stock <= p.minThreshold;
                              final badgeBg = isOut
                                  ? const Color(0xFFFEF3F2)
                                  : (isLow
                                      ? const Color(0xFFFFFAEB)
                                      : const Color(0xFFECFDF3));
                              final badgeFg = isOut
                                  ? const Color(0xFFB42318)
                                  : (isLow
                                      ? const Color(0xFFB54708)
                                      : const Color(0xFF027A48));
                              final badgeText = isOut
                                  ? 'Out of Stock'
                                  : (isLow
                                      ? 'Low: ${p.stock} left'
                                      : '${p.stock} In Stock');

                              return Material(
                                color: AppColors.surfaceWhite,
                                elevation: 1,
                                borderRadius: BorderRadius.circular(14),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            child: Container(
                                              width: 64,
                                              height: 64,
                                              color: const Color(0xFFF1F5F9),
                                              child: imageUrl.isNotEmpty
                                                  ? Image.network(
                                                      imageUrl,
                                                      fit: BoxFit.cover,
                                                      errorBuilder:
                                                          (_, __, ___) =>
                                                              const Icon(
                                                        Icons.inventory_2_outlined,
                                                        color: Color(0xFF94A3B8),
                                                      ),
                                                    )
                                                  : const Icon(
                                                      Icons.inventory_2_outlined,
                                                      color: Color(0xFF94A3B8),
                                                    ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        p.name,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                          color:
                                                              AppColors.textMain,
                                                          fontSize: 15,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    ),
                                                    Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 8,
                                                        vertical: 3,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: badgeBg,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(8),
                                                      ),
                                                      child: Text(
                                                        badgeText,
                                                        style: TextStyle(
                                                          color: badgeFg,
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  '${p.category ?? 'General'}  •  ${AppDateUtils.formatINR(p.price, decimals: 0)}',
                                                  style: const TextStyle(
                                                    color: AppColors.textMuted,
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                const SizedBox(height: 8),
                                                Row(
                                                  children: [
                                                    _StockStepperBtn(
                                                      icon: Icons.remove,
                                                      onTap: p.stock > 0
                                                          ? () => _adjustStock(
                                                              p, -1)
                                                          : null,
                                                    ),
                                                    Padding(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 10,
                                                      ),
                                                      child: Text(
                                                        '${p.stock}',
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontSize: 13,
                                                        ),
                                                      ),
                                                    ),
                                                    _StockStepperBtn(
                                                      icon: Icons.add,
                                                      onTap: () =>
                                                          _adjustStock(p, 1),
                                                    ),
                                                    const Spacer(),
                                                    const Text(
                                                      'Store App',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        color: AppColors
                                                            .textMuted,
                                                      ),
                                                    ),
                                                    Switch(
                                                      value: p.isVisible,
                                                      activeColor: const Color(
                                                          0xFF027A48),
                                                      onChanged: (_) =>
                                                          _toggleVisibility(p),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: SizedBox(
                                              height: 34,
                                              child: OutlinedButton.icon(
                                                onPressed: () =>
                                                    _openProductEditor(
                                                        existing: p),
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor:
                                                      AppColors.welcomeTextMain,
                                                  side: const BorderSide(
                                                    color: Color(0xFFCBD5E1),
                                                  ),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                  ),
                                                ),
                                                icon: const Icon(
                                                  Icons.edit_outlined,
                                                  size: 14,
                                                ),
                                                label: const Text(
                                                  'Edit',
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          SizedBox(
                                            height: 34,
                                            child: OutlinedButton.icon(
                                              onPressed: () =>
                                                  _deleteProduct(p),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor:
                                                    const Color(0xFFB42318),
                                                backgroundColor:
                                                    const Color(0xFFFEF3F2),
                                                side: const BorderSide(
                                                  color: Color(0xFFFECDCA),
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                              ),
                                              icon: const Icon(
                                                Icons.delete_outline,
                                                size: 14,
                                              ),
                                              label: const Text(
                                                'Delete',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _StockStepperBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _StockStepperBtn({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFCBD5E1)),
        ),
        child: Icon(
          icon,
          size: 16,
          color: onTap == null ? const Color(0xFFCBD5E1) : AppColors.textMain,
        ),
      ),
    );
  }
}

/// Full-screen Add / Edit POS Product page matching gymstack.in `AllProducts.jsx`.
class ProductEditorScreen extends StatefulWidget {
  final Product? existing;

  const ProductEditorScreen({super.key, this.existing});

  @override
  State<ProductEditorScreen> createState() => _ProductEditorScreenState();
}

class _ProductEditorScreenState extends State<ProductEditorScreen> {
  static const List<String> _categories = [
    'Supplements',
    'Merchandise',
    'Accessories',
    'Gym Equipment',
    'Beverages',
    'Others',
  ];

  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _stockCtrl;
  late final TextEditingController _thresholdCtrl;
  late String _category;
  late bool _visibleToMembers;
  String? _pickedImagePath;
  bool _saving = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _priceCtrl = TextEditingController(
      text: e != null ? e.price.toStringAsFixed(0) : '',
    );
    _stockCtrl = TextEditingController(text: e != null ? '${e.stock}' : '10');
    _thresholdCtrl = TextEditingController(
      text: e != null ? '${e.minThreshold}' : '5',
    );
    _category = (e?.category != null && _categories.contains(e!.category))
        ? e.category!
        : _categories.first;
    _visibleToMembers = e?.isVisible ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    _thresholdCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take a Photo'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 80,
    );
    if (picked != null && mounted) {
      setState(() => _pickedImagePath = picked.path);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final name = _nameCtrl.text.trim();
    final price = double.tryParse(_priceCtrl.text.trim()) ?? -1;
    final stock = int.tryParse(_stockCtrl.text.trim()) ?? -1;
    final threshold = int.tryParse(_thresholdCtrl.text.trim()) ?? 5;

    if (price < 0 || stock < 0) {
      setState(() {
        _errorMsg = 'Please enter valid non-negative price and stock numbers.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _errorMsg = null;
    });

    try {
      if (widget.existing != null) {
        await ApiService.instance.updateProduct(
          id: widget.existing!.id,
          name: name,
          category: _category,
          stock: stock,
          price: price,
          minThreshold: threshold < 0 ? 5 : threshold,
          isVisibleToMembers: _visibleToMembers,
          imageFilePath: _pickedImagePath,
        );
      } else {
        await ApiService.instance.createProduct(
          name: name,
          category: _category,
          stock: stock,
          price: price,
          minThreshold: threshold < 0 ? 5 : threshold,
          isVisibleToMembers: _visibleToMembers,
          imageFilePath: _pickedImagePath,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorMsg = ApiService.extractError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    final existingImgUrl = widget.existing != null
        ? (ImageUrlHelper.resolveLogoUrl(widget.existing!.imagePath) ?? '')
        : '';

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          tooltip: 'Back',
          onPressed: _saving ? null : () => Navigator.of(context).maybePop(false),
        ),
        title: Text(isEditing ? 'Edit Product' : 'Add Product'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_errorMsg != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFECDCA)),
                  ),
                  child: Text(
                    _errorMsg!,
                    style: const TextStyle(
                      color: Color(0xFFB42318),
                      fontSize: 12.5,
                    ),
                  ),
                ),
              Material(
                color: Colors.white,
                elevation: 1,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Product Image Picker
                      Center(
                        child: InkWell(
                          onTap: _saving ? null : _pickImage,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFFD0D5DD)),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(13),
                              child: _pickedImagePath != null
                                  ? Image.file(
                                      File(_pickedImagePath!),
                                      fit: BoxFit.cover,
                                    )
                                  : (existingImgUrl.isNotEmpty
                                      ? Image.network(
                                          existingImgUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              _buildPhotoPlaceholder(),
                                        )
                                      : _buildPhotoPlaceholder()),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton.icon(
                          onPressed: _saving ? null : _pickImage,
                          icon: const Icon(Icons.photo_camera_outlined, size: 16),
                          label: const Text('Select Product Photo'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Product Name *',
                          hintText: 'e.g., Whey Protein Isolate 1kg',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Product name is required'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        value: _category,
                        decoration: const InputDecoration(
                          labelText: 'Category *',
                        ),
                        items: _categories
                            .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _category = v);
                        },
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _priceCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Price (₹) *',
                                prefixText: '₹ ',
                              ),
                              validator: (v) {
                                final p = double.tryParse(v?.trim() ?? '');
                                if (p == null || p < 0) return 'Invalid price';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _stockCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Stock Qty *',
                              ),
                              validator: (v) {
                                final s = int.tryParse(v?.trim() ?? '');
                                if (s == null || s < 0) return 'Invalid stock';
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _thresholdCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Low Stock Alert Threshold',
                          hintText: 'Default: 5',
                        ),
                      ),
                      const SizedBox(height: 10),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Visible in Member Store App',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: const Text(
                          'Members can browse and send purchase requests for this item.',
                          style: TextStyle(fontSize: 11.5),
                        ),
                        value: _visibleToMembers,
                        activeColor: const Color(0xFF027A48),
                        onChanged: (v) => setState(() => _visibleToMembers = v),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.welcomeTextMain,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.add_business_outlined, size: 19),
                  label: Text(
                    isEditing ? 'Save Product Changes' : 'Add Product to Catalog',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoPlaceholder() {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_a_photo_outlined, size: 30, color: Color(0xFF94A3B8)),
        SizedBox(height: 4),
        Text(
          'Product Image',
          style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
        ),
      ],
    );
  }
}
