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
///
/// Implementation note: we use a Firestore SNAPSHOT stream (not a one-shot
/// aggregate) so the widget updates in real time as door scans flip
/// `used` → true. Aggregate queries don't support live listening, so we
/// stream the matching ticket docs and sum locally. The doc count for a
/// single event is small enough that local summation is cheap.
class TicketCheckInsWidget extends StatefulWidget {
  final EventModel event;

  const TicketCheckInsWidget({required this.event, super.key});

  @override
  State<TicketCheckInsWidget> createState() => _TicketCheckInsWidgetState();
}

class _TicketCheckInsWidgetState extends State<TicketCheckInsWidget> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _ticketsStream;

  @override
  void initState() {
    super.initState();
    _ticketsStream = FirebaseFirestore.instance
        .collectionGroup('tickets')
        .where('event.id', isEqualTo: widget.event.id)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _ticketsStream,
      builder: (context, snapshot) {
        // Don't render anything until at least one snapshot arrives so we
        // don't flash a "0 / 0" card on first paint.
        if (!snapshot.hasData) return const SizedBox.shrink();

        final docs = snapshot.data!.docs;

        // Walk every matching ticket doc once and accumulate per-tier
        // purchased / verified counts.
        int purchasedTotal = 0;
        int verifiedTotal = 0;
        final byTierPurchased =
            List<int>.filled(widget.event.tickets.length, 0);
        final byTierVerified =
            List<int>.filled(widget.event.tickets.length, 0);

        for (final doc in docs) {
          final data = doc.data();
          final qty = (data['quantity'] as num?)?.toInt() ?? 0;
          final used = data['used'] == true;
          final tierIdx = int.tryParse('${data['ticket_id'] ?? ''}');

          purchasedTotal += qty;
          if (used) verifiedTotal += qty;

          if (tierIdx != null &&
              tierIdx >= 0 &&
              tierIdx < byTierPurchased.length) {
            byTierPurchased[tierIdx] += qty;
            if (used) byTierVerified[tierIdx] += qty;
          }
        }

        // Progress bar fills as a fraction of purchased — capped at 1.0 so
        // a misconfigured doc with `used==true` but quantity > sold can't
        // push it past 100%. When nothing's been purchased, the bar stays
        // empty.
        final progress = purchasedTotal == 0
            ? 0.0
            : (verifiedTotal / purchasedTotal).clamp(0.0, 1.0);
        final percentLabel = purchasedTotal == 0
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
                        '$verifiedTotal verified',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '$purchasedTotal purchased',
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
              // Only show the divider + breakdown when there are multiple
              // tiers, otherwise the headline numbers above are already
              // self-explanatory.
              if (widget.event.tickets.length > 1) ...[
                const Divider(color: AppColors.divider, height: 1),
                ...List.generate(widget.event.tickets.length, (index) {
                  final tier = widget.event.tickets[index];
                  // Ticket model only has `description` and `price`. Prefer
                  // the description; fall back to a generated "Tier N"
                  // label so the row never renders blank.
                  final label = tier.description.isNotEmpty
                      ? tier.description
                      : 'Tier ${index + 1}';
                  return _statRow(
                    label,
                    '${byTierVerified[index]} / ${byTierPurchased[index]}',
                  );
                }),
              ],
            ],
          ),
        );
      },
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
