import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/design/tokens.dart';

/// Shows the organizer how many tickets have actually been QR-verified at the
/// door versus how many were purchased. Sits alongside `TicketSalesWidget`
/// on the event detail page so the organizer can monitor real attendance in
/// near real-time.
///
/// "Verified" = the QR code on a ticket has been scanned at the door
/// (`used == true` on the ticket doc). "Purchased" = total quantity sold
/// regardless of whether the holder showed up.
class TicketCheckInsWidget extends StatefulWidget {
  final EventModel event;

  const TicketCheckInsWidget({required this.event, super.key});

  @override
  State<TicketCheckInsWidget> createState() => _TicketCheckInsWidgetState();
}

class _TicketCheckInsWidgetState extends State<TicketCheckInsWidget> {
  int _purchased = 0;
  int _verified = 0;
  bool _isLoading = true;
  // One [purchased, verified] pair per ticket tier so the breakdown row
  // shows tier-specific check-in progress.
  final List<(int, int)> _byTier = [];

  @override
  void initState() {
    super.initState();
    _fetchCheckInStats();
  }

  Future<void> _fetchCheckInStats() async {
    try {
      // For each ticket tier, fetch sum(quantity) twice: once for everything
      // sold, once filtered to `used == true`. Aggregation queries keep this
      // cheap regardless of how many ticket docs exist.
      final futures = List.generate(widget.event.tickets.length, (index) async {
        final base = FirebaseFirestore.instance
            .collectionGroup('tickets')
            .where(Filter.and(
              Filter('event.id', isEqualTo: widget.event.id),
              Filter('ticket_id', isEqualTo: index.toString()),
            ));

        final purchasedAgg = await base.aggregate(sum('quantity')).get();
        final verifiedAgg = await base
            .where('used', isEqualTo: true)
            .aggregate(sum('quantity'))
            .get();

        return (
          purchasedAgg.getSum('quantity')?.toInt() ?? 0,
          verifiedAgg.getSum('quantity')?.toInt() ?? 0,
        );
      });

      final results = await Future.wait(futures);
      final totalPurchased = results.fold(0, (a, b) => a + b.$1);
      final totalVerified = results.fold(0, (a, b) => a + b.$2);

      if (!mounted) return;
      setState(() {
        _purchased = totalPurchased;
        _verified = totalVerified;
        _byTier
          ..clear()
          ..addAll(results);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Ticket check-in fetch failed: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox.shrink();
    }

    // Progress bar fills as a fraction of purchased — capped at 1.0 so a
    // misconfigured doc with `used==true` but quantity > sold can't push it
    // past 100%. When nothing's been purchased, the bar stays empty.
    final progress = _purchased == 0
        ? 0.0
        : (_verified / _purchased).clamp(0.0, 1.0);
    final percentLabel = _purchased == 0
        ? '0%'
        : '${(progress * 100).toStringAsFixed(0)}%';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.glassBorder),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          // ── Header ──
          Row(
            children: [
              const Icon(Icons.qr_code_scanner_rounded,
                  size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              const Text(
                'QR Check-ins',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                percentLabel,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),

          // ── Progress bar + summary ──
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 8,
                width: double.infinity,
                child: LinearProgressIndicator(
                  value: progress,
                  color: AppColors.primary,
                  backgroundColor: AppColors.secondary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '$_verified verified',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '$_purchased purchased',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // ── Per-tier breakdown ──
          // Only show the divider + breakdown when there are multiple tiers,
          // otherwise the headline numbers above are already self-explanatory.
          if (widget.event.tickets.length > 1) ...[
            const Divider(color: AppColors.divider, height: 1),
            ...List.generate(widget.event.tickets.length, (index) {
              final tier = widget.event.tickets[index];
              final (purchased, verified) =
                  index < _byTier.length ? _byTier[index] : (0, 0);
              // Ticket model only has `description` (free-text label) and
              // `price`. Prefer the description; fall back to a generated
              // "Tier N" label so the row never renders blank.
              final label = tier.description.isNotEmpty
                  ? tier.description
                  : 'Tier ${index + 1}';
              return _statRow(label, '$verified / $purchased');
            }),
          ],
        ],
      ),
    );
  }

  Widget _statRow(String label, String value) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 16),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}
