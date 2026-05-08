import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:flutter/material.dart';

class TicketSalesWidget extends StatefulWidget {
  final EventModel event;
  final bool forDashboard;

  const TicketSalesWidget({
    required this.event,
    this.forDashboard = false,
    super.key,
  });

  @override
  TicketSalesWidgetState createState() => TicketSalesWidgetState();
}

class TicketSalesWidgetState extends State<TicketSalesWidget> {
  int ticketsSold = 0;
  bool isLoading = true;
  List<int> ticketsSoldByType = [];
  double totalFiat = 0;

  @override
  void initState() {
    super.initState();
    fetchTicketSales();
  }

  Future<void> fetchTicketSales() async {
    try {
      // Per-tier sold count. The USDC sub-query was dropped along with the
      // blockchain layer — every ticket is FIAT now.
      final futures = List.generate(widget.event.tickets.length, (index) async {
        final quantityQuery = FirebaseFirestore.instance
            .collectionGroup('tickets')
            .where(Filter.and(Filter('event.id', isEqualTo: widget.event.id),
                Filter('ticket_id', isEqualTo: index.toString())))
            .aggregate(sum('quantity'));
        final result = await quantityQuery.get();
        return result.getSum('quantity')?.toInt() ?? 0;
      });

      if (!widget.forDashboard) {
        FirebaseFirestore.instance
            .collectionGroup('tickets')
            .where(Filter('event.id', isEqualTo: widget.event.id))
            .aggregate(sum('actual_amount'))
            .get()
            .then((snapshot) {
          if (mounted) {
            setState(() {
              totalFiat = (snapshot.getSum('actual_amount') ?? 0) / 100;
            });
          }
        }, onError: (a, b) {
          debugPrint('Ticket sales error: $a');
        });
      }
      final results = await Future.wait(futures);
      final total = results.fold(0, (a, b) => a + b);
      if (!mounted) return;
      setState(() {
        ticketsSold = total;
        ticketsSoldByType = results;
        isLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching ticket sales: $e");
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const SizedBox.shrink();
    }

    final totalTickets =
        widget.event.tickets.fold(0, (prev, ele) => prev + ele.quantity);
    final progress =
        totalTickets == 0 ? 0.0 : (ticketsSold / totalTickets).clamp(0.0, 1.0);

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
          const Text(
            'Ticket Sales',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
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
                    '$ticketsSold sold',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '$totalTickets total',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // ── Per-ticket breakdown + revenue ──
          if (!widget.forDashboard) ...[
            const Divider(color: AppColors.divider, height: 1),

            // ── Ticket tiers ──
            ...List.generate(widget.event.tickets.length, (index) {
              final ticket = widget.event.tickets[index];
              final sold = ticketsSoldByType.length > index
                  ? ticketsSoldByType[index]
                  : 0;

              return _buildStatRow(
                AppHelper.priceToStringByType(
                    ticket.price!, widget.event.payType!),
                '$sold / ${ticket.quantity}',
              );
            }),

            const Divider(color: AppColors.divider, height: 1),

            // ── Revenue ──
            const Text(
              'Revenue',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            // USDC row dropped along with the blockchain layer — every
            // ticket is now FIAT (Stripe).
            _buildStatRow(
              'Total',
              '\$${AppHelper.formatDouble(totalFiat)}',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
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
