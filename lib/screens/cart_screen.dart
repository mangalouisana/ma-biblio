import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../models/cart_item.dart';
import '../services/api_service.dart';
import '../services/payment_service.dart';
import '../widgets/papyrus_app_bar.dart';

class CartScreen extends StatefulWidget {
  final List<CartItem> items;

  const CartScreen({super.key, required this.items});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late List<CartItem> _cartItems;
  final PaymentService _paymentService = PaymentService();
  final ApiService _apiService = ApiService();
  bool _isProcessingPayment = false;

  @override
  void initState() {
    super.initState();
    _cartItems = List<CartItem>.from(widget.items);
  }

  double get _totalAmount {
    return _cartItems.fold(0.0, (sum, item) => sum + item.subtotal);
  }

  void _incrementQuantity(int index) {
    final current = _cartItems[index];
    if (current.quantity >= current.product.stock) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Stock maximum atteint pour cet article.'),
          backgroundColor: AppColors.darkMoka,
        ),
      );
      return;
    }

    setState(() {
      _cartItems[index] = current.copyWith(quantity: current.quantity + 1);
    });
  }

  void _decrementQuantity(int index) {
    final current = _cartItems[index];
    setState(() {
      if (current.quantity > 1) {
        _cartItems[index] = current.copyWith(quantity: current.quantity - 1);
      } else {
        _cartItems.removeAt(index);
      }
    });
  }

  void _removeItem(int index) {
    setState(() {
      _cartItems.removeAt(index);
    });
  }

  Future<void> _handleCheckout() async {
    if (_cartItems.isEmpty || _isProcessingPayment) return;

    setState(() => _isProcessingPayment = true);
    try {
      final paymentIntentId = await _paymentService.processPayment(
        amountTnd: _totalAmount,
      );

      await _apiService.createOrder(
        items: _cartItems,
        totalAmount: _totalAmount,
        paymentIntentId: paymentIntentId,
      );

      if (!mounted) return;
      setState(() => _cartItems.clear());

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Paiement confirmé et commande enregistrée !'),
          backgroundColor: AppColors.moka,
        ),
      );
    } on PaymentException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.darkMoka),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.darkMoka),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Paiement annulé ou interrompu.'),
          backgroundColor: AppColors.darkMoka,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessingPayment = false);
      }
    }
  }

  Widget _buildItemThumbnail(CartItem item) {
    final imageUrl = item.product.imageUrl;
    if (imageUrl.isEmpty) {
      return const Icon(Icons.menu_book_rounded, color: AppColors.moka);
    }
    if (imageUrl.startsWith('http')) {
      return Image.network(
        imageUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            const Icon(Icons.broken_image_outlined, color: AppColors.moka),
      );
    }
    return Image.asset(
      imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) =>
          const Icon(Icons.inventory_2_outlined, color: AppColors.moka),
    );
  }

  @override
  void dispose() {
    _paymentService.dispose();
    _apiService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.pop(context, _cartItems);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.parchemin,
        appBar: PapyrusAppBar(
          title: 'Mon Panier',
          actions: [
            IconButton(
              icon: const Icon(Icons.check),
              tooltip: 'Enregistrer et revenir',
              onPressed: () => Navigator.pop(context, _cartItems),
            ),
          ],
        ),
        body: _cartItems.isEmpty
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.shopping_bag_outlined,
                      size: 64,
                      color: AppColors.beigeClair,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Votre panier est vide.',
                      style: TextStyle(
                        fontFamily: 'Serif',
                        fontSize: 18,
                        color: AppColors.darkMoka,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.moka,
                        foregroundColor: AppColors.parchemin,
                      ),
                      onPressed: () => Navigator.pop(context, _cartItems),
                      child: const Text('Retour au catalogue'),
                    ),
                  ],
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _cartItems.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = _cartItems[index];
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.beigeClair),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  width: 68,
                                  height: 68,
                                  color: AppColors.grisFond,
                                  child: _buildItemThumbnail(item),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.product.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily: 'Serif',
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.darkMoka,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${item.subtotal.toStringAsFixed(2)} TND',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.moka,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                      color: AppColors.moka,
                                    ),
                                    onPressed: () => _decrementQuantity(index),
                                  ),
                                  Text(
                                    '${item.quantity}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.darkMoka,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.add_circle_outline,
                                      color: AppColors.moka,
                                    ),
                                    onPressed: () => _incrementQuantity(index),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.redAccent,
                                    ),
                                    onPressed: () => _removeItem(index),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    decoration: const BoxDecoration(
                      color: AppColors.moka,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total estimé',
                                style: TextStyle(
                                  color: AppColors.beigeClair,
                                  fontSize: 15,
                                ),
                              ),
                              Text(
                                '${_totalAmount.toStringAsFixed(2)} TND',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Serif',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            height: 48,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.beigeClair,
                                foregroundColor: AppColors.darkMoka,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(28),
                                ),
                              ),
                              onPressed: _isProcessingPayment
                                  ? null
                                  : _handleCheckout,
                              child: _isProcessingPayment
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.darkMoka,
                                      ),
                                    )
                                  : const Text(
                                      'Passer la commande',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
