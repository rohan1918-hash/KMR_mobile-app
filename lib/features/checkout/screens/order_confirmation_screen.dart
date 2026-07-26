import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../orders/screens/order_detail_screen.dart';

class OrderConfirmationScreen extends StatelessWidget {
  final int orderId;
  final String? orderNumber;
  final bool paymentDone;
  final bool codOrder;
  final bool simulated;

  const OrderConfirmationScreen({
    super.key,
    required this.orderId,
    this.orderNumber,
    this.paymentDone = false,
    this.codOrder = false,
    this.simulated = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              Container(
                width: 90,
                height: 90,
                decoration: const BoxDecoration(
                    color: AppColors.success, shape: BoxShape.circle),
                child: const Icon(Icons.check, color: Colors.white, size: 54),
              ),
              const SizedBox(height: 20),
              const Text('Order Placed!',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(
                codOrder
                    ? 'Your order is confirmed. Pay cash on delivery.'
                    : paymentDone
                        ? 'Payment successful and your order is confirmed.'
                        : 'Your order has been placed.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textGrey, fontSize: 14),
              ),
              if (orderNumber != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text('Order #$orderNumber',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
              if (simulated) ...[
                const SizedBox(height: 12),
                Text('(Dev mode: payment simulated — add Razorpay keys to go live)',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: Colors.orange.shade700)),
              ],
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                        builder: (_) => OrderDetailScreen(orderId: orderId)),
                  ),
                  child: const Text('View Order & Track',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: () => context.go('/home'),
                  child: const Text('Continue Shopping'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
