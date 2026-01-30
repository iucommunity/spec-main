// import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
// import 'package:iconly/iconly.dart';
// import 'package:spectraven/common/widgets/custom_navbar.dart';
// import 'package:spectraven/core/constants/ui_constants.dart';
// import 'package:spectraven/core/services/auth_service.dart';
// import 'package:spectraven/features/auth/detail/detail_view.dart';
// import 'package:spectraven/features/auth/login/view/login_view.dart';
// import 'package:spectraven/features/auth/password/view/forgot_password_view.dart';
// import 'package:spectraven/features/auth/verify/verify_view.dart';
// import 'package:spectraven/features/chat/main.dart';
// import 'package:spectraven/features/explore_users/explore_users.dart';
// import 'package:spectraven/features/home/widget/explore_event/explore_events/explore_purchase_tickets.dart';
// import 'package:spectraven/features/home/widget/explore_event/video_feed/watch_video/video_watch_page.dart';
// import 'package:spectraven/features/events/discover_events/discover_event_page.dart';
// import 'package:spectraven/features/marketplace/catering/catering_dashboard.dart';
// import 'package:spectraven/features/marketplace/catering/catering_details.dart';
// import 'package:spectraven/features/marketplace/dashboard/marketplace_dashboard.dart';
// import 'package:spectraven/features/events/right_menu_page.dart';
// import 'package:spectraven/features/events/my_event_detail/my_event_detail_page.dart';
// import 'package:spectraven/features/events/browse_event/browse_event_page.dart';
// import 'package:spectraven/features/events/explore_events/explore_event_page.dart';
// import 'package:spectraven/features/events/create_event/create_event_page.dart';
// import 'package:spectraven/features/events/invitations/view_invitations_page.dart';
// import 'package:spectraven/features/events/my_events/my_events_page.dart';
// 
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:go_router/go_router.dart';
// import 'package:spectraven/core/utils/router/routes.dart';
// import 'package:spectraven/features/chat_contacts/chat_contacts.dart';
// import 'package:spectraven/features/contacts/contacts_page.dart';
// import 'package:spectraven/features/home/widget/settings/notifications/notification.dart';
// import 'package:spectraven/features/marketplace/decoration/decoration_dashboard.dart';
// import 'package:spectraven/features/marketplace/decoration/decoration_details.dart';
// import 'package:spectraven/features/marketplace/venue/venue_details.dart';
// import 'package:spectraven/features/marketplace/venue/venues_dashboard.dart';
// import 'package:spectraven/features/onboarding/onboarding_view.dart';
// import 'package:spectraven/features/auth/register/view/register_view.dart';
// import 'package:spectraven/features/profile/edit_profile.dart';
// import 'package:spectraven/features/profile/my_profile_page.dart';
// import 'package:spectraven/features/profile/browse_profile.dart';

// final class RouterManager {
//   RouterManager._();
//   static final GlobalKey<NavigatorState> rootNavigatorKey =
//       GlobalKey<NavigatorState>();

//   static final GlobalKey<NavigatorState> shellNavigatorKey =
//       GlobalKey<NavigatorState>();
//   static List<RouteBase> routes = [
//     GoRoute(
//       path: Routes.onboarding.path,
//       builder: (context, state) => const OnboardingView(),
//     ),
//     GoRoute(
//         path: '/create_event', builder: (context, state) => CreateEventPage()),
//     GoRoute(
//         path: '/discover_events',
//         builder: (context, state) => DiscoverEventsPage()),
//     GoRoute(
//         path: '/purchase_tickets/:id',
//         builder: (context, state) => ExplorePurchaseTickets(
//               eventId: state.pathParameters['id']!,
//             )),
//     GoRoute(
//         path: '/invitations/:id',
//         builder: (context, state) =>
//             ViewInvitationsPage(eventId: state.pathParameters['id']!)),
//     GoRoute(
//         path: '/browse_event/:id',
//         builder: (context, state) {
//           final eventId = state.pathParameters['id']!;
//           return BrowseEventPage(eventId: eventId);
//         }),
//     GoRoute(path: '/profile', builder: (context, state) => MyProfilePage()),
//     GoRoute(
//         path: '/edit_profile',
//         builder: (context, state) => const EditProfile()),
//     GoRoute(
//         path: '/browse_profile/:userId',
//         builder: (context, state) {
//           final userId = state.pathParameters['userId']!;
//           return BrowseProfilePage(userId: userId);
//         }),
//     GoRoute(path: '/contacts', builder: (context, state) => ContactsPage()),
//     GoRoute(path: '/menu', builder: (context, state) => RightMenuPage()),
//     GoRoute(
//         path: '/notifications',
//         builder: (context, state) => NotificationsPage()),
//     GoRoute(
//         path: '/chat_contacts', builder: (context, state) => ChatContacts()),
//     GoRoute(
//         path: '/chats/:id',
//         builder: (context, state) =>
//             ChatScreen(roomId: state.pathParameters['id']!)),
//     GoRoute(path: '/users', builder: (context, state) => ExploreUsersPage()),
//     ShellRoute(
//       builder: (context, state, child) {
//         // Determine the active index based on the current URL path
//         int _calculateSelectedIndex(String location) {
//           if (location.startsWith('/explore')) return 0;
//           if (location.startsWith('/events')) return 1;
//           if (location.startsWith('/videos')) return 3;
//           if (location.startsWith('/marketplace')) return 4;
//           return 0;
//         }

//         return CupertinoPageScaffold(
//           navigationBar: CustomNavBar(),
//           child: Stack(
//             children: [
//               // Use the child directly. Removing CupertinoTabView
//               // ensures the page is disposed when switching tabs.
//               child,

