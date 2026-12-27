import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/services/member_cart_service.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/image_url_helper.dart';
import '../../data/models/models.dart';
import '../shared/widgets/status_alert_dialog.dart';
import 'checkout_summary_screen.dart';

/// Amazon-inspired Product Detail page with quantity picker, Add to Cart,
/// and direct Send Request to Gym Owner actions.
class ProductDetailScreen extends StatefulWidget {
  final Product product;
  final int memberId;

  const ProductDetailScreen({
    super.key,
    required this.product,
    required this.memberId,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _quantity = 1;
  bool _sendingRequest = false;

  void _increment() {
    final maxStock = widget.product.stock > 0 ? widget.product.stock : 99;
    if (_quantity < maxStock) {
      setState(() => _quantity += 1);
    }
  }

  void _decrement() {
    if (_quantity > 1) {
      setState(() => _quantity -= 1);
    }
  }

  Future<void> _sendDirectRequest() async {
    if (_sendingRequest || widget.product.stock <= 0) return;
    setState(() => _sendingRequest = true);
    try {
      final res = await MemberCartService.instance.submitProductRequest(
        memberId: widget.memberId,
        items: [CartItem(product: widget.product, quantity: _quantity)],
      );
      if (!mounted) return;
      setState(() => _sendingRequest = false);
      await showStatusAlertDialog(
        context,
        title: res.success ? 'Request Sent to Gym Owner' : 'Request Failed',
        message: res.message ??
            (res.success
                ? 'Your product purchase request has been sent to the gym owner as a notification!'
                : 'Could not submit product request.'),
        isSuccess: res.success,
        fullScreen: true,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _sendingRequest = false);
      await showStatusAlertDialog(
        context,
        title: 'Connection Error',
        message: ApiService.extractError(
          e,
          fallback: 'Unable to send request right now.',
        ),
        isSuccess: false,
        fullScreen: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final imgUrl = ImageUrlHelper.resolve(product.imagePath);
    final inStock = product.stock > 0;
    final lineTotal = (product.price * _quantity).toInt();

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          product.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          AnimatedBuilder(
            animation: MemberCartService.instance,
            builder: (context, _) {
              final count = MemberCartService.instance.totalCount;
              return IconButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          CheckoutSummaryScreen(memberId: widget.memberId),
                    ),
                  );
                },
                icon: Badge(
                  isLabelVisible: count > 0,
                  label: Text('$count'),
                  child: const Icon(Icons.shopping_cart_outlined),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Hero Image
            Container(
              width: double.infinity,
              height: 250,
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFEAECF0)),
              ),
              clipBehavior: Clip.antiAlias,
              child: imgUrl != null
                  ? CachedNetworkImage(
                      imageUrl: imgUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Image.asset(
                        'assets/images/welcome_hero.png',
                        fit: BoxFit.cover,
                      ),
                      errorWidget: (_, __, ___) => Image.asset(
                        'assets/images/welcome_hero.png',
                        fit: BoxFit.cover,
                      ),
                    )
                  : Image.asset(
                      'assets/images/welcome_hero.png',
                      fit: BoxFit.cover,
                    ),
            ),
            const SizedBox(height: 16),

            // Title, Price & Stock Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFEAECF0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentBlue,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          (product.category != null &&
                                  product.category!.trim().isNotEmpty)
                              ? product.category!.toUpperCase()
                              : 'GYM ESSENTIALS',
                          style: const TextStyle(
                            color: AppColors.primaryBlue,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: inStock
                              ? const Color(0xFFECFDF3)
                              : const Color(0xFFFEF3F2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          inStock
                              ? 'In Stock (${product.stock} available)'
                              : 'Out of Stock',
                          style: TextStyle(
                            color: inStock
                                ? const Color(0xFF027A48)
                                : const Color(0xFFB42318),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    product.name,
                    style: const TextStyle(
                      color: AppColors.textMain,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppDateUtils.formatINR(product.price.toInt(), decimals: 0),
                    style: const TextStyle(
                      color: AppColors.primaryBlueDark,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Divider(height: 1, color: Color(0xFFEAECF0)),
                  const SizedBox(height: 14),
                  const Text(
                    'About this product',
                    style: TextStyle(
                      color: AppColors.textMain,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    (product.description != null &&
                            product.description!.trim().isNotEmpty)
                        ? product.description!
                        : 'Available directly through your GymStack counter. Add to cart to bundle multiple items or tap Send Request to notify your gym owner right away.',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Quantity Selector Card
            if (inStock)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceWhite,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFEAECF0)),
                ),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Quantity',
                          style: TextStyle(
                            color: AppColors.textMain,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Subtotal: ${AppDateUtils.formatINR(lineTotal, decimals: 0)}',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    _QtyButton(
                      icon: Icons.remove,
                      onTap: _quantity > 1 ? _decrement : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        '$_quantity',
                        style: const TextStyle(
                          color: AppColors.textMain,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    _QtyButton(
                      icon: Icons.add,
                      onTap: _quantity < product.stock ? _increment : null,
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 24),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: AppColors.surfaceWhite,
            border: Border(top: BorderSide(color: Color(0xFFEAECF0))),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: inStock
                      ? () {
                          MemberCartService.instance.addProduct(
                            product,
                            quantity: _quantity,
                          );
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Added $_quantity × ${product.name} to cart',
                                ),
                                action: SnackBarAction(
                                  label: 'Checkout',
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => CheckoutSummaryScreen(
                                          memberId: widget.memberId,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            );
                        }
                      : null,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    foregroundColor: AppColors.primaryBlue,
                    side: const BorderSide(color: AppColors.primaryBlue),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.add_shopping_cart, size: 18),
                  label: const Text(
                    'Add to Cart',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed:
                      (inStock && !_sendingRequest) ? _sendDirectRequest : null,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    backgroundColor: AppColors.warningYellow,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: _sendingRequest
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_outlined, size: 18),
                  label: const Text(
                    'Send Request',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _QtyButton({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: onTap != null
              ? AppColors.backgroundLight
              : AppColors.badgeNeutralBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFD0D5DD)),
        ),
        child: Icon(
          icon,
          size: 18,
          color: onTap != null ? AppColors.textMain : AppColors.textMuted,
        ),
      ),
    );
  }
}
