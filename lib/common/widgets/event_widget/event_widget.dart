import 'package:flutter/material.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/features/my_events/event_detail/widgets/event_budget_widget.dart';
import 'package:spectraven/features/my_events/event_detail/widgets/event_guest_widget.dart';
import 'package:spectraven/features/my_events/event_detail/widgets/ticket_sales_widget.dart';
class EventWidget extends StatelessWidget {
  final EventModel event;
  final bool isEditable;
  const EventWidget({required this.event, this.isEditable = true, super.key});

  @override
  Widget build(BuildContext context) {
    return Card.outlined(
        color: ColorConstants.backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 5,
        child: Padding(
          padding: EdgeInsetsGeometry.all(16),
          child: Column(
            spacing: 12,
            children: [
              if (event.visibility == "private")
                EventGuestWidget(event: event, forDashboard: true)
              else if (event.payType != 'Free')
                TicketSalesWidget(event: event, forDashboard: true)
            ],
          ),
        ));
  }
}
