import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/common/widgets/main_wrapper.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/features/contacts/contacts_page.dart';
import 'package:spectraven/features/explore_events/browse_event/browse_event_page.dart';
import 'package:spectraven/features/tickets/explore_ticket_qr.dart';
import 'package:spectraven/features/video_feed/live_video/live_video_record.dart';
import 'package:spectraven/features/video_feed/live_video/video_setting.dart';
import 'package:spectraven/features/video_feed/upload_video/explore_video_edit.dart';
import 'package:spectraven/features/video_feed/upload_video/post_video.dart';
import 'package:spectraven/features/video_feed/upload_video/privacy_settings.dart';
import 'package:spectraven/features/video_feed/upload_video/record_video.dart';
import 'package:spectraven/features/tickets/view_tickets.dart';
import 'package:spectraven/features/transaction_history/view_transaction_history.dart';
import 'package:spectraven/features/billing/view_balance.dart';
import 'package:spectraven/features/invitations/invitations_page.dart';
import 'package:spectraven/features/invitations/private_event_detail_page.dart';
import 'package:spectraven/features/profile_complete/detail_view.dart';
import 'package:spectraven/features/auth/login/view/login_view.dart';
import 'package:spectraven/features/auth/password/view/forgot_password_view.dart';
import 'package:spectraven/features/auth/verify/verify_view.dart';
import 'package:spectraven/features/chat/main.dart';
import 'package:spectraven/features/search_users/explore_users.dart';
import 'package:spectraven/features/tickets/tickets_bookings_page.dart';
import 'package:spectraven/features/explore_events/all_events/discover_event_page.dart';
import 'package:spectraven/features/explore_events/all_events/event_search_map.dart';
import 'package:spectraven/features/marketplace/service_search_map.dart';
import 'package:spectraven/features/marketplace/catering/catering_dashboard.dart';
import 'package:spectraven/features/marketplace/catering/catering_details.dart';
import 'package:spectraven/features/marketplace/dashboard/marketplace_dashboard.dart';
import 'package:spectraven/features/right_menu_page.dart';
import 'package:spectraven/features/my_events/event_detail/my_event_detail_page.dart';
import 'package:spectraven/features/explore_events/explore_events_page.dart';
import 'package:spectraven/features/my_events/create_event/create_event_page.dart';
import 'package:spectraven/features/my_events/invitations/view_guests_page.dart';
import 'package:spectraven/features/my_events/my_events_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/features/chat_contacts/chat_contacts.dart';
import 'package:spectraven/features/notifications/notification.dart';
import 'package:spectraven/features/marketplace/decoration/decoration_dashboard.dart';
import 'package:spectraven/features/marketplace/decoration/decoration_details.dart';
import 'package:spectraven/features/marketplace/venue/venue_details.dart';
import 'package:spectraven/features/marketplace/venue/venues_dashboard.dart';
import 'package:spectraven/features/marketplace/vendor/vendor_registration_page.dart';
import 'package:spectraven/features/marketplace/vendor/vendor_all_bookings_page.dart';
import 'package:spectraven/features/marketplace/vendor/vendor_booking_requests_page.dart';
import 'package:spectraven/features/marketplace/vendor/vendor_listings_page.dart';
import 'package:spectraven/features/marketplace/vendor/create_listing_page.dart';
import 'package:spectraven/features/marketplace/booking/booking_request_page.dart';
import 'package:spectraven/features/marketplace/booking/booking_detail_page.dart';
import 'package:spectraven/features/marketplace/booking/booking_response_page.dart';
import 'package:spectraven/features/marketplace/booking/my_bookings_page.dart';
import 'package:spectraven/features/onboarding/onboarding_view.dart';
import 'package:spectraven/features/auth/register/view/register_view.dart';
import 'package:spectraven/features/profile/edit_profile_page.dart';
import 'package:spectraven/features/profile/my_profile_page.dart';
import 'package:spectraven/features/profile/browse_profile_page.dart';
import 'package:spectraven/features/explore_events/browse_event/widgets/online_event_live_view.dart';

final class RouterManager {
  RouterManager._();

  static final GlobalKey<NavigatorState> rootNavigatorKey =
      GlobalKey<NavigatorState>();
  static final GlobalKey<NavigatorState> shellNavigatorKey =
      GlobalKey<NavigatorState>();

