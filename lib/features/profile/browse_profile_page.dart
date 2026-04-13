import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/user_service.dart';
import 'package:spectraven/features/my_events/widgets/myevents_event_item.dart';
import 'package:spectraven/features/marketplace/vendor/widget/listing_card.dart';

// Data Transfer Object to bundle initial fetch results
class ProfileData {
  final Map<String, dynamic> user;
  final int totalEvents;
  final double averageRating;
  final List<EventModel> recentEvents;
  final int followingCount;
  final int followersCount;
  final bool isFollowing;
  final bool isContact;
  final bool isContactRequestSent;
  final List<Map<String, dynamic>> vendorServices;

  ProfileData({
    required this.user,
    required this.totalEvents,
    required this.averageRating,
    required this.recentEvents,
    required this.followingCount,
    required this.followersCount,
    required this.isFollowing,
    required this.isContact,
    required this.isContactRequestSent,
    this.vendorServices = const [],
  });
}

class BrowseProfilePage extends StatefulWidget {
  final String userId;
  const BrowseProfilePage({required this.userId, super.key});

  @override
  State<BrowseProfilePage> createState() => _BrowseProfilePageState();
}

class _BrowseProfilePageState extends State<BrowseProfilePage> {
  late Future<ProfileData> _profileFuture;
  final String _me = AuthService.me!.uid;

  // Local state for instant UI updates (Optimistic UI)
  bool? _isFollowing;
  int? _followersCount;
  bool? _isContactRequestSent;

  @override
  void initState() {
    super.initState();
    _profileFuture = _loadAllProfileData();
  }

