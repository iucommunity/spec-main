import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/helpers/app_helper.dart';

import 'package:spectraven/core/constants/ui_constants.dart';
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
        AggregateQuerySnapshot? result1;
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
          result1?.getSum('quantity')?.toInt() ?? 0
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
          totalUSDC += results[i].$2 * (widget.event.tickets[i].price ?? 0);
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
      return Container();
    }

    return Card.outlined(
        margin: EdgeInsets.zero,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 3,
        child: Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text("Ticket Sales", style: TextStyles.h5),
              const SizedBox(height: 4),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(ticketsSold.toString(),
                    style: TextStyles.h4
                        .copyWith(color: ColorConstants.primaryBlue)),
                const SizedBox(width: 4),
                Text("Tickets Sold",
                    style: TextStyles.text
                        .copyWith(color: ColorConstants.neutral2)),
                const Spacer(),
                const Text("/", style: TextStyle(color: Colors.white)),
                const Spacer(),
                Text(
                    widget.event.tickets
                        .fold(0, (prev, ele) => prev + ele.quantity)
                        .toString(),
                    style: TextStyles.h4
                        .copyWith(color: ColorConstants.primaryBlue)),
                const SizedBox(width: 4),
                Text("Total Tickets",
                    style: TextStyles.text
                        .copyWith(color: ColorConstants.neutral2))
              ]),
              const SizedBox(height: 4),
              if (!widget.forDashboard)
                Column(children: [
                  /// 👇 Display ticket-wise breakdown
                  ...List.generate(widget.event.tickets.length, (index) {
                    final ticket = widget.event.tickets[index];
                    final sold = ticketsSoldByType.length > index
                        ? ticketsSoldByType[index]
                        : 0;

                    return Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                              AppHelper.priceToStringByType(
                                  ticket.price!, widget.event.payType!),
                              style: TextStyles.text
                                  .copyWith(color: ColorConstants.neutral2)),
                          // const Icon(Icons.close, color: Colors.white),
                          const Spacer(),
                          Text(sold.toString(),
                              style: TextStyles.h4
                                  .copyWith(color: ColorConstants.primaryBlue)),
                          const SizedBox(width: 4),
                          Text("Sold",
                              style: TextStyles.text
                                  .copyWith(color: ColorConstants.neutral2)),
                          const SizedBox(width: 16),
                          const Text("/",
                              style: TextStyle(color: Colors.white)),
                          const SizedBox(width: 16),
                          Text(ticket.quantity.toString(),
                              style: TextStyles.h4
                                  .copyWith(color: ColorConstants.primaryBlue)),
                          const SizedBox(width: 4),
                          Text("Total",
                              style: TextStyles.text
                                  .copyWith(color: ColorConstants.neutral2))
                        ]);
                  }),
                  Divider(color: Colors.white54),
                  Row(children: [
                    Text("Total Revenue", style: TextStyles.h5),
                    const Spacer(),
                    Text("\$${AppHelper.formatDouble(totalFiat)}",
                        style: TextStyles.h4
                            .copyWith(color: ColorConstants.primaryBlue)),
                    const SizedBox(width: 16),
                    Row(
                      children: [
                        Text(AppHelper.formatDouble(totalUSDC),
                            style: TextStyles.h4
                                .copyWith(color: ColorConstants.primaryBlue)),
                        const SizedBox(width: 4),
                        Text("USDC",
                            style: TextStyles.text
                                .copyWith(color: ColorConstants.neutral2)),
                      ],
                    ),
                  ])
                ])
            ])));
  }
}
