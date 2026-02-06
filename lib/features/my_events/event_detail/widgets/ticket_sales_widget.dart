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
  double totalUSDC = 0;

  @override
  void initState() {
    super.initState();
    fetchTicketSales();
  }

  Future<void> fetchTicketSales() async {
    try {
      final futures = List.generate(widget.event.tickets.length, (index) async {
        final quantityQuery = FirebaseFirestore.instance
            .collectionGroup('tickets')
            .where(Filter.and(Filter('event.id', isEqualTo: widget.event.id),
                Filter('ticket_id', isEqualTo: index.toString())))
            .aggregate(sum('quantity'));
        final result = await quantityQuery.get();
        var result1;
        if (!widget.forDashboard) {
          final usdcQuery = FirebaseFirestore.instance
              .collectionGroup('tickets')
              .where(Filter.and(
                  Filter('event.id', isEqualTo: widget.event.id),
                  Filter('ticket_id', isEqualTo: index.toString()),
                  Filter('is_fiat', isEqualTo: false)))
              .aggregate(sum('quantity'));
          result1 = await usdcQuery.get();
        }
        return (
          result.getSum('quantity')?.toInt() ?? 0,
          result1 == null ? 0 : (result1.getSum('quantity')?.toInt() ?? 0)
        );
      });
      if (!widget.forDashboard) {
        FirebaseFirestore.instance
            .collectionGroup('tickets')
            .where(Filter.and(Filter('event.id', isEqualTo: widget.event.id),
                Filter('is_fiat', isEqualTo: true)))
            .aggregate(sum('actual_amount'))
            .get()
            .then((snapshot) {
          if (mounted) {
            setState(() {
              totalFiat = (snapshot.getSum('actual_amount') ?? 0) / 100;
            });
          }
        }, onError: (a, b) {
          print(a);
        });
      }
      final results = await Future.wait(futures);
      final total = results.fold(0, (a, b) => a + b.$1);
      if (!widget.forDashboard) {
        for (int i = 0; i < results.length; i++) {
          totalUSDC += results[i].$2 * widget.event.tickets[i].price;
        }
      }
      if (!mounted) return;
      setState(() {
        ticketsSold = total;
        ticketsSoldByType = results.map((r) => r.$1).toList();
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

    return Container(
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.glassBorder),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ticket Sales',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(
              ticketsSold.toString(),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 4),
            const Text(
              'Tickets Sold',
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
            const Spacer(),
            const Text(
              '/',
              style: TextStyle(color: AppColors.textMuted),
            ),
            const Spacer(),
            Text(
              widget.event.tickets
                  .fold(0, (prev, ele) => prev + ele.quantity)
                  .toString(),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 4),
            const Text(
              'Total Tickets',
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
          ]),
          const SizedBox(height: 4),
          if (!widget.forDashboard)
            Column(children: [
              ...List.generate(widget.event.tickets.length, (index) {
                final ticket = widget.event.tickets[index];
                final sold = ticketsSoldByType.length > index
                    ? ticketsSoldByType[index]
                    : 0;

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          AppHelper.priceToStringByType(
                              ticket.price!, widget.event.payType!),
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          sold.toString(),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'Sold',
                          style: TextStyle(
                              fontSize: 14, color: AppColors.textSecondary),
                        ),
                        const SizedBox(width: 16),
                        const Text(
                          '/',
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                        const SizedBox(width: 16),
                        Text(
                          ticket.quantity.toString(),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'Total',
                          style: TextStyle(
                              fontSize: 14, color: AppColors.textSecondary),
                        ),
                      ]),
                );
              }),
              const Divider(color: AppColors.divider),
              Row(children: [
                const Text(
                  'Total Revenue',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                Text(
                  "\$${AppHelper.formatDouble(totalFiat)}",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 16),
                Row(
                  children: [
                    Text(
                      AppHelper.formatDouble(totalUSDC),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'USDC',
                      style: TextStyle(
                          fontSize: 14, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ]),
            ]),
        ],
      ),
    );
  }
}
