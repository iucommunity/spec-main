
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/features/reviews/review_for_me.dart';
import 'package:flutter/material.dart';

class Reviews extends StatefulWidget {
  const Reviews({super.key});

  @override
  State<Reviews> createState() => ReviewState();
}

class ReviewState extends State<Reviews> {
  int selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top, 16, 16),
      decoration: const BoxDecoration(
          image: DecorationImage(
              image: AssetImage('assets/backgrounds/manage_event.png'),
              fit: BoxFit.cover)),
      child: Column(children: [
        Row(children: [
          IconButton(
              iconSize: 24,
              onPressed: () {
                Navigator.of(context).pop();
              },
              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Color(0xFFEAECED))),
          Text("Reviews", style: TextStyles.h3)
        ]),
        const SizedBox(height: 12),
        const Expanded(child: ReviewForMe())
        /*
        Expanded(
          child: DefaultTabController(
              length: 2,
              child: Column(children: [
                TabBar(
                    onTap: (value) {
                      setState(() {
                        selectedIndex = value;
                      });
                    },
                    labelColor: Colors.white,
                    indicatorColor: Colors.transparent,
                    dividerColor: Colors.transparent,
                    unselectedLabelColor: Colors.white,
                    tabs: [
                      Container(
                        child: Text('Reviews Given'),
                        padding:
                            EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: selectedIndex == 0
                                ? ColorConstants.primaryBlue
                                : Color(0x8C232323)),
                      ),
                      Container(
                        child: Text('Reviews Recieved'),
                        padding:
                            EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: selectedIndex == 1
                                ? ColorConstants.primaryBlue
                                : Color(0x8C232323)),
                      )
                    ]),
                const Expanded(
                    child: TabBarView(
                        physics: NeverScrollableScrollPhysics(),
                        children: [YourReviews(), ReviewForMe()]))
              ])),
        )
      */
      ]),
    );
  }
}
