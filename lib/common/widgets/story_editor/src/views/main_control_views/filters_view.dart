import 'package:spectraven/common/widgets/story_editor/src/const/const.dart';
import 'package:spectraven/common/widgets/story_editor/src/theme/style.dart';
import 'package:flutter/material.dart';

// FiltersView is a StatefulWidget that displays a horizontal list of filters for users to apply to their media.
class FiltersView extends StatefulWidget {
  final Function(List<double>)
      onFilterChange; // Callback function triggered on changing a filter.
  final List<double> selectedFilter;

  // Constructor initializing FiltersView with necessary parameters.
  const FiltersView(
      {super.key, required this.onFilterChange, required this.selectedFilter});

  @override
  State<FiltersView> createState() => _FiltersViewState();
}

// State class for FiltersView handling the UI and interaction.
class _FiltersViewState extends State<FiltersView> {
  @override
  Widget build(BuildContext context) {
    // Builds a scrollable horizontal list of filter options.
    return SizedBox(
      height: 120, // Fixed height for the filter container.
      child: ListView.builder(
        padding: const EdgeInsets.only(right: 10, left: 5),
        itemCount: Consts.filters
            .length, // Number of filters available from a constant source.
        scrollDirection:
            Axis.horizontal, // Makes the ListView scrollable horizontally.
        itemBuilder: (context, index) {
          return GestureDetector(
            onTap: () {
              widget.onFilterChange(Consts.filters[
                  index]); // Triggers the callback with the new filter selection.
            },
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 10, left: 8),
              width: 65, // Fixed width for each filter item.
              height: 100, // Fixed height for each filter item.
              child: Stack(
                children: [
                  // Shows a checkmark if this filter is currently selected.
                  Image.asset('assets/images/checker.png'),
                  widget.selectedFilter == Consts.filters[index]
                      ? Align(
                          alignment: Alignment.topRight,
                          child: Container(
                            width: 20,
                            height: 20,
                            margin: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border:
                                  Border.all(width: 1.5, color: Colors.black),
                              color: tealColor,
                            ),
                            child: const Center(
                              child: Icon(Icons.done,
                                  size: 15, color: Colors.black),
                            ),
                          ),
                        )
                      : Container(),
                  // Filter name displayed at the bottom of the filter preview.
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: 70,
                      height: 30,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 5),
                      decoration:
                          BoxDecoration(color: Colors.black.withOpacity(0.4)),
                      child: Text(
                        Consts.filterNames[index],
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
