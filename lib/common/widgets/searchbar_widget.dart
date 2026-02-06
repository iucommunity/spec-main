import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/design/tokens.dart';

class SearchbarWidget extends StatefulWidget {
  final String placeholder;
  final bool isMapRequired;
  final bool isOnVenue;
  final bool isOnCatering;
  final Function(String)? onFilterTap;
  final Function()? onStop;
  final bool showFilterIcon;

  const SearchbarWidget(
      {super.key,
      this.placeholder = 'Search',
      this.isMapRequired = false,
      this.isOnVenue = false,
      this.isOnCatering = false,
      this.onFilterTap,
      this.onStop,
      this.showFilterIcon = true});
  @override
  SearchbarWidgetState createState() => SearchbarWidgetState();
}

class SearchbarWidgetState extends State<SearchbarWidget> {
  TextEditingController controller = TextEditingController();
  String filter = "";
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: MyInput(
            controller: controller,
            placeholder: widget.placeholder,
            onChange: (f) {
              setState(() {
                filter = f;
              });
            },
            prefixIcon: const Icon(CupertinoIcons.search,
                color: AppColors.textSecondary, size: 20),
            suffixIcon: filter.isEmpty
                ? null
                : GestureDetector(
                    onTap: () {
                      controller.text = "";
                      setState(() {
                        filter = "";
                      });
                      widget.onStop?.call();
                    },
                    child: const Icon(CupertinoIcons.clear,
                        color: AppColors.textSecondary, size: 18)),
          ),
        ),
        if (widget.showFilterIcon) ...[
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () {
              if (controller.text == "") return;
              widget.onFilterTap?.call(controller.text);
            },
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.glassFill,
                borderRadius: BorderRadius.circular(AppRadii.sm),
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: const Icon(IconlyLight.filter_2,
                  color: AppColors.textSecondary, size: 20),
            ),
          ),
        ],
      ],
    );
  }
}
