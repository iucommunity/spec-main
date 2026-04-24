part of 'create_event_page.dart';

mixin CreateEventPageMixin on State<CreateEventPage> {
  // String name = "";
  // String description = "";
  // String type = "";
  String? visibility;
  // bool isCustomVenue = true;
  // String venueId = "";
  // double budget = 0;
  // // List<Ticket> tickets = [];
  String? ptype;
  String? payType;
  bool isOnline = false;
  // String fullyAddress = "";
  // double latitude = 0;
  // double longitude = 0;
  // int maxTicketsPerUser = 0;
  List<XFile> images = [];
  DateTime start = DateTime.now();
  DateTime end = DateTime.now();
  bool supportUSD = false,
      supportUSDC = false,
      onboardingFinished = AuthService.meDetail?.onboardingFinished ?? false;
  List<String> eventTypes = const [
    'Music & Concerts',
    'Sports & Fitness',
    'Food & Drink',
    'Arts & Exhibitions',
    'Workshops & Networking',
  ];
  String? category;

  final TextEditingController nameController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController budgetController = TextEditingController();
  final TextEditingController maxTicketsController = TextEditingController();
  final TextEditingController priceController = TextEditingController();

  final TextEditingController ticketCountController = TextEditingController();
  final TextEditingController ticketDescriptionController =
      TextEditingController();
  final TextEditingController minAttendanceController = TextEditingController();
  final TextEditingController durationController = TextEditingController();
  final List<Ticket> _tickets = [];

  void _addTicket() {
    if (payType == null) {
      AppHelper.showAlert(
        context: context,
        content: 'Please select a payment option (USD or USDC) before adding tickets',
      );
      return;
    }
    final String ticketCount = ticketCountController.text;
    final String price = priceController.text;
    if (ticketCount.isEmpty || price.isEmpty) return;
    setState(() {
      _tickets.add(Ticket(
        price: double.parse(price),
        quantity: int.parse(ticketCount),
        description: ticketDescriptionController.text.trim(),
      ));
    });
    ticketCountController.clear();
    priceController.clear();
    ticketDescriptionController.clear();
  }

  determinePayType() {
    if (supportUSD && supportUSDC) {
      payType = "Both";
    } else if (supportUSD) {
      payType = "USD";
    } else if (supportUSDC) {
      payType = "USDC";
    } else {
      payType = null;
    }
  }

  onConnectStripe() async {
    final result = await AppHelper.showAccountOnboardingPage(context);
    if (result == true) {
      AuthService.meDetail!.onboardingFinished = true;
      setState(() {
        onboardingFinished = true;
      });
    }
  }

  onConnectWallet() async {
    await ReownHelper()
        .appKitModal
        .openModalView(const ReownAppKitModalMainWalletsPage());
    setState(() {
      AuthService.meDetail!.walletAddress =
          ReownHelper().getWalletAddress() ?? '';
    });
  }

  onCreate() async {
    if (ptype == 'Free') {
      payType = 'Free';
    }
    if (images.isEmpty) {
      AppHelper.showAlert(
          context: context, content: 'Please upload at least one image');
      return;
    } else if (nameController.text.isEmpty) {
      AppHelper.showAlert(context: context, content: 'Please enter a name');
      return;
    } else if (descriptionController.text.isEmpty) {
      AppHelper.showAlert(
          context: context, content: 'Please enter a description');
      return;
    } else if (category == null) {
      AppHelper.showAlert(
          context: context, content: 'Please select a category');
      return;
    } else if (start.isBefore(DateTime.now())) {
      AppHelper.showAlert(
          context: context, content: 'Please select a future date');
      return;
    } else if (end.isBefore(start)) {
      AppHelper.showAlert(
          context: context, content: 'Please select a valid date range');
      return;
    } else if (budgetController.text.isEmpty) {
      AppHelper.showAlert(context: context, content: 'Please enter a budget');
      return;
    } else if (visibility == null) {
      AppHelper.showAlert(
          context: context, content: 'Please select an event type');
      return;
    } else if (visibility == 'public') {
      if (ptype == null) {
        AppHelper.showAlert(
            context: context,
            content: 'Please select whether the tickets are free or paid');
        return;
      } else if (ptype == 'Paid') {
        if (_tickets.isEmpty) {
          AppHelper.showAlert(
              context: context, content: 'Please add at least one ticket');
          return;
        } else if (!isOnline && maxTicketsController.text.isEmpty) {
          AppHelper.showAlert(
              context: context, content: 'Please enter a max ticket count');
          return;
        } else if (!isOnline && minAttendanceController.text.isEmpty) {
          AppHelper.showAlert(
              context: context, content: 'Please enter a minimum attendance percentage');
          return;
        }
      }
    }
    final result = await AppHelper.showAlert(
      barrierDismissible: false,
      context: context,
      title: 'Heads Up',
      content:
          'Please note that images, title, description, venue, and date & time can\'t be updated after 2 days before the event start time. Please make sure everything looks good!',
      showCancelButton: true,
    );
    if (result == 'Cancel' || result == null || !mounted) return;

    AppHelper.setShowLoading(true);
    List<String> urls = [];
    String eventId = FirebaseFirestore.instance.collection('events').doc().id;
    try {
      if (images.isNotEmpty) {
        urls = await FirebaseService.storeImagesAndGetUrl(
            images.map((file) => file.path).toList(),
            'events/$eventId');
        if (urls.isEmpty) {
          AppHelper.setShowLoading(false);
          AppHelper.showAlert(
              context: context, content: 'Failed to upload images');
          return;
        }
      }
      await EventService.createEvent(
        eventId: eventId,
        budget: double.parse(budgetController.text),
        name: nameController.text,
        category: category!,
        description: descriptionController.text,
        urls: urls,
        start: start,
        end: end,
        tickets: _tickets,
        maxTicketsPerUser: maxTicketsController.text.isEmpty
            ? null
            : int.parse(maxTicketsController.text),
        minAttendancePercent: minAttendanceController.text.isEmpty
            ? null
            : int.parse(minAttendanceController.text),
        payType: payType,
        visibility: visibility!,
        isOnline: isOnline,
      );
      context.pop();
    } on FirebaseFunctionsException catch (error) {
      AppHelper.showAlert(
          context: context, content: error.message ?? 'Failed to create event');
    } finally {
      AppHelper.setShowLoading(false);
    }
  }
}
