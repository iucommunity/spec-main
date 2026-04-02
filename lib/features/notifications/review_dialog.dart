import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/connectivity_service.dart';
import 'package:spectraven/design/tokens.dart';

class ReviewDialog extends StatefulWidget {
  final String type; // 'event_review' or 'service_review'
  final Map<String, dynamic> data;
  final DocumentReference notificationRef;

  const ReviewDialog({
    super.key,
    required this.type,
    required this.data,
    required this.notificationRef,
  });

  @override
  State<ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<ReviewDialog> {
  int _rating = 0;
  bool _submitting = false;

  String get _title {
    if (widget.type == 'event_review') {
      return widget.data['event_name'] ?? 'Event';
    }
    return widget.data['listing_title'] ?? 'Service';
  }

  String get _subtitle {
    if (widget.type == 'event_review') {
      return 'How was this event?';
    }
    return 'How was this service?';
  }

  Future<void> _submit() async {
    if (_rating == 0 || _submitting) return;
    if (!ConnectivityService.checkAndAlert(context)) return;
    setState(() => _submitting = true);

    try {
      final uid = AuthService.me?.uid;
      if (uid == null) {
        if (mounted) {
          AppHelper.showAlert(
              context: context, content: 'Please sign in to submit a review.');
        }
        return;
      }

      final params = <String, dynamic>{
        'type': widget.type,
        'rating': _rating,
        'notification_path': widget.notificationRef.path,
      };

      if (widget.type == 'event_review') {
        final eventId = widget.data['event_id'] as String?;
        if (eventId == null || eventId.isEmpty) {
          if (mounted) {
            AppHelper.showAlert(
                context: context, content: 'Missing event information.');
          }
          return;
        }
        params['event_id'] = eventId;
      } else {
        final listingId = widget.data['listing_id'] as String?;
        final listingType = widget.data['listing_type'] as String?;
        if (listingId == null || listingId.isEmpty ||
            listingType == null || listingType.isEmpty) {
          if (mounted) {
            AppHelper.showAlert(
                context: context, content: 'Missing service information.');
          }
          return;
        }
        params['listing_id'] = listingId;
        params['listing_type'] = listingType;
      }

      await FirebaseFunctions.instance
          .httpsCallable('submitReview')
          .call(params);

      if (mounted) {
        Navigator.pop(context);
        AppHelper.showAlert(
            context: context, content: 'Thank you for your review!');
      }
    } catch (e) {
      debugPrint('Review error: $e');
      if (mounted) {
        AppHelper.showAlert(
            context: context,
            content: 'Failed to submit review. ${e.toString()}');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
          // Title
          Text(
            _title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Text(
            _subtitle,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),

          // Star rating
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              final starIndex = index + 1;
              return GestureDetector(
                onTap: () => setState(() => _rating = starIndex),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(
                    starIndex <= _rating
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 40,
                    color: starIndex <= _rating
                        ? const Color(0xFFFFB800)
                        : AppColors.textMuted,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 24),

          // Submit button
          GestureDetector(
            onTap: _rating > 0 ? _submit : null,
            child: AnimatedOpacity(
              opacity: _rating > 0 ? 1.0 : 0.4,
              duration: AppDurations.fast,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: AppGradients.primary,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Center(
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Submit Review',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
