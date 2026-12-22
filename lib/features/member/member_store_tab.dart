import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/services/member_cart_service.dart';
import '../../data/models/models.dart';
import 'checkout_summary_screen.dart';
import 'widgets/product_grid_card.dart';

/// Amazon-style 2-column supplement & essentials catalog for members.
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
                            'Supplement Store',
                            style: TextStyle(
                              color: AppColors.textMain,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Tap a product for details or send a direct request',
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
                const SizedBox(height: 14),
                Expanded(
                  child: _loading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primaryBlue,
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadStore,
                          child: AmazonProductGrid(
                            products: _products,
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
