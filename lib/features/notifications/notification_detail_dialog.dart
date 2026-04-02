import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/design/tokens.dart';

class NotificationDetailDialog extends StatelessWidget {
  final Map<String, dynamic> notificationData;

  const NotificationDetailDialog({
    super.key,
    required this.notificationData,
  });

  @override
  Widget build(BuildContext context) {
    final type = notificationData['type'] as String?;
    final data = notificationData['data'] as Map<String, dynamic>? ?? {};
    final message = notificationData['message'] as String? ?? '';

    final isRefund = type == 'refund';
    final buyerId = data['buyer_id'] as String? ?? '';
    final buyerFirstName = data['buyer_first_name'] as String? ?? '';
    final buyerLastName = data['buyer_last_name'] as String? ?? '';
    final buyerAvatarUrl = data['buyer_avatar_url'] as String? ?? '';
    final eventName = data['event_name'] as String? ?? '';
    final quantity = data['quantity'] ?? 0;
    final price = data['price'];

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Type label
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isRefund
                  ? const Color(0x20FF6B6B)
                  : const Color(0x204ADE80),
              borderRadius: BorderRadius.circular(AppRadii.sm),
            ),
            child: Text(
              isRefund ? 'Refund' : 'Ticket Purchase',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isRefund
                    ? const Color(0xFFFF6B6B)
                    : const Color(0xFF4ADE80),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Buyer info
          if (buyerId.isNotEmpty)
            GestureDetector(
              onTap: () {
                Navigator.pop(context);
                context.push('/browse_profile/$buyerId');
              },
              child: Row(
                children: [
                  AvatarWidget(
                    avatarUrl: buyerAvatarUrl,
                    name: buyerFirstName,
                    radius: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$buyerFirstName $buyerLastName'.trim(),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const Text(
                          'Tap to view profile',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),

          // Details
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.glassFill,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: Column(
              children: [
                _detailRow('Event', eventName),
                const SizedBox(height: 8),
                _detailRow('Tickets', '$quantity'),
                if (price != null) ...[
                  const SizedBox(height: 8),
                  _detailRow('Price', '\$${price.toStringAsFixed(2)} each'),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Message
          Text(
            message,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textMuted,
          ),
        ),
        Flexible(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
