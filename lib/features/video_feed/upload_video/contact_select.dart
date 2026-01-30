import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/components/gradient_button.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/components/new/my_button.dart';

import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/models/contact_model.dart';
import 'package:spectraven/features/chat_contacts/widget/chat_contact_item.dart';
import 'package:flutter/material.dart';

class ContactSelect extends StatefulWidget {
  const ContactSelect({super.key});

  @override
  _ContactSelectState createState() => _ContactSelectState();
}

class _ContactSelectState extends State<ContactSelect> {
  Future<QuerySnapshot> future = FirebaseFirestore.instance
      .collection('users')
      .doc(AuthService.me!.uid)
      .collection('contacts')
      .get();
  List<ContactModel> contacts = [];
  List<bool> selected = [];
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Text("Select Contacts", style: TextStyles.h3),
      const SizedBox(height: 32),
      FutureBuilder(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox();
            }
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const NoDataWidget(text: 'No Contacts');
            }
            contacts = snapshot.data!.docs
                .map((doc) => ContactModel.fromMap(doc.data() as Map, doc.id))
                .toList();
            selected = List.filled(contacts.length, false);
            return ConstrainedBox(
                constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.6),
                child: ListView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: contacts.length,
                    itemBuilder: (context, index) {
                      return StatefulBuilder(
                          builder: (context, setStateInternal) {
                        return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: GestureDetector(
                                behavior: HitTestBehavior.translucent,
                                onTap: () {
                                  setStateInternal(() {
                                    selected[index] = !selected[index];
                                  });
                                },
                                child: Stack(children: [
                                  ChatContactItem(
                                      senderName:
                                          "${contacts[index].firstName} ${contacts[index].lastName}",
                                      showBadge: false),
                                  Positioned(
                                      right: 16,
                                      top: 0,
                                      bottom: 0,
                                      child: selected[index]
                                          ? const Icon(
                                              Icons.check_circle_outline,
                                              color: ColorConstants.primaryBlue)
                                          : const SizedBox())
                                ])));
                      });
                    }));
          }),
      const SizedBox(height: 16),
      MyButton(
          buttonText: "Select",
          onPressed: () {
            final result = <ContactModel>[];
            for (int i = 0; i < selected.length; i++) {
              if (selected[i]) {
                result.add(contacts[i]);
              }
            }
            Navigator.pop(context, result);
          })
    ]);
  }
}
