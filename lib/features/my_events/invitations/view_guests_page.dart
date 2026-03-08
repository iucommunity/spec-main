import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/models/guest_model.dart';
import 'package:spectraven/core/services/event_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:spectraven/design/widgets/glass_card.dart';
import 'package:spectraven/design/widgets/glass_chips.dart';
import 'package:spectraven/design/widgets/primary_cta_button.dart';
import 'package:spectraven/features/video_feed/upload_video/contact_select.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';
import 'package:spectraven/features/my_events/invitations/widget/guest_card.dart';

class ViewGuestsPage extends StatefulWidget {
  final String eventId;
  const ViewGuestsPage({required this.eventId, super.key});

  @override
  _ViewGuestsPageState createState() => _ViewGuestsPageState();
}

class _ViewGuestsPageState extends State<ViewGuestsPage> {
  static const _filterLabels = ['All', 'Attending', 'Not Attending', 'Pending'];
  int _selectedFilter = 0;
  late Stream<QuerySnapshot> _stream;

  @override
  void initState() {
    super.initState();
    _stream = FirebaseFirestore.instance
        .collection('events')
        .doc(widget.eventId)
        .collection('invitations')
        .orderBy('created_at')
        .snapshots();
  }

  String get _currentFilter => _filterLabels[_selectedFilter];

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: GlassAppBar(title: 'Invitations'),
      body: StreamBuilder<QuerySnapshot>(
        stream: _stream,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final allDocs = snapshot.data!.docs;
          final attendingCount = allDocs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return data['attending_status'] == 'Attending';
          }).length;
          final totalCount = allDocs.length;
          final pendingCount = allDocs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return data['attending_status'] == 'Pending';
          }).length;

          final filteredDocs = allDocs.where((doc) {
            if (_currentFilter == 'All') return true;
            final data = doc.data() as Map<String, dynamic>;
            return data['attending_status'] == _currentFilter;
          }).toList();

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.xl),

                // --- Stats row ---
                _buildStatsRow(attendingCount, totalCount, pendingCount),

                const SizedBox(height: AppSpacing.xxl),

                // --- Filter chips ---
                FilterChipsRow(
                  labels: _filterLabels,
                  selectedIndex: _selectedFilter,
                  onSelected: (i) => setState(() => _selectedFilter = i),
                ),

                const SizedBox(height: AppSpacing.lg),

                // --- Guest list ---
                Expanded(
                  child: filteredDocs.isEmpty
                      ? Center(
                          child: Text(
                            'No guests found',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 14,
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.only(bottom: 100),
                          itemCount: filteredDocs.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (context, index) {
                            final doc = filteredDocs[index];
                            return AnimatedListItem(
                              index: index,
                              child: GuestCard(
                                guest: InvitationModel.fromMap(
                                  doc.data() as Map<String, dynamic>,
                                  doc.id,
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: PrimaryCTAButton(
          text: 'Send Invite',
          icon: Icons.person_add_rounded,
          onPressed: _onSendInvite,
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildStatsRow(int attending, int total, int pending) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.lg,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(total.toString(), 'Total', AppColors.primary),
          _buildDivider(),
          _buildStatItem(
              attending.toString(), 'Attending', AppColors.success),
          _buildDivider(),
          _buildStatItem(
              pending.toString(), 'Pending', AppColors.warning),
        ],
      ),
    );
  }

  Widget _buildStatItem(String count, String label, Color color) {
    return Column(
      children: [
        Text(
          count,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 40,
      color: AppColors.glassBorder,
    );
  }

  Future<void> _onSendInvite() async {
    AppHelper.showPopup(context, ContactSelect(excludeEventId: widget.eventId),
        onPop: (contacts) async {
      if (contacts == null) return;
      AppHelper.setShowLoading(true);
      try {
        await EventService.addGuest(widget.eventId, contacts);
      } catch (e) {
        if (mounted) {
          AppHelper.showAlert(
            context: context,
            content: 'Failed to send invite',
          );
        }
      } finally {
        AppHelper.setShowLoading(false);
      }
    });
  }
}
