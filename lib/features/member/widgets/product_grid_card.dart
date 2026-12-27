import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/network/api_service.dart';
import '../../../core/services/member_cart_service.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/image_url_helper.dart';
import '../../../data/models/models.dart';
import '../../shared/widgets/status_alert_dialog.dart';
import '../checkout_summary_screen.dart';
import '../product_detail_screen.dart';

/// Amazon-style 2-column grid of gym products.
class AmazonProductGrid extends StatelessWidget {
  final List<Product> products;
  final int memberId;
  final bool shrinkWrap;
  final ScrollPhysics? physics;
  final EdgeInsetsGeometry padding;

  const AmazonProductGrid({
    super.key,
    required this.products,
    required this.memberId,
    this.shrinkWrap = false,
    this.physics,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            'No products available right now.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: MemberCartService.instance,
      builder: (context, _) {
        return GridView.builder(
          shrinkWrap: shrinkWrap,
          physics: physics,
          padding: padding,
          itemCount: products.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            mainAxisExtent: 298,
          ),
          itemBuilder: (context, index) {
            return AmazonProductCard(
              product: products[index],
              memberId: memberId,
            );
          },
        );
      },
    );
  }
}

class AmazonProductCard extends StatefulWidget {
  final Product product;
  final int memberId;

  const AmazonProductCard({
    super.key,
    required this.product,
    required this.memberId,
  });

  @override
  State<AmazonProductCard> createState() => _AmazonProductCardState();
}

class _AmazonProductCardState extends State<AmazonProductCard> {
  bool _sendingRequest = false;

  Future<void> _sendDirectRequest() async {
    if (_sendingRequest || widget.product.stock <= 0) return;
    setState(() => _sendingRequest = true);
    try {
      final res = await MemberCartService.instance.submitProductRequest(
        memberId: widget.memberId,
        items: [CartItem(product: widget.product, quantity: 1)],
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

  void _openDetail() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductDetailScreen(
          product: widget.product,
          memberId: widget.memberId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final imgUrl = ImageUrlHelper.resolve(product.imagePath);
    final inStock = product.stock > 0;
    final inCartQty = MemberCartService.instance.quantityFor(product.id);

    return Material(
      color: AppColors.surfaceWhite,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _openDetail,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFEAECF0)),
          ),
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product Image + Stock/Cart Badges
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: double.infinity,
                      height: 112,
                      color: const Color(0xFFF8FAFC),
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
                  ),
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: inStock
                            ? const Color(0xFFECFDF3)
                            : const Color(0xFFFEF3F2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        inStock ? 'IN STOCK' : 'OUT',
                        style: TextStyle(
                          color: inStock
                              ? const Color(0xFF027A48)
                              : const Color(0xFFB42318),
                          fontSize: 8,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  if (inCartQty > 0)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$inCartQty',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              // Product Title
              SizedBox(
                height: 34,
                child: Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textMain,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              // Price & Stock count
              Row(
                children: [
                  Text(
                    AppDateUtils.formatINR(product.price.toInt(), decimals: 0),
                    style: const TextStyle(
                      color: AppColors.primaryBlueDark,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  if (inStock)
                    Text(
                      '${product.stock} left',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                ],
              ),
              const Spacer(),
              // Add to Cart Button
              SizedBox(
                width: double.infinity,
                height: 32,
                child: ElevatedButton(
                  onPressed: inStock
                      ? () {
                          MemberCartService.instance.addProduct(product);
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text('${product.name} added to cart'),
                                duration: const Duration(seconds: 2),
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
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    !inStock
                        ? 'OUT OF STOCK'
                        : (inCartQty > 0
                            ? 'ADD MORE ($inCartQty)'
                            : 'ADD TO CART'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              // Direct Send Request Button
              SizedBox(
                width: double.infinity,
                height: 30,
                child: OutlinedButton(
                  onPressed:
                      (inStock && !_sendingRequest) ? _sendDirectRequest : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF344054),
                    side: const BorderSide(color: Color(0xFFD0D5DD)),
                    minimumSize: const Size(0, 30),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _sendingRequest
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text(
                          'SEND REQUEST',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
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
}

/// Clean Cart Summary Bar with visible Checkout button opening CheckoutSummaryScreen.
class CartSummaryBar extends StatelessWidget {
  final int memberId;

  const CartSummaryBar({super.key, required this.memberId});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: MemberCartService.instance,
      builder: (context, _) {
        final totalCount = MemberCartService.instance.totalCount;
        if (totalCount <= 0) return const SizedBox.shrink();

        final totalAmount = MemberCartService.instance.totalAmount;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: const BoxDecoration(
            color: AppColors.cartSummaryBg,
            border: Border(
              top: BorderSide(color: Color(0xFFDBEAFE)),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'TOTAL VALUE ($totalCount ${totalCount == 1 ? 'ITEM' : 'ITEMS'})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppDateUtils.formatINR(totalAmount.toInt(), decimals: 0),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.primaryBlueDark,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CheckoutSummaryScreen(memberId: memberId),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.warningYellow,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.shopping_bag_outlined, size: 17),
                label: const Text(
                  'CHECKOUT',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
