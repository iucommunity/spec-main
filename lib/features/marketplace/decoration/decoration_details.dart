import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/expandable_text.dart';
import 'package:spectraven/common/components/loading_bar.dart';

import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/common/widgets/slide_widget.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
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
    return AppScaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: const IconThemeData(color: AppColors.textPrimary),
        ),
        body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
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
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadii.md),
                        child: SlideWidget(imageUrls: decoration.imageUrls),
                      ),
                      Column(spacing: 16, children: [
                        Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 8,
                            children: [
                              Expanded(
                                  child: Text(decoration.title,
                                      softWrap: true,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ))),
                              Row(spacing: 4, children: [
                                Text(
                                    decoration.averageRating
                                        .toStringAsFixed(1),
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary)),
                                const Icon(Icons.star_outline_rounded,
                                    color: AppColors.primary, size: 18)
                              ])
                            ]),
                        Row(
                            spacing: 8,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const Icon(Icons.attach_money,
                                  color: AppColors.primary, size: 20),
                              Text(
                                  'From  ${NumberFormat.simpleCurrency(name: 'USD').format(decoration.pricePerEvent ?? 0)} / event',
                                  style: const TextStyle(
                                      fontSize: 14,
                                      color: AppColors.textSecondary))
                            ]),
                        ExpandableText(
                            text: decoration.description,
                            style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary)),
                        _buildDetailSection(decoration),
                      ])
                    ],
                  );
                })));
  }

  Widget _buildDetailSection(DecorationModel decoration) {
    return Column(
      spacing: 8,
      children: [
        _buildDetailRow(IconlyLight.location, decoration.fullAddress),
        _buildDetailRow(IconlyLight.calling, decoration.phoneNumber),
        _buildDetailRow(Icons.language_sharp, decoration.websiteUrl),
      ],
    );
  }

  Widget _buildDetailRow(IconData icon, String text) {
    return Container(
        decoration: BoxDecoration(
          color: AppColors.glassFill,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.glassBorder),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: AppColors.icon, size: 20),
            const SizedBox(width: 16.0),
            Expanded(
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 14, color: AppColors.textSecondary)),
            ),
          ],
        ));
  }
}
