
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';

class ContactCard extends StatelessWidget {
  final Contact contact;
  final Contact selected;
  final VoidCallback onSelected;
  const ContactCard(
      {required this.contact,
      required this.selected,
      required this.onSelected,
      super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        onTap: onSelected,
        child: Container(
            padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 20),
            decoration: BoxDecoration(
                color: contact == selected
                    ? ColorConstants.primaryBlue
                    : const Color(0x8C232323),
                borderRadius: const BorderRadius.all(Radius.circular(24))),
            child: Row(children: [
              contact.thumbnail != null
                  ? CircleAvatar(
                      backgroundImage: MemoryImage(contact.thumbnail!))
                  : const CircleAvatar(
                      backgroundColor: Color(0xFF494949),
                    ),
              const SizedBox(width: 12),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text("${contact.name.first} ${contact.name.last}",
                    style: TextStyles.h4),
                Text(contact.phones.isEmpty ? '' : contact.phones.first.number,
                    style: TextStyles.textSmall.copyWith(
                        color: contact == selected
                            ? null
                            : ColorConstants.primaryBlue)),
              ])
            ])));
  }
}
