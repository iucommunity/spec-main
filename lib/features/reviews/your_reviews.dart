// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:spectraven/common/components/loading_bar.dart';
// import 'package:spectraven/core/services/auth_service.dart';
// import 'package:spectraven/core/services/firebase_service.dart';
// import 'package:spectraven/features/home/widget/settings/reviews/widgets/review_card.dart';
// import 'package:flutter/material.dart';

// class YourReviews extends StatefulWidget {
//   const YourReviews({super.key});
//   @override
//   State<YourReviews> createState() => _YourReviewsState();
// }

// class _YourReviewsState extends State<YourReviews>
//     with AutomaticKeepAliveClientMixin {
//   final Stream<QuerySnapshot> stream = FirebaseFirestore.instance
//       .collection('reviews')
//       .where('user_id', isEqualTo: AuthService.me!.uid)
//       .orderBy('created_at', descending: true)
//       .snapshots();

//   @override
//   Widget build(BuildContext context) {
//     super.build(context);
//     return StreamBuilder(
//         stream: stream,
//         builder: (context, snapshot) {
//           if (!snapshot.hasData) {
//             return Container();
//           }
//           return FutureBuilder(
//               future: FirebaseService.getReviewsWithEvent(),
//               builder: (context, snapshot) {
//                 if (snapshot.connectionState == ConnectionState.waiting) {
//                   return const LoadingOverlay();
//                 }
//                 if (!snapshot.hasData ||
//                     snapshot.data == null ||
//                     snapshot.data!.isEmpty) {
//                   return const Center(
//                       child: Text(
//                     'No reviews available',
//                     style: TextStyle(
//                       color: Color(0xFF9BA2A6),
//                     ),
//                   ));
//                 }

//                 return ListView.builder(
//                   padding: EdgeInsets.zero,
//                   itemCount: snapshot.data!.length,
//                   itemBuilder: (context, index) {
//                     final reviewWithEvent = snapshot.data![index];
//                     return ListTile(
//                         contentPadding: EdgeInsets.zero,
//                         title: ReviewCard(
//                             review: reviewWithEvent.review,
//                             event: reviewWithEvent.event));
//                   },
//                 );
//               });
//         });
//   }

//   @override
//   bool get wantKeepAlive => true;
// }
