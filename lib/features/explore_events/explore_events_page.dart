import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/features/explore_events/widgets/near_events.dart';
import 'package:spectraven/features/explore_events/widgets/popular_events.dart';

class ExploreEventsPage extends StatefulWidget {
  const ExploreEventsPage({super.key});

  @override
  _ExploreEventsPageState createState() => _ExploreEventsPageState();
}

class _ExploreEventsPageState extends State<ExploreEventsPage> {
  int _refreshKey = 0; // Used to change the Key and force a full redraw

  Future<void> _handleRefresh() async {
    setState(() {
      _refreshKey++; // Changing the key forces a full rebuild
    });
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: SafeArea(
        child: RefreshIndicator.adaptive(
          onRefresh: _handleRefresh,
          child: SingleChildScrollView(
            key: ValueKey(_refreshKey), // Assign the key here
            physics: AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(24, 24, 24, 0),
            child: Column(
              children: [
                NearEvents(),
                const SizedBox(height: 6),
                PopularEvents(onViewAll: () {
                  context.push('/explore_events/all');
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
