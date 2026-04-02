import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/models/contact_model.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/primary_cta_button.dart';

class ContactSelect extends StatefulWidget {
  /// When provided, contacts who already have an invitation for this event
  /// will be filtered out of the list.
  final String? excludeEventId;

  const ContactSelect({super.key, this.excludeEventId});

  @override
  _ContactSelectState createState() => _ContactSelectState();
}

class _ContactSelectState extends State<ContactSelect> {
  late Future<List<ContactModel>> _contactsFuture;
  List<ContactModel> _contacts = [];
  final Set<int> _selected = {};
  String _search = '';

  @override
  void initState() {
    super.initState();
    _contactsFuture = _loadContacts();
  }

  Future<List<ContactModel>> _loadContacts() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(AuthService.me!.uid)
        .collection('contacts')
        .get();

    final allContacts = snapshot.docs
        .map((doc) => ContactModel.fromMap(doc.data(), doc.id))
        .toList();

    if (widget.excludeEventId == null) return allContacts;

    // Fetch already-invited contact IDs to exclude them
    final invitationsSnapshot = await FirebaseFirestore.instance
        .collection('events')
        .doc(widget.excludeEventId)
        .collection('invitations')
        .get();

    final invitedIds = invitationsSnapshot.docs
        .map((doc) {
          final data = doc.data();
          return data['contact_id'] as String?;
        })
        .whereType<String>()
        .toSet();

    return allContacts
        .where((contact) => !invitedIds.contains(contact.id))
        .toList();
  }

  List<ContactModel> get _filteredContacts {
    if (_search.isEmpty) return _contacts;
    final query = _search.toLowerCase();
    return _contacts.where((c) {
      final name = '${c.firstName} ${c.lastName}'.toLowerCase();
      return name.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Header
        Stack(
          alignment: Alignment.centerRight,
          children: [
            const SizedBox(
              width: double.infinity,
              child: Text(
                'Select Contacts',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(
                Icons.close_rounded,
                size: 22,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),

        const SizedBox(height: AppSpacing.lg),

        // Search field
        Container(
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.glassFill,
            borderRadius: AppRadii.pillBorder,
            border: Border.all(color: AppColors.glassBorder),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              const Icon(Icons.search_rounded,
                  color: AppColors.textMuted, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  onChanged: (val) => setState(() => _search = val),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Search contacts...',
                    hintStyle:
                        TextStyle(color: AppColors.textMuted, fontSize: 14),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.lg),

        // Contact list
        FutureBuilder<List<ContactModel>>(
          future: _contactsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child:
                      CircularProgressIndicator(color: AppColors.primary),
                ),
              );
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: NoDataWidget(text: 'No contacts available'),
              );
            }

            _contacts = snapshot.data!;
            final filtered = _filteredContacts;

            if (filtered.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Text(
                  'No contacts match "$_search"',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 14,
                  ),
                ),
              );
            }

            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.5,
              ),
              child: ListView.separated(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const Divider(
                  color: AppColors.divider,
                  height: 1,
                ),
                itemBuilder: (context, index) {
                  final contact = filtered[index];
                  final originalIndex = _contacts.indexOf(contact);
                  final isSelected = _selected.contains(originalIndex);

                  return _ContactRow(
                    contact: contact,
                    isSelected: isSelected,
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          _selected.remove(originalIndex);
                        } else {
                          _selected.add(originalIndex);
                        }
                      });
                    },
                  );
                },
              ),
            );
          },
        ),

        const SizedBox(height: AppSpacing.xl),

        // Selected count + CTA
        if (_selected.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              '${_selected.length} contact${_selected.length > 1 ? 's' : ''} selected',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ),

        PrimaryCTAButton(
          text: 'Send Invites',
          icon: Icons.send_rounded,
          isDisabled: _selected.isEmpty,
          onPressed: _selected.isEmpty
              ? null
              : () {
                  final result = _selected
                      .map((i) => _contacts[i])
                      .toList();
                  Navigator.pop(context, result);
                },
        ),
      ],
    ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  final ContactModel contact;
  final bool isSelected;
  final VoidCallback onTap;

  const _ContactRow({
    required this.contact,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppDurations.fast,
        curve: AppCurves.standard,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
        child: Row(
          children: [
            AvatarWidget(
              avatarUrl: contact.avatarUrl,
              name: '${contact.firstName} ${contact.lastName}',
              radius: 22,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                '${contact.firstName} ${contact.lastName}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            AnimatedSwitcher(
              duration: AppDurations.fast,
              child: isSelected
                  ? const Icon(
                      Icons.check_circle_rounded,
                      key: ValueKey('checked'),
                      color: AppColors.primary,
                      size: 24,
                    )
                  : const Icon(
                      Icons.circle_outlined,
                      key: ValueKey('unchecked'),
                      color: AppColors.textMuted,
                      size: 24,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