  /// Fetches all required data in a single parallel batch
  Future<ProfileData> _loadAllProfileData() async {
    final db = FirebaseFirestore.instance;

    final results = await Future.wait([
      db.collection('users').doc(widget.userId).get(),
      db
          .collection('events')
          .where('user_id', isEqualTo: widget.userId)
          .where('visibility', isEqualTo: 'public')
          .where('status', whereIn: ['editable', 'finished'])
          .count()
          .get(),
      // Placeholder — average rating is read from user document instead
      Future.value(null),
      db
          .collection('events')
          .where('user_id', isEqualTo: widget.userId)
          .where('visibility', isEqualTo: 'public')
          .where('status', whereIn: ['editable', 'finished'])
          .orderBy('start', descending: true)
          .limit(5)
          .get(),
      db
          .collection('following')
          .where('follower_id', isEqualTo: widget.userId)
          .count()
          .get(),
      db
          .collection('following')
          .where('following_id', isEqualTo: widget.userId)
          .count()
          .get(),
      db
          .collection('following')
          .where('follower_id', isEqualTo: _me)
          .where('following_id', isEqualTo: widget.userId)
          .limit(1)
          .get(),
      db
          .collection('users')
          .doc(_me)
          .collection('contacts')
          .doc(widget.userId)
          .get(),
      db
          .collection('contact_requests')
          .where('from_id', isEqualTo: _me)
          .where('to_id', isEqualTo: widget.userId)
          .limit(1)
          .get(),
    ]);

    final userDoc = results[0] as DocumentSnapshot;
    if (!userDoc.exists) throw Exception("User not found");
    final userData = userDoc.data() as Map<String, dynamic>;

    // Fetch vendor services if user is a verified vendor
    // Query top-level marketplace collections directly by vendor_id
    // to avoid permission issues with another user's subcollection
    List<Map<String, dynamic>> vendorServices = [];
    if (userData['is_vendor'] == true) {
      final collections = {
        'venues': 'venue',
        'caterings': 'catering',
        'decorations': 'decoration',
      };

      final listingResults = await Future.wait(
        collections.entries.map((entry) => db
            .collection(entry.key)
            .where('vendor_id', isEqualTo: widget.userId)
            .orderBy('created_at', descending: true)
            .get()),
      );

      for (var i = 0; i < listingResults.length; i++) {
        final entry = collections.entries.elementAt(i);
        for (final doc in listingResults[i].docs) {
          final listing = doc.data();
          listing['listing_type'] = entry.value;
          listing['listing_id'] = doc.id;
          listing['collection'] = entry.key;
          vendorServices.add(listing);
        }
      }

      // Sort all services by created_at descending
      vendorServices.sort((a, b) {
        final aTime = a['created_at'] as Timestamp?;
        final bTime = b['created_at'] as Timestamp?;
        if (aTime == null && bTime == null) return 0;
        if (aTime == null) return 1;
        if (bTime == null) return -1;
        return bTime.compareTo(aTime);
      });
    }

    final data = ProfileData(
      user: userData,
      totalEvents: (results[1] as AggregateQuerySnapshot).count ?? 0,
      averageRating:
          (userData['average_rating'] ?? 0.0).toDouble(),
      recentEvents: (results[3] as QuerySnapshot)
          .docs
          .map((doc) =>
              EventModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList(),
      followingCount: (results[4] as AggregateQuerySnapshot).count ?? 0,
      followersCount: (results[5] as AggregateQuerySnapshot).count ?? 0,
      isFollowing: (results[6] as QuerySnapshot).docs.isNotEmpty,
      isContact: (results[7] as DocumentSnapshot).exists,
      isContactRequestSent: (results[8] as QuerySnapshot).docs.isNotEmpty,
      vendorServices: vendorServices,
    );

    // Initialize local state so buttons work instantly
    if (mounted) {
      setState(() {
        _isFollowing = data.isFollowing;
        _followersCount = data.followersCount;
        _isContactRequestSent = data.isContactRequestSent;
      });
    }

    return data;
  }

  Future<void> _handleFollow() async {
    if (_isFollowing == true) return;

    // Optimistic Update: Change UI immediately
    setState(() {
      _isFollowing = true;
      _followersCount = (_followersCount ?? 0) + 1;
    });

    try {
      await FirebaseFirestore.instance.collection('following').add({
        'follower_id': _me,
        'following_id': widget.userId,
        'created_at': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // Rollback if network fails
      setState(() {
        _isFollowing = false;
        _followersCount = (_followersCount ?? 1) - 1;
      });
      debugPrint('Follow error: $e');
    }
  }

  Future<void> _handleContact(bool isContact) async {
    if (isContact) {
      try {
        final result = await FirebaseFunctions.instance
            .httpsCallable('startChat')
            .call({'contactId': widget.userId});

        final chatroomId = result.data['chatroomId'] as String?;
        if (chatroomId != null && mounted) {
          AppHelper.popAllAndPush(context, route: '/chats/$chatroomId');
        }
      } catch (e) {
        if (mounted) {
          AppHelper.showAlert(
            context: context,
            content: 'Failed to start chat. Please try again.',
          );
        }
        debugPrint('Start chat error: $e');
      }
      return;
    }

    if (_isContactRequestSent == true) return;

    setState(() => _isContactRequestSent = true);

    try {
      await UserService.sendContactRequest(widget.userId);
    } catch (e) {
      setState(() => _isContactRequestSent = false);
      debugPrint('Contact request error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
        appBar: const GlassAppBar(title: "Profile"),
        body: SafeArea(
          top: false,
          child: FutureBuilder<ProfileData>(
            future: _profileFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingOverlay();
              }
              if (snapshot.hasError || !snapshot.hasData) {
                debugPrint('Profile load error: ${snapshot.error}');
                return const NoDataWidget();
              }

              final data = snapshot.data!;
              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  spacing: 24,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildUserInfo(data),
                    _buildEventStatistics(data),
                    if (data.vendorServices.isNotEmpty)
                      _buildVendorServices(data.vendorServices),
                    _buildRecentEvents(data.recentEvents),
                  ],
                ),
              );
            },
          ),
        ),
    );
  }

  Widget _buildUserInfo(ProfileData data) {
    final user = data.user;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        AvatarWidget(
          avatarUrl: user['avatar_url'],
          name: user['first_name'],
          radius: 80,
        ),
        const SizedBox(height: 24),
        _buildFollowStatsRow(data.followingCount),
        if (_me != widget.userId) ...[
          const SizedBox(height: 16),
          _buildActionButtons(data.isContact),
        ],
        const SizedBox(height: 24),
        Text(
          "${user['first_name'] ?? ''} ${user['last_name'] ?? ''}",
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
          textAlign: TextAlign.center,
        ),
        if (user['is_vendor'] == true)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadii.pill),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.verified_rounded,
                      size: 14, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Text(
                    'Verified Vendor',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (_me != widget.userId &&
            _locationLabel(user).isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(IconlyLight.location,
                    size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text(
                  _locationLabel(user),
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        if (_me == widget.userId) ...[
          const SizedBox(height: 16),
          _buildContactDetails(user),
        ],
      ],
    );
  }

  Widget _buildFollowStatsRow(int followingCount) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildStatColumn(followingCount, 'Following'),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            height: 40,
            width: 1,
            color: AppColors.divider,
          ),
          _buildStatColumn(_followersCount ?? 0, 'Followers'),
        ],
      ),
    );
  }

  Widget _buildStatColumn(int count, String label) {
    return Column(
      children: [
        Text(count.toString(),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            )),
        const SizedBox(height: 4),
        Text(label,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            )),
      ],
    );
  }

  Widget _buildActionButtons(bool isAlreadyContact) {
    final following = _isFollowing ?? false;
    final requestSent = _isContactRequestSent ?? false;

    return Row(
      spacing: 16,
      children: [
        Expanded(
          child: ActionButton(
            icon: following ? IconlyLight.tick_square : IconlyLight.plus,
            buttonText: following ? 'Following' : 'Follow',
            isActive: !following,
            onPressed: following ? null : _handleFollow,
          ),
        ),
        Expanded(
          child: ActionButton(
            icon: isAlreadyContact
                ? IconlyLight.message
                : requestSent
                    ? IconlyLight.time_circle
                    : IconlyLight.add_user,
            buttonText: isAlreadyContact
                ? 'Message'
                : requestSent
                    ? 'Request Sent'
                    : 'Contact',
            isActive: !requestSent || isAlreadyContact,
            onPressed: () => _handleContact(isAlreadyContact),
          ),
        ),
      ],
    );
  }

  Widget _buildContactDetails(Map<String, dynamic> user) {
    return Column(
      spacing: 8,
      children: [
        _buildInfoRow(IconlyLight.message, user['email'] ?? ''),
        _buildInfoRow(IconlyLight.call, user['phone_number'] ?? ''),
        if (user['full_address'] != null && user['full_address'] != '')
          _buildInfoRow(IconlyLight.location, user['full_address']),
      ],
    );
  }

  String _locationLabel(Map<String, dynamic> user) {
    final city = user['city'] as String? ?? '';
    final state = user['state'] as String? ?? '';
    if (city.isNotEmpty && state.isNotEmpty) return '$city, $state';
    if (city.isNotEmpty) return city;
    return state;
  }

  Widget _buildInfoRow(IconData icon, String text) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _buildEventStatistics(ProfileData data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        const Text("Event Statistics",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            )),
        _buildStatItem('Events Organized', data.totalEvents.toString()),
        _buildStatItem(
            'Average Rating', data.averageRating.toStringAsFixed(1)),
      ],
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.glassFillLight,
        border: Border.all(color: AppColors.glassBorder),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textSecondary,
              )),
          Text(value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              )),
        ],
      ),
    );
  }

  Widget _buildVendorServices(List<Map<String, dynamic>> services) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        const Text("Services",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            )),
        ...services.map((listing) {
          final listingId = listing['listing_id'] ?? '';
          final collection = listing['collection'] ?? 'venues';
          return ListingCard(
            listing: listing,
            listingId: listingId,
            onTap: () => context.push('/marketplace/$collection/$listingId'),
          );
        }),
      ],
    );
  }

  Widget _buildRecentEvents(List<EventModel> events) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        const Text("Recent Events",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            )),
        if (events.isEmpty)
          const Text(
            'No public events yet',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          )
        else
          ...events.map((event) => GestureDetector(
                onTap: () => context.push('/explore_events/${event.id}'),
                child: MyEventsEventItem(event: event),
              )),
      ],
    );
  }
}
