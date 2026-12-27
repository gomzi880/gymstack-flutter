import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/services/member_cart_service.dart';
import '../../data/models/models.dart';
import 'checkout_summary_screen.dart';
import 'widgets/product_grid_card.dart';

/// Amazon-style 2-column Online Store catalog for members with search & category/price filters.
class MemberStoreTab extends StatefulWidget {
  final int memberId;

  const MemberStoreTab({super.key, required this.memberId});

  @override
  State<MemberStoreTab> createState() => _MemberStoreTabState();
}

class _MemberStoreTabState extends State<MemberStoreTab> {
  static const List<String> _priceFilters = [
    'All Prices',
    'Under ₹500',
    '₹500 - ₹1,500',
    '₹1,500 - ₹3,000',
    'Above ₹3,000',
  ];

  final TextEditingController _searchCtrl = TextEditingController();
  List<Product> _products = [];
  String _searchQuery = '';
  String _selectedCategory = 'All';
  String _selectedPriceFilter = 'All Prices';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadStore();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadStore() async {
    setState(() => _loading = true);
    try {
      final list = widget.memberId > 0
          ? await ApiService.instance.getStoreCatalog(widget.memberId.toString())
          : await ApiService.instance.getProducts();
      if (!mounted) return;
      setState(() {
        _products = list.where((p) => p.isVisible).toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Catalog load error: ${ApiService.extractError(e)}'),
        ),
      );
    }
  }

  List<String> get _availableCategories {
    final cats = <String>{};
    for (final p in _products) {
      final c = p.category?.trim();
      if (c != null && c.isNotEmpty) {
        cats.add(c);
      }
    }
    return ['All', ...cats.toList()..sort()];
  }

  bool _matchesPrice(double price) {
    switch (_selectedPriceFilter) {
      case 'Under ₹500':
        return price < 500;
      case '₹500 - ₹1,500':
        return price >= 500 && price <= 1500;
      case '₹1,500 - ₹3,000':
        return price > 1500 && price <= 3000;
      case 'Above ₹3,000':
        return price > 3000;
      default:
        return true;
    }
  }

  List<Product> get _filteredProducts {
    final q = _searchQuery.trim().toLowerCase();
    return _products.where((p) {
      if (_selectedCategory != 'All' &&
          (p.category ?? '').trim().toLowerCase() !=
              _selectedCategory.toLowerCase()) {
        return false;
      }
      if (!_matchesPrice(p.price)) {
        return false;
      }
      if (q.isNotEmpty) {
        final nameMatch = p.name.toLowerCase().contains(q);
        final catMatch = (p.category ?? '').toLowerCase().contains(q);
        if (!nameMatch && !catMatch) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredProducts;
    final categories = _availableCategories;
    final hasActiveFilters = _searchQuery.trim().isNotEmpty ||
        _selectedCategory != 'All' ||
        _selectedPriceFilter != 'All Prices';

    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Online Store',
                            style: TextStyle(
                              color: AppColors.textMain,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Search products, filter by category or price, and order',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedBuilder(
                      animation: MemberCartService.instance,
                      builder: (context, _) {
                        final count = MemberCartService.instance.totalCount;
                        return InkWell(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => CheckoutSummaryScreen(
                                  memberId: widget.memberId,
                                ),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceWhite,
                              borderRadius: BorderRadius.circular(10),
                              border:
                                  Border.all(color: const Color(0xFFEAECF0)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.shopping_cart_outlined,
                                  size: 18,
                                  color: AppColors.primaryBlue,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '$count',
                                  style: const TextStyle(
                                    color: AppColors.primaryBlueDark,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Search Bar (Product Name or Category)
                TextField(
                  key: const Key('online_store_search_field'),
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: 'Search by product name or category...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // Category & Price Filters
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ...categories.map((cat) {
                        final selected = _selectedCategory == cat;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(cat),
                            selected: selected,
                            selectedColor: AppColors.welcomeTextMain,
                            labelStyle: TextStyle(
                              color:
                                  selected ? Colors.white : AppColors.textMain,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) =>
                                setState(() => _selectedCategory = cat),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ..._priceFilters.map((pf) {
                        final selected = _selectedPriceFilter == pf;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(pf),
                            selected: selected,
                            selectedColor: const Color(0xFF027A48),
                            labelStyle: TextStyle(
                              color:
                                  selected ? Colors.white : AppColors.textMain,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) =>
                                setState(() => _selectedPriceFilter = pf),
                          ),
                        );
                      }),
                      if (hasActiveFilters)
                        TextButton(
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {
                              _searchQuery = '';
                              _selectedCategory = 'All';
                              _selectedPriceFilter = 'All Prices';
                            });
                          },
                          child: const Text(
                            'Reset Filters',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: _loading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primaryBlue,
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadStore,
                          child: filtered.isEmpty
                              ? ListView(
                                  children: [
                                    const SizedBox(height: 50),
                                    Center(
                                      child: Column(
                                        children: [
                                          Icon(
                                            Icons.search_off_rounded,
                                            size: 42,
                                            color: Colors.grey.shade400,
                                          ),
                                          const SizedBox(height: 8),
                                          const Text(
                                            'No matching products found.',
                                            style: TextStyle(
                                              color: AppColors.textMain,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                )
                              : AmazonProductGrid(
                                  products: filtered,
                                  memberId: widget.memberId,
                                  padding: const EdgeInsets.only(bottom: 16),
                                ),
                        ),
                ),
              ],
            ),
          ),
        ),
        CartSummaryBar(memberId: widget.memberId),
      ],
    );
  }
}
