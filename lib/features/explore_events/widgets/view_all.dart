import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/common/widgets/searchbar_widget.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';
import 'package:spectraven/features/explore_events/widgets/event_item.dart';
import 'package:flutter/material.dart';

class ViewAll extends StatefulWidget {
  final List<EventModel> events;
  final VoidCallback onClose;
  const ViewAll({super.key, required this.events, required this.onClose});

  @override
  _ViewAllState createState() => _ViewAllState();
}

class _ViewAllState extends State<ViewAll> {
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      const SearchbarWidget(),
      Row(
        children: [
          IconButton(
              onPressed: widget.onClose,
              icon: const Icon(Icons.arrow_back_ios_new_rounded)),
          Expanded(
            child: Center(
              child: Text(
                "Popular in SF Bay Area",
                style: TextStyles.h3,
              ),
            ),
          ),
        ],
      ),
      widget.events.isEmpty
          ? const SizedBox(
              height: 150,
              child: NoDataWidget(
                text: "No Popular Events",
              ),
            )
          : ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemBuilder: (context, index) {
                return AnimatedListItem(
                    index: index,
                    child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: EventUIItem(event: widget.events[index])));
              },
              itemCount: widget.events.length),
    ]);
  }
}
