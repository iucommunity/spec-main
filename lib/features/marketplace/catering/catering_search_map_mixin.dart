part of 'catering_search_map.dart';

mixin CateringSearchMapMixin on State<CateringSearchMap> {
  final Stream<QuerySnapshot> cateringStream =
      FirebaseFirestore.instance.collection('caterings').snapshots();
  GoogleMapController? mapController;
  TextEditingController placeController = TextEditingController();
  CustomInfoWindowController customInfoWindowController =
      CustomInfoWindowController();

  final LatLng _initialPosition =
      const LatLng(32.715736, -117.161087); // San Diego

  BitmapDescriptor? customIcon;
  BitmapDescriptor? selectedIcon;
  String? selectedMarkerId;
  LatLng?
      selectedMarkerPosition; // To track the position of the selected marker

  @override
  void initState() {
    super.initState();
    _setCustomMarker();
    // _cateringDetails.forEach((data) {
    //   FirebaseFirestore.instance
    //       .collection('caterings')
    //       .add(CateringModel.fromMap(data, "").toMap());
    // });
  }

  @override
  void dispose() {
    customInfoWindowController.dispose();
    mapController!.dispose();
    placeController.dispose();
    super.dispose();
  }

  Future<void> _setCustomMarker() async {
    final Uint8List markerIcon =
        await _getBytesFromAsset('assets/icons/fi-sr-marker.png', 50);
    final Uint8List selectedMarkerIcon =
        await _getBytesFromAsset('assets/icons/fi-sr-marker-active.png', 50);

    customIcon = BitmapDescriptor.fromBytes(markerIcon);
    selectedIcon = BitmapDescriptor.fromBytes(selectedMarkerIcon);
    setState(() {});
  }

  Future<Uint8List> _getBytesFromAsset(String path, int width) async {
    ByteData data = await rootBundle.load(path);
    ui.Codec codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(),
      targetWidth: width,
    );
    ui.FrameInfo fi = await codec.getNextFrame();
    return (await fi.image.toByteData(format: ui.ImageByteFormat.png))!
        .buffer
        .asUint8List();
  }

  Set<Marker> _createMarkers(List<CateringModel> caterings) {
    Set<Marker> markers = {};
    for (int i = 0; i < caterings.length; i++) {
      final markerId = i.toString();
      markers.add(
        Marker(
          markerId: MarkerId(markerId),
          position: LatLng(caterings[i].latitude, caterings[i].longitude),
          icon: selectedMarkerId == caterings[i].id
              ? (selectedIcon ?? BitmapDescriptor.defaultMarker)
              : (customIcon ?? BitmapDescriptor.defaultMarker),
          onTap: () {
            setState(() {
              selectedMarkerId = caterings[i].id;
            });
            customInfoWindowController.addInfoWindow!(
                GestureDetector(
                    child: _buildCustomInfoWindow(caterings[i]),
                    onTap: () {
                      // widget.navKey.currentState!.pushNamed(
                      //     MyRoutes.marketPlaceCateringDetails,
                      //     arguments: {'catering_id': selectedMarkerId});
                    }),
                LatLng(caterings[i].latitude, caterings[i].longitude));
          },
        ),
      );
    }
    return markers;
  }

  Future<void> _setMapStyle() async {
    String style = await rootBundle.loadString('assets/map_style.json');
    mapController?.setMapStyle(style);
  }

  LatLngBounds _getLatLngBounds(Set<Marker> markers) {
    double? x0, x1, y0, y1;
    for (Marker marker in markers) {
      if (x0 == null) {
        x0 = x1 = marker.position.latitude;
        y0 = y1 = marker.position.longitude;
      } else {
        if (marker.position.latitude > x1!) x1 = marker.position.latitude;
        if (marker.position.latitude < x0) x0 = marker.position.latitude;
        if (marker.position.longitude > y1!) y1 = marker.position.longitude;
        if (marker.position.longitude < y0!) y0 = marker.position.longitude;
      }
    }
    return LatLngBounds(
      northeast: LatLng(x1!, y1!),
      southwest: LatLng(x0!, y0!),
    );
  }

  Widget _buildCustomInfoWindow(CateringModel catering) {
    return Stack(
      children: [
        SingleChildScrollView(
            child: Container(
          // width: 358,
          decoration: BoxDecoration(
            color: Color(0xff1B1B1B),
            borderRadius: BorderRadius.circular(24.0),
          ),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(24.0),
                    topRight: Radius.circular(24.0)),
                child: ClipRect(
                  child: Align(
                    alignment: Alignment.center,
                    heightFactor:
                        500 / 645, // Display only the middle 100px out of 300px
                    child: Image.asset(
                      "assets/images/venue.png",
                      fit: BoxFit.cover, // Ensure the image fills the width
                    ),
                  ),
                  // clipper: CustomRectClipper(),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Text: Absinthe Private Dining
                    Expanded(
                        child: Text(
                      catering.title,
                      overflow: TextOverflow.fade,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    )),
                    // Text: from $200
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: 'from ',
                            style: TextStyle(
                              color: Color(0xff9BA2A6),
                              fontSize: 12,
                            ),
                          )
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        )),
        Positioned(
          top: 20,
          left: 20,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xff0038F5), Color(0xff9F03FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Image.asset("assets/icons/pok.png"),
                SizedBox(width: 8),
                Text(
                  'French',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 25,
          right: 20,
          child: GestureDetector(
            onTap: () {
              setState(() {
                selectedMarkerId = "";
              }); // Handle close action here
              customInfoWindowController.hideInfoWindow!();
            },
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0x8C232323),
              ),
              child: Icon(
                Icons.close,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
