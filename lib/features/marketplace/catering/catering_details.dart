import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/expandable_text.dart';
import 'package:spectraven/common/components/loading_bar.dart';

import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/common/widgets/slide_widget.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/catering_model.dart';

import 'package:flutter/material.dart';
import 'dart:async';

class CateringDetailScreen extends StatefulWidget {
  final String cateringId;
  const CateringDetailScreen({required this.cateringId, super.key});
  @override
  _CateringDetailScreenState createState() => _CateringDetailScreenState();
}

class _CateringDetailScreenState extends State<CateringDetailScreen> {
  int selectedCatering = 0;
  late Stream<DocumentSnapshot> cateringStream;
  late Future<DocumentSnapshot> future;
  bool showFullText = false;

  @override
  void initState() {
    super.initState();
    future = FirebaseFirestore.instance
        .collection('caterings')
        .doc(widget.cateringId)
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

                      final catering = CateringModel.fromMap(
                          snapshot.data!.data() as Map<String, dynamic>,
                          snapshot.data!.id);
                      return Column(spacing: 16, children: [
                        SlideWidget(imageUrls: catering.imageUrls),
                        Column(spacing: 16, children: [
                          Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 8,
                              children: [
                                Expanded(
                                    child: Text(catering.title,
                                        softWrap: true, style: TextStyles.h4)),
                                Row(spacing: 4, children: [
                                  Text(
                                      catering.averageRating.toStringAsFixed(1),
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
                                    'From  ${NumberFormat.simpleCurrency(name: 'USD').format(catering.pricePerPerson ?? 0)} / person',
                                    style: TextStyles.text)
                              ]),
                          ExpandableText(
                              text: catering.description,
                              style: TextStyles.text),
                          _buildDetailSection(catering),
                          // Row(spacing: 16, children: [
                          //   Expanded(
                          //       child: ActionButton(
                          //           isActive: false,
                          //           buttonText: 'Request A Quote',
                          //           onPressed: () {
                          //             Navigator.pushNamed(
                          //                 context, MyRoutes.requestQuote,
                          //                 arguments: {'email': catering.email});
                          //           })),
                          //   Expanded(
                          //       child: ActionButton(
                          //           buttonText: 'Send A Message',
                          //           onPressed: () {
                          //             Navigator.pushNamed(
                          //                 context, MyRoutes.sendMessage,
                          //                 arguments: {'email': catering.email});
                          //           }))
                          // ])
                        ])
                      ]);
                    }))));
  }

  Widget _buildDetailSection(CateringModel catering) {
    return Column(
      children: [
        _buildDetailRow(IconlyLight.location, catering.fullAddress),
        _buildDetailRow(IconlyLight.calling, catering.phoneNumber),
        _buildDetailRow(Icons.language_sharp, catering.websiteUrl),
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
