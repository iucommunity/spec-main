import 'package:flutter/material.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/guest_model.dart';
import 'package:spectraven/features/my_events/invitations/widget/custom_badge.dart';

class GuestCard extends StatelessWidget {
  final InvitationModel guest;
  const GuestCard({required this.guest, super.key});

  @override
  Widget build(BuildContext context) {
    return Card.outlined(
        margin: EdgeInsets.zero,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 3,
        child: Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Text("${guest.firstName} ${guest.lastName}",
                        overflow: TextOverflow.fade, style: TextStyles.h4)),
                const SizedBox(width: 12),
                CustomBadge(
                    label: guest.attendingStatus,
                    radius: 4,
                    isActive: true,
                    activeColor: guest.attendingStatus == "Pending"
                        ? const Color(0xFFFFDC25)
                        : guest.attendingStatus == "Attending"
                            ? const Color(0xFF26EF76)
                            : const Color(0xFFF40F39))
              ]),
              const SizedBox(height: 4),
              // Text(guest.phone,
              //     style: TextStyles.textSmall
              //         .copyWith(color: ColorConstants.primaryBlue)),
            ])));
  }
}
