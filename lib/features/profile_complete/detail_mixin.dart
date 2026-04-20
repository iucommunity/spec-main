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
      debugPrint('Profile init error: $e');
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
        AppHelper.setShowLoading(false);
        if (!mounted) return;
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text(
              'Address Not Found',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            content: const Text(
              'We couldn\'t find the location for the address you entered. '
              'Please make sure you have filled in your full street address, '
              'city, state, and zip code correctly, then try again.',
              style: TextStyle(color: AppColors.textSecondary, height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('OK',
                    style: TextStyle(color: AppColors.primary)),
              ),
            ],
          ),
        );
        return;
      }
      // Ensure the auth token reflects emailVerified before calling
      // the Cloud Function, which requires it.
      await AuthService.me?.reload();
      await AuthService.me?.getIdToken(true);

      // Use validated address components from Google's Geocoding API
      final validatedAddress = (coordinates['address'] as String? ?? '').trim();
      final validatedCity = (coordinates['city'] as String? ?? '').trim();
      final validatedState = (coordinates['state'] as String? ?? '').trim();
      final validatedZipCode = (coordinates['zip_code'] as String? ?? '').trim();

      // address1 (apt/suite) remains user-entered as Google doesn't parse it separately
      final address1 = address1Controller.text;

      // Use validated values if available, otherwise use user-entered values
      final finalAddress = validatedAddress.isNotEmpty ? validatedAddress : addressController.text;
      final finalCity = validatedCity.isNotEmpty ? validatedCity : selectedCity!.name;
      final finalState = validatedState.isNotEmpty ? validatedState : selectedState!.isoCode;
      final finalZipCode = validatedZipCode.isNotEmpty ? validatedZipCode : zipcodeController.text;

      debugPrint('Final profile data:');
      debugPrint('  address: $finalAddress');
      debugPrint('  address1: $address1');
      debugPrint('  city: $finalCity');
      debugPrint('  state: $finalState');
      debugPrint('  zip_code: $finalZipCode');

      await UserService.createProfile(
        firstNameController.text,
        lastNameController.text,
        phoneNumber.completeNumber,
        finalAddress,
        address1,
        finalCity,
        finalState,
        selectedCountryCode!,
        finalZipCode,
        coordinates['full_address'] as String,
        coordinates['latitude'] as double,
        coordinates['longitude'] as double,
      );
      // Fetch the newly created user doc and cache it so that
      // Edit Profile (and other pages) can read AuthService.meDetail.
      final uid = AuthService.me?.uid;
      if (uid == null) {
        throw Exception('User not authenticated');
      }
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      if (snapshot.exists && snapshot.data() != null) {
        AuthService.meDetail =
            UserModel.fromJson(snapshot.data()!, snapshot.id);
      }
      if (!mounted) return;
      context.go('/my_events');
    } on Exception catch (e) {
      debugPrint('createProfile error: $e');
      if (e.toString().contains('Exception') && mounted) {
        final retry = await AppHelper.showAlert(
          context: context,
          content: 'Failed to get your location. Please check your address and try again.',
          showCancelButton: true,
        );
        if (retry == 'OK') {
          AppHelper.setShowLoading(false);
          setState(() => isUploading = false);
          onContinue();
          return;
        }
      } else if (mounted) {
        AppHelper.showAlert(
            context: context, content: 'Failed to update profile');
      }
    } catch (e) {
      debugPrint('createProfile error: $e');
      if (mounted) {
        AppHelper.showAlert(
            context: context, content: 'Failed to update profile');
      }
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
