import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/design/tokens.dart';

class SearchbarWidget extends StatefulWidget {
  final String placeholder;
  final Function(String)? onFilterTap;
  final Function()? onStop;
  final Function()? onMapTap;
  final bool showMapIcon;

  const SearchbarWidget({
    super.key,
    this.placeholder = 'Search',
    this.onFilterTap,
    this.onStop,
    this.onMapTap,
    this.showMapIcon = true,
  });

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
            suffixIcon: filter.isEmpty
                ? GestureDetector(
                    onTap: () {
                      if (controller.text.isEmpty) return;
                      widget.onFilterTap?.call(controller.text);
                    },
                    child: const Icon(CupertinoIcons.search,
                        color: AppColors.textSecondary, size: 20),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: () {
                          widget.onFilterTap?.call(controller.text);
                        },
                        child: const Icon(CupertinoIcons.search,
                            color: AppColors.primary, size: 20),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () {
                          controller.text = "";
                          setState(() {
                            filter = "";
                          });
                          widget.onStop?.call();
                        },
                        child: const Icon(CupertinoIcons.clear,
                            color: AppColors.textSecondary, size: 18),
                      ),
                    ],
                  ),
          ),
        ),
        if (widget.showMapIcon) ...[
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => widget.onMapTap?.call(),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.glassFill,
                borderRadius: BorderRadius.circular(AppRadii.sm),
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: const Icon(Icons.location_on_outlined,
                  color: AppColors.textSecondary, size: 20),
            ),
          ),
        ],
      ],
    );
  }
}
