import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/features/explore_events/widgets/near_events.dart';
import 'package:spectraven/features/explore_events/widgets/popular_events.dart';

class ExploreEventsPage extends StatefulWidget {
  const ExploreEventsPage({super.key});

  @override
  _ExploreEventsPageState createState() => _ExploreEventsPageState();
}

class _ExploreEventsPageState extends State<ExploreEventsPage> {
  int _refreshKey = 0;

  Future<void> _handleRefresh() async {
    setState(() {
      _refreshKey++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      child: SafeArea(
        child: RefreshIndicator.adaptive(
          color: AppColors.primary,
          onRefresh: _handleRefresh,
          child: SingleChildScrollView(
            key: ValueKey(_refreshKey),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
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
