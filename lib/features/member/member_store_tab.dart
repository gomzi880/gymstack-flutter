import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../data/models/models.dart';

/// Exact Flutter replica of `tab_member_store.xml` + `item_member_product.xml` + `MemberStoreAdapter.kt`.
class MemberStoreTab extends StatefulWidget {
  final int memberId;

  const MemberStoreTab({super.key, required this.memberId});

  @override
  State<MemberStoreTab> createState() => _MemberStoreTabState();
}

class _MemberStoreTabState extends State<MemberStoreTab> {
  List<Product> _products = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadStore();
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

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Supplement Store',
            style: TextStyle(
              color: AppColors.textMain,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Request premium supplement products directly from the gym counter',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _loading
                ? const Center(
                    child:
                        CircularProgressIndicator(color: AppColors.primaryBlue),
                  )
                : RefreshIndicator(
                    onRefresh: _loadStore,
                    child: ListView.builder(
                      padding: const EdgeInsets.only(bottom: 80),
                      itemCount: _products.length,
                      itemBuilder: (context, index) {
                        final product = _products[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceWhite,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.borderLight),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      product.name,
                                      style: const TextStyle(
                                        color: AppColors.textMain,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Price: ₹${product.price.toInt()}',
                                      style: const TextStyle(
                                        color: AppColors.primaryBlue,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      product.stock > 0
                                          ? 'Status: In Stock (${product.stock} available)'
                                          : 'Status: Out of Stock',
                                      style: const TextStyle(
                                        color: AppColors.successGreen,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              TextButton(
                                onPressed: product.stock > 0
                                    ? () {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Requested product order: ${product.name}',
                                            ),
                                          ),
                                        );
                                      }
                                    : null,
                                child: const Text(
                                  'Request',
                                  style: TextStyle(
                                    color: AppColors.primaryBlue,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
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