//               Align(
//                 alignment: Alignment.bottomCenter,
//                 child: CupertinoTabBar(
//                   currentIndex: _calculateSelectedIndex(state.matchedLocation),
//                   border: const Border(top: BorderSide(width: 0.2)),
//                   onTap: (index) {
//                     if (index == 2) return;
//                     switch (index) {
//                       case 0:
//                         context.go('/explore');
//                         break;
//                       case 1:
//                         context.go('/events');
//                         break;
//                       case 3:
//                         context.go('/videos');
//                         break;
//                       case 4:
//                         context.go('/marketplace');
//                         break;
//                     }
//                   },
//                   items: [
//                     BottomNavigationBarItem(
//                       icon: const Icon(IconlyLight.discovery),
//                       label: 'Explore',
//                     ),
//                     BottomNavigationBarItem(
//                       icon: const Icon(IconlyLight.calendar),
//                       label: 'My Events',
//                     ),
//                     // Your invisible spacer for the middle button
//                     BottomNavigationBarItem(
//                       icon: const Icon(IconlyLight.calendar,
//                           color: Colors.transparent),
//                     ),
//                     BottomNavigationBarItem(
//                       icon: const Icon(IconlyLight.video),
//                       label: 'Video',
//                     ),
//                     BottomNavigationBarItem(
//                       icon: const Icon(IconlyLight.star),
//                       label: 'Marketplace',
//                     ),
//                   ],
//                 ),
//               ),

//               // Your original Floating Plus Button
//               Align(
//                 alignment: Alignment.bottomCenter,
//                 child: Padding(
//                   padding: const EdgeInsets.only(bottom: 50),
//                   child: CupertinoButton.filled(
//                     padding: const EdgeInsets.all(13),
//                     borderRadius: BorderRadius.circular(100),
//                     color: ColorConstants.primaryBlue,
//                     child: const Icon(CupertinoIcons.plus_app_fill, size: 30),
//                     onPressed: () {
//                       context.push('/create_event');
//                     },
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         );
//       },
//       routes: [
//         GoRoute(
//           path: '/explore',
//           builder: (context, state) => ExploreEventsPage(),
//         ),
//         GoRoute(
//           path: '/events',
//           builder: (context, state) => MyEventsPage(),
//           routes: [
//             GoRoute(
//               parentNavigatorKey: rootNavigatorKey,
//               path: ':id',
//               builder: (context, state) {
//                 final eventId = state.pathParameters['id']!;
//                 return MyEventDetailPage(eventId: eventId);
//               },
//             ),
//           ],
//         ),
//         GoRoute(
//             path: '/marketplace',
//             builder: (context, state) => MarketplaceDashboard(),
//             routes: [
//               GoRoute(
//                   parentNavigatorKey: rootNavigatorKey,
//                   path: '/caterings',
//                   builder: (context, state) => MarketplaceCatering(),
//                   routes: [
//                     GoRoute(
//                       parentNavigatorKey: rootNavigatorKey,
//                       path: ':id',
//                       builder: (context, state) {
//                         final cateringId = state.pathParameters['id']!;
//                         return CateringDetailScreen(cateringId: cateringId);
//                       },
//                     ),
//                   ]),
//               GoRoute(
//                   parentNavigatorKey: rootNavigatorKey,
//                   path: '/venues',
//                   builder: (context, state) => MarketplaceVenue(),
//                   routes: [
//                     GoRoute(
//                       parentNavigatorKey: rootNavigatorKey,
//                       path: ':id',
//                       builder: (context, state) {
//                         final cateringId = state.pathParameters['id']!;
//                         return VenueDetailScreen(venueId: cateringId);
//                       },
//                     ),
//                   ]),
//               GoRoute(
//                   parentNavigatorKey: rootNavigatorKey,
//                   path: '/decorations',
//                   builder: (context, state) => MarketplaceDecoration(),
//                   routes: [
//                     GoRoute(
//                       parentNavigatorKey: rootNavigatorKey,
//                       path: ':id',
//                       builder: (context, state) {
//                         final cateringId = state.pathParameters['id']!;
//                         return DecorationDetailScreen(decorationId: cateringId);
//                       },
//                     ),
//                   ]),
//             ]),
//         GoRoute(
//           path: '/videos',
//           builder: (context, state) => VideoWatchPage(),
//         ),
//       ],
//     ),
//     GoRoute(
//       path: Routes.home.path,
//       builder: (context, state) => const HomeView(),
//     ),
//     GoRoute(
//         path: Routes.login.path,
//         builder: (context, state) => const LoginView()),
//     GoRoute(
//       path: Routes.register.path,
//       builder: (context, state) => const RegisterView(),
//     ),
//     GoRoute(
//         path: Routes.verify.path,
//         builder: (context, state) => VerifyView(
//             userId: (state.extra as Map<String, dynamic>)['user_id'],
//             email: (state.extra as Map<String, dynamic>)['email'])),
//     GoRoute(
//       path: Routes.forgot_password.path,
//       builder: (context, state) => const ForgotPasswordView(),
//     ),
//     GoRoute(
//         path: Routes.detail.path,
//         builder: (context, state) => const DetailView()),
//   ];
//   static GoRouter getRouter(bool isNew) {
//     User? user = AuthService.me;
//     return GoRouter(
//         navigatorKey: rootNavigatorKey,
//         routes: routes,
//         initialLocation: isNew
//             ? Routes.onboarding.path
//             : user == null || user.emailVerified == false
//                 ? Routes.login.path
//                 : '/events');
//   }
// }
