import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/vendor_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:spectraven/design/widgets/glass_card.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';
import 'package:spectraven/features/marketplace/vendor/widget/listing_card.dart';

class VendorListingsPage extends StatefulWidget {
  const VendorListingsPage({super.key});

  @override
  State<VendorListingsPage> createState() => _VendorListingsPageState();
}

class _VendorListingsPageState extends State<VendorListingsPage> {
  late final Stream<QuerySnapshot> _servicesStream;

  @override
  void initState() {
    super.initState();
    final uid = AuthService.me?.uid ?? '';
    _servicesStream = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('services')
        .orderBy('created_at', descending: true)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: GlassAppBar(
        title: 'My Services',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      floatingActionButton: GestureDetector(
        onTap: () => context.push('/marketplace/vendor/listings/create'),
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            gradient: AppGradients.primary,
            shape: BoxShape.circle,
            boxShadow: AppEffects.glowShadow,
          ),
          child: const Icon(Icons.add, color: Colors.white, size: 28),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _servicesStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.storefront_rounded,
                      size: 56,
                      color: AppColors.textMuted.withValues(alpha: 0.4)),
                  const SizedBox(height: 16),
                  const Text(
                    'No services yet',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Tap + to add your first service',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(24),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final listingId = data['listing_id'] ?? doc.id;
              final listingType = data['listing_type'] ?? '';

              return AnimatedListItem(
                index: index,
                child: _ListingFetcher(
                  key: ValueKey(doc.id),
                  listingId: listingId,
                  listingType: listingType,
                  onDelete: () =>
                      _confirmDelete(context, listingId),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _confirmDelete(BuildContext context, String listingId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text(
          'Delete Service',
          style: TextStyle(color: AppColors.textPrimary),
        ),
        content: const Text(
          'Are you sure you want to delete this service? This action cannot be undone.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              // ✅ Show loading overlay while the delete request is in flight,
              // then dismiss it once the response arrives. The list itself
              // is a Firestore stream, so it auto-refreshes on success.
              AppHelper.setShowLoading(true);
              try {
                await VendorService.deleteVendorListing(listingId);
              } catch (e) {
                if (context.mounted) {
                  AppHelper.showAlert(
                    context: context,
                    content: 'Failed to delete service',
                  );
                }
              } finally {
                AppHelper.setShowLoading(false);
              }
            },
            child: const Text('Delete',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}

class _ListingFetcher extends StatefulWidget {
  final String listingId;
  final String listingType;
  final VoidCallback? onDelete;

  const _ListingFetcher({
    super.key,
    required this.listingId,
    required this.listingType,
    this.onDelete,
  });

  @override
  State<_ListingFetcher> createState() => _ListingFetcherState();
}

class _ListingFetcherState extends State<_ListingFetcher> {
  late final Future<DocumentSnapshot> _listingFuture;

  @override
  void initState() {
    super.initState();
    final collection = switch (widget.listingType) {
      'venue' => 'venues',
      'catering' => 'caterings',
      'decoration' => 'decorations',
      _ => 'venues',
    };
    _listingFuture = FirebaseFirestore.instance
        .collection(collection)
        .doc(widget.listingId)
        .get();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: _listingFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return GlassCardLite(
            padding: const EdgeInsets.all(20),
            child: const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              ),
            ),
          );
        }

        if (!snapshot.data!.exists) {
          return const SizedBox.shrink();
        }

        final data = snapshot.data!.data() as Map<String, dynamic>;
        data['listing_type'] = widget.listingType;

        return ListingCard(
          listing: data,
          listingId: widget.listingId,
          onTap: () => context.push(
            '/marketplace/vendor/listings/edit',
            extra: {
              'listing_id': widget.listingId,
              'listing_type': widget.listingType,
              'listing_data': data,
            },
          ),
          onDelete: widget.onDelete,
        );
      },
    );
  }
}
