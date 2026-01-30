import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/expandable_text.dart';
import 'package:spectraven/common/components/loading_bar.dart';

import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/common/widgets/slide_widget.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/decoration_model.dart';

import 'package:flutter/material.dart';
import 'dart:async';

class DecorationDetailScreen extends StatefulWidget {
  final String decorationId;
  const DecorationDetailScreen({required this.decorationId, super.key});
  @override
  _DecorationDetailScreenState createState() => _DecorationDetailScreenState();
}

class _DecorationDetailScreenState extends State<DecorationDetailScreen> {
  int selecteddecoration = 0;
  late Stream<DocumentSnapshot> decorationStream;
  late Future<DocumentSnapshot> future;
  bool showFullText = false;
  @override
  void initState() {
    super.initState();
    future = FirebaseFirestore.instance
        .collection('decorations')
        .doc(widget.decorationId)
        .get();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(),
        child: SafeArea(
            child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(24, 24, 24, 0),
                child: FutureBuilder<DocumentSnapshot>(
                    future: future,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const NoDataWidget();
                      }

                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const LoadingOverlay();
                      }

                      final decoration = DecorationModel.fromMap(
                          snapshot.data!.data() as Map<String, dynamic>,
                          snapshot.data!.id);
                      return Column(
                        spacing: 16,
                        children: [
                          SlideWidget(imageUrls: decoration.imageUrls),
                          Column(spacing: 16, children: [
                            Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 8,
                                children: [
                                  Expanded(
                                      child: Text(decoration.title,
                                          softWrap: true,
                                          style: TextStyles.h4)),
                                  Row(spacing: 4, children: [
                                    Text(
                                        decoration.averageRating
                                            .toStringAsFixed(1),
                                        style: TextStyles.textSmall),
                                    const Icon(Icons.star_outline_rounded,
                                        color: ColorConstants.primaryBlue)
                                  ])
                                ]),
                            Row(
                                spacing: 8,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Icon(Icons.money),
                                  Text(
                                      'From  ${NumberFormat.simpleCurrency(name: 'USD').format(decoration.pricePerEvent ?? 0)} / event',
                                      style: TextStyles.text)
                                ]),
                            ExpandableText(
                                text: decoration.description,
                                style: TextStyles.text),
                            _buildDetailSection(decoration),
                            // Row(spacing: 16, children: [
                            //   Expanded(
                            //       child: ActionButton(
                            //           isActive: false,
                            //           buttonText: 'Request A Quote',
                            //           onPressed: () {
                            //             Navigator.pushNamed(
                            //                 context, MyRoutes.requestQuote,
                            //                 arguments: {'email': decoration.email});
                            //           })),
                            //   Expanded(
                            //       child: ActionButton(
                            //           buttonText: 'Send A Message',
                            //           onPressed: () {
                            //             Navigator.pushNamed(
                            //                 context, MyRoutes.sendMessage,
                            //                 arguments: {'email': decoration.email});
                            //           }))
                            // ])
                          ])
                        ],
                      );
                    }))));
  }

  Widget _buildDetailSection(DecorationModel decoration) {
    return Column(
      children: [
        _buildDetailRow(IconlyLight.location, decoration.fullAddress),
        _buildDetailRow(IconlyLight.calling, decoration.phoneNumber),
        _buildDetailRow(Icons.language_sharp, decoration.websiteUrl),
      ],
    );
  }

  Widget _buildDetailRow(IconData icon, String text) {
    return Card.outlined(
        color: ColorConstants.backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 5,
        child: Padding(
          padding: EdgeInsetsGeometry.all(16),
          child: Row(
            children: [
              // Icon(icon, color: isOpen ? Colors.green : Colors.white),
              Icon(icon),
              const SizedBox(width: 16.0),
              Expanded(
                child: Text(text, style: TextStyles.text),
              ),
            ],
          ),
        ));
  }
}
