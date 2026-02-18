part of 'detail_view.dart';

mixin DetailMixin on State<ProfileCompletePage> {
  late TextEditingController firstNameController;
  late TextEditingController lastNameController;
  late TextEditingController addressController;
  late TextEditingController address1Controller;
  late TextEditingController zipcodeController;
  late PhoneNumber phoneNumber;
  late final FocusNode focusNode;
  bool isPhoneValid = false;
  bool isUploading = false;
  final LocationService _locationService = LocationService();

  List<country_state_city.State> states = [];
  List<country_state_city.City> cities = [];
  country_state_city.State? selectedState;
  String? selectedCountry;
  String? selectedCountryCode;
  country_state_city.City? selectedCity;

  @override
  void initState() {
    firstNameController = TextEditingController();
    lastNameController = TextEditingController();
    addressController = TextEditingController();
    address1Controller = TextEditingController();
    zipcodeController = TextEditingController();
    focusNode = FocusNode();
    try {
      selectedCountry = 'United States';
      selectedCountryCode = 'US';
      country_state_city.getStatesOfCountry('US').then((data) {
        if (!mounted) return;
        setState(() {
          states = data;
        });
      });
    } catch (e) {
      print(e);
    }

    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
    firstNameController.dispose();
    lastNameController.dispose();
    addressController.dispose();
    address1Controller.dispose();
    zipcodeController.dispose();
    focusNode.dispose();
  }

  onContinue() async {
    if (firstNameController.text.isEmpty ||
        lastNameController.text.isEmpty ||
        addressController.text.isEmpty ||
        selectedCountry == null ||
        zipcodeController.text.isEmpty ||
        selectedState == null ||
        !isPhoneValid) {
      AppHelper.showAlert(
          context: context, content: 'Please provide the required information');
      return;
    }
    setState(() {
      isUploading = true;
    });
    AppHelper.setShowLoading(true);
    try {
      final coordinates = await _locationService.getCoordinates(
          '${addressController.text} ${address1Controller.text}, ${selectedCity?.name}, ${selectedState?.name} ${zipcodeController.text}, $selectedCountry');
      if (coordinates == null) {
        AppHelper.showAlert(context: context, content: 'No such address');
        return;
      }
      // Ensure the auth token reflects emailVerified before calling
      // the Cloud Function, which requires it.
      await AuthService.me?.reload();
      await AuthService.me?.getIdToken(true);
      await UserService.createProfile(
        firstNameController.text,
        lastNameController.text,
        phoneNumber.completeNumber,
        addressController.text,
        address1Controller.text,
        selectedCity!.name,
        selectedState!.isoCode,
        selectedCountryCode!,
        zipcodeController.text,
        coordinates['full_address'] as String,
        coordinates['latitude'] as double,
        coordinates['longitude'] as double,
      );
      // Fetch the newly created user doc and cache it so that
      // Edit Profile (and other pages) can read AuthService.meDetail.
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(AuthService.me!.uid)
          .get();
      if (snapshot.exists && snapshot.data() != null) {
        AuthService.meDetail =
            UserModel.fromJson(snapshot.data()!, snapshot.id);
      }
      if (!mounted) return;
      context.go('/my_events');
    } catch (e) {
      print('createProfile error: $e');
      AppHelper.showAlert(
          context: context, content: 'Failed to update profile');
    } finally {
      AppHelper.setShowLoading(false);
      setState(() {
        isUploading = false;
      });
    }
  }

  phoneNumberChanged(PhoneNumber number, isValid) {
    phoneNumber = number;
    isPhoneValid = isValid;
  }
}