  static GoRouter getRouter(bool isNew, {String? initialRoute}) {
    User? user = AuthService.me;
    return GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: isNew
          ? '/onboarding'
          : user == null || !user.emailVerified
              ? '/login'
              : initialRoute ?? '/my_events',
      routes: _routes,
    );
  }

  static List<RouteBase> get _routes => [
        // -----------------------Onboarding----------------------
        GoRoute(
            path: '/onboarding',
            builder: (context, state) => const OnboardingView()),
        // -----------------------Auth----------------------
        GoRoute(path: '/login', builder: (context, state) => const LoginView()),
        GoRoute(
            path: '/register',
            builder: (context, state) => const RegisterView()),
        GoRoute(
          path: '/verify',
          builder: (context, state) => VerifyView(
            userId: (state.extra as Map<String, dynamic>)['user_id'],
            email: (state.extra as Map<String, dynamic>)['email'],
          ),
        ),
        GoRoute(
            path: '/forgot_password',
            builder: (context, state) => const ForgotPasswordView()),
        GoRoute(
            path: '/profile_complete',
            builder: (context, state) => const ProfileCompletePage()),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return MainWrapper(navigationShell: navigationShell);
          },
          branches: [
            // --- BRANCH 1: EXPLORE ---
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/explore_events',
                  builder: (context, state) => ExploreEventsPage(),
                  routes: [
                    GoRoute(
                      parentNavigatorKey: rootNavigatorKey,
                      path: 'all',
                      builder: (context, state) => DiscoverEventsPage(),
                    ),
                    GoRoute(
                      parentNavigatorKey: rootNavigatorKey,
                      path: 'map',
                      builder: (context, state) => const EventSearchMap(),
                    ),
                    GoRoute(
                      parentNavigatorKey: rootNavigatorKey,
                      path: ':id',
                      builder: (context, state) => BrowseEventPage(
                        eventId: state.pathParameters['id']!,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // --- BRANCH 2: MY EVENTS ---
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/my_events',
                  builder: (context, state) => MyEventsPage(),
                  routes: [
                    GoRoute(
                      parentNavigatorKey: rootNavigatorKey,
                      path: 'create',
                      builder: (context, state) => CreateEventPage(),
                    ),
                    GoRoute(
                      parentNavigatorKey: rootNavigatorKey,
                      path: ':id',
                      builder: (context, state) => MyEventDetailPage(
                        eventId: state.pathParameters['id']!,
                      ),
                    ),
                    GoRoute(
                      parentNavigatorKey: rootNavigatorKey,
                      path: 'invitations/:id',
                      builder: (context, state) => ViewGuestsPage(
                        eventId: state.pathParameters['id']!,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // --- BRANCH 3: SPACER (Dummy for FAB) ---
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/spacer',
                  builder: (context, state) => const SizedBox.shrink(),
                ),
              ],
            ),

            // --- BRANCH 4: MARKETPLACE ---
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/marketplace',
                  builder: (context, state) => MarketplaceDashboard(),
                  routes: [
                    _marketplaceSubRoute('caterings',
                        (id) => CateringDetailScreen(cateringId: id)),
                    _marketplaceSubRoute(
                        'venues', (id) => VenueDetailScreen(venueId: id)),
                    _marketplaceSubRoute('decorations',
                        (id) => DecorationDetailScreen(decorationId: id)),
                    GoRoute(
                      parentNavigatorKey: rootNavigatorKey,
                      path: 'vendor/register',
                      builder: (context, state) =>
                          const VendorRegistrationPage(),
                    ),
                    // Standalone vendor dashboard route removed —
                    // VendorDashboardPage is now only embedded inside the
                    // Marketplace page's "My Services" tab.
                    GoRoute(
                      parentNavigatorKey: rootNavigatorKey,
                      path: 'vendor/all-bookings',
                      builder: (context, state) =>
                          VendorAllBookingsPage(),
                    ),
                    GoRoute(
                      parentNavigatorKey: rootNavigatorKey,
                      path: 'vendor/booking-requests',
                      builder: (context, state) =>
                          VendorBookingRequestsPage(
                        initialTab: int.tryParse(
                                state.uri.queryParameters['tab'] ?? '') ??
                            0,
                      ),
                    ),
                    GoRoute(
                      parentNavigatorKey: rootNavigatorKey,
                      path: 'vendor/listings',
                      builder: (context, state) =>
                          const VendorListingsPage(),
                      routes: [
                        GoRoute(
                          parentNavigatorKey: rootNavigatorKey,
                          path: 'create',
                          builder: (context, state) =>
                              const CreateListingPage(),
                        ),
                        GoRoute(
                          parentNavigatorKey: rootNavigatorKey,
                          path: 'edit',
                          builder: (context, state) {
                            final extra =
                                state.extra as Map<String, dynamic>?;
                            return CreateListingPage(
                              listingId: extra?['listing_id'] as String?,
                              listingType:
                                  extra?['listing_type'] as String?,
                              existingListing: extra?['listing_data']
                                  as Map<String, dynamic>?,
                            );
                          },
                        ),
                      ],
                    ),
                    GoRoute(
                      parentNavigatorKey: rootNavigatorKey,
                      path: 'vendor/booking/:bookingId',
                      builder: (context, state) => BookingDetailPage(
                        bookingId: state.pathParameters['bookingId']!,
                      ),
                    ),
                    GoRoute(
                      parentNavigatorKey: rootNavigatorKey,
                      path: 'booking/:listingType/:listingId',
                      builder: (context, state) {
                        final extra =
                            state.extra as Map<String, dynamic>;
                        return BookingRequestPage(
                          listingId:
                              state.pathParameters['listingId']!,
                          listingType:
                              state.pathParameters['listingType']!,
                          vendorId: extra['vendor_id'] as String,
                          listingTitle:
                              extra['listing_title'] as String,
                          price: (extra['price'] as num).toDouble(),
                          priceType:
                              extra['price_type'] as String,
                          pricePerPerson:
                              (extra['price_per_person'] as num?)?.toDouble(),
                          pricePerEvent:
                              (extra['price_per_event'] as num?)?.toDouble(),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),

            // --- BRANCH 5: TICKETS & BOOKINGS ---
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/tickets_bookings',
                  builder: (context, state) => const TicketsBookingsPage(),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
            path: '/record_video',
            builder: (context, state) {
              final extra = state.extra as Map<String, dynamic>?;
              return RecordVideo(
                eventId: extra?['eventId'] as String?,
                eventName: extra?['eventName'] as String?,
              );
            },
            routes: [
              GoRoute(
                path: 'edit',
                builder: (context, state) {
                  final extra = state.extra as Map<String, dynamic>;
                  return ExploreVideoEdit(
                    file: extra['file'],
                    eventId: extra['eventId'] as String?,
                    eventName: extra['eventName'] as String?,
                  );
                },
              )
            ]),
        GoRoute(
          path: '/live_record',
          builder: (context, state) => LiveVideoRecord(
            setting: (state.extra as Map<String, dynamic>)['setting'],
          ),
        ),
        GoRoute(
          path: '/live_record_setting',
          builder: (context, state) => LiveVideoSetting(),
        ),
        GoRoute(
            path: '/post_video',
            builder: (context, state) {
              final extra = state.extra as Map<String, dynamic>;
              return PostVideo(
                videoPath: extra['videoPath'],
                eventId: extra['eventId'] as String?,
                eventName: extra['eventName'] as String?,
              );
            },
            routes: [
              GoRoute(
                path: 'privacy_setting',
                builder: (context, state) => PrivacySettings(
                  setting: (state.extra as Map<String, dynamic>)['setting'],
                ),
              )
            ]),
        GoRoute(
          path: '/menu',
          builder: (context, state) => RightMenuPage(),
        ),
        GoRoute(
          path: '/contacts',
          builder: (context, state) => ContactsPage(
            initialTab: int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0,
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/users',
          builder: (context, state) => ExploreUsersPage(),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/notifications',
          builder: (context, state) => NotificationsPage(),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/invitations',
          builder: (context, state) => InvitationsPage(
            initialTab: int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0,
          ),
          routes: [
            GoRoute(
              parentNavigatorKey: rootNavigatorKey,
              path: 'event/:id',
              builder: (context, state) {
                final extra = state.extra as Map<String, dynamic>;
                return PrivateEventDetailPage(
                  eventData: extra['event'] as Map<String, dynamic>,
                  invitedBy: extra['invited_by'] as String? ?? '',
                  status: extra['status'] as String? ?? 'Pending',
                );
              },
            ),
          ],
        ),
        GoRoute(
          path: '/bookings',
          builder: (context, state) => MyBookingsPage(),
          routes: [
            GoRoute(
              path: 'response/:bookingId',
              builder: (context, state) => BookingResponsePage(
                bookingId: state.pathParameters['bookingId']!,
              ),
            ),
          ],
        ),
        GoRoute(
          path: '/billing',
          builder: (context, state) => BillingPage(),
        ),
        GoRoute(
          path: '/transactions',
          builder: (context, state) => ViewTransactionHistory(),
        ),
        GoRoute(
            path: '/tickets',
            builder: (context, state) => ViewTickets(),
            routes: [
              GoRoute(
                  path: ':id',
                  builder: (context, state) =>
                      ExploreTicketQR(ticketId: state.pathParameters['id']!))
            ]),
        GoRoute(
            path: '/chats',
            builder: (context, state) => ChatContacts(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) =>
                    ChatScreen(roomId: state.pathParameters['id']!),
              ),
            ]),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/online_event_live/:eventId',
          builder: (context, state) => OnlineEventLiveView(
            eventId: state.pathParameters['eventId']!,
            ticketId: state.extra as String?,
          ),
        ),
        // -----------------------Profile----------------------
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/browse_profile/:userId',
          builder: (context, state) =>
              BrowseProfilePage(userId: state.pathParameters['userId']!),
        ),
        GoRoute(
            path: '/my_profile',
            builder: (context, state) => MyProfilePage(),
            routes: [
              GoRoute(
                path: 'edit',
                builder: (context, state) => const EditProfile(),
              ),
            ]),
      ];
  static GoRoute _marketplaceSubRoute(
      String path, Widget Function(String id) detailBuilder) {
    return GoRoute(
      parentNavigatorKey: rootNavigatorKey,
      path: path,
      builder: (context, state) {
        // Logic for the dashboard of that category could go here
        if (path == 'caterings') return MarketplaceCatering();
        if (path == 'venues') return MarketplaceVenue();
        return MarketplaceDecoration();
      },
      routes: [
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: 'map',
          builder: (context, state) {
            String title = path[0].toUpperCase() + path.substring(1);
            return ServiceSearchMap(
              collection: path,
              routePrefix: '/marketplace/$path',
              title: title,
            );
          },
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: ':id',
          builder: (context, state) =>
              detailBuilder(state.pathParameters['id']!),
        ),
      ],
    );
  }
}
