import 'package:flutter/cupertino.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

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
      spacing: 10,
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
            prefixIcon:
                const Icon(CupertinoIcons.search, color: ColorConstants.icon),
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
                        color: ColorConstants.icon)),
          ),
        ),
        if (widget.showFilterIcon)
          GestureDetector(
              onTap: () {
                if (controller.text == "") return;
                widget.onFilterTap?.call(controller.text);
              },
              child: Icon(IconlyLight.filter_2, color: ColorConstants.icon,)),
        // widget.isMapRequired
        //     ? TextButton(
        //         onPressed: () {
        //           if (widget.isOnVenue) {
        //             Navigator.of(context)
        //                 .pushNamed(MyRoutes.marketPlaceVenueMapSearch);
        //           } else if (widget.isOnCatering) {
        //             Navigator.of(context)
        //                 .pushNamed(MyRoutes.marketPlaceCateringMapSearch);
        //           }
        //         },
        //         child: const Text(
        //           'Open Map',
        //           style: TextStyle(
        //             decoration: TextDecoration.underline,
        //             decorationColor: Color(0xffFF1DA5),
        //             color: Color(0xffFF1DA5),
        //             fontWeight: FontWeight.w300,
        //           ),
        //         ),
        //       )
        //     : Container(),
      ],
    );
  }
}
