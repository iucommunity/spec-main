part of 'venue_search_map.dart';

mixin VenueSearchMapMixin on State<VenueSearchMap> {
  final Stream<QuerySnapshot> venueStream =
      FirebaseFirestore.instance.collection('venues').snapshots();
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

  Set<Marker> _createMarkers(List<VenueModel> venues) {
    Set<Marker> markers = {};
    for (int i = 0; i < venues.length; i++) {
      markers.add(
        Marker(
          markerId: MarkerId(venues[i].id),
          position: LatLng(venues[i].latitude, venues[i].longitude),
          icon: selectedMarkerId == venues[i].id
              ? (selectedIcon ?? BitmapDescriptor.defaultMarker)
              : (customIcon ?? BitmapDescriptor.defaultMarker),
          onTap: () {
            setState(() {
              selectedMarkerId = venues[i].id;
            });
            customInfoWindowController.addInfoWindow!(
                GestureDetector(
                    child: _buildCustomInfoWindow(venues[i]),
                    onTap: () {
                      // widget.navKey.currentState!.pushNamed(
                      //     MyRoutes.marketPlaceVenueDetails,
                      //     arguments: {'venue_id': selectedMarkerId});
                    }),
                LatLng(venues[i].latitude, venues[i].longitude));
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

  Widget _buildCustomInfoWindow(VenueModel venue) {
    return Stack(
      children: [
        SingleChildScrollView(
            child: Container(
          decoration: BoxDecoration(
            color: const Color(0xff1B1B1B),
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
                        300 / 645, // Display only the middle 100px out of 300px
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            venue.title,
                            overflow: TextOverflow.fade,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const Text(
                          '• 1.04 mi',
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      overflow: TextOverflow.fade,
                      venue.fullAddress,
                      style: const TextStyle(
                        color: Color(0xffFF1DA5),
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 8.0),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                            color: Colors.grey), // Border color
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(8.0), // Border radius
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12.0, vertical: 8.0),
                      ),
                      onPressed: () {
                        // Handle button press
                      },
                      child: const Text(
                        'Reservation Required',
                        style: TextStyle(
                          color: Color(0xffEAECED), // Button text color
                          fontSize: 12,
                        ),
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
              gradient: ColorConstants.gradient,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Image.asset("assets/icons/food.png"),
                const SizedBox(width: 8),
                const Text(
                  'Food & Drink',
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
              });
              customInfoWindowController.hideInfoWindow!();
            },
            child: Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0x8C232323),
              ),
              child: const Icon(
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
