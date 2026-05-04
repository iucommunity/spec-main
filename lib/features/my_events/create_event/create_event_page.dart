import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:reown_appkit/modal/pages/public/appkit_modal_main_wallets_page.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:omni_datetime_picker/omni_datetime_picker.dart';
import 'package:spectraven/common/components/dropdown/custom_dropdown.dart';
import 'package:spectraven/common/components/new/datetime_range.dart';
import 'package:spectraven/common/components/new/my_button.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/helpers/reown_helper.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/event_service.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/services/firebase_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
part 'create_event_page_mixin.dart';

class CreateEventPage extends StatefulWidget {
  const CreateEventPage({super.key});

  @override
  _CreateEventPageState createState() => _CreateEventPageState();
}

class _CreateEventPageState extends State<CreateEventPage>
    with CreateEventPageMixin {
  // Cached subscription handlers so we can unsubscribe in dispose. Typed as
  // `dynamic` because Reown's event payload types are package-internal — we
  // don't actually inspect the event, just react to it.
  void Function(dynamic)? _onWalletConnect;
  void Function(dynamic)? _onWalletDisconnect;

  @override
  void initState() {
    super.initState();
    // The wallet's true connection state lives on Reown's appKitModal session
    // (it's the same modal whether the user connected from the billing page
    // or from the inline button below). Subscribing to its connect /
    // disconnect events lets this page react in real time when the user
    // toggles their wallet on the billing page and navigates back.
    final modal = ReownHelper().appKitModal;
    _onWalletConnect = (_) {
      if (!mounted) return;
      // Mirror the address into AuthService so other screens that still
      // read `meDetail.walletAddress` see the connection too.
      AuthService.meDetail!.walletAddress =
          ReownHelper().getWalletAddress() ?? '';
      setState(() {});
    };
    _onWalletDisconnect = (_) {
      if (!mounted) return;
      AuthService.meDetail!.walletAddress = '';
      setState(() {
        // If USDC was selected as a payment option, drop it — it's no
        // longer payable without a connected wallet.
        if (supportUSDC) {
          supportUSDC = false;
          determinePayType();
        }
      });
    };
    modal.onModalConnect.subscribe(_onWalletConnect!);
    modal.onModalDisconnect.subscribe(_onWalletDisconnect!);
  }

  /// Source of truth for "is the wallet currently connected?" — reads the
  /// live Reown session instead of the cached `AuthService.meDetail.walletAddress`,
  /// so connections made on the Billing page are immediately reflected here
  /// without needing to reopen the create-event screen.
  bool get _isWalletConnected =>
      (ReownHelper().getWalletAddress() ?? '').isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: AppScaffold(
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title: const Text(
            'Create New Event',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          iconTheme: const IconThemeData(color: AppColors.textPrimary),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Cover image picker ──
              GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  ImagePicker()
                      .pickMultiImage()
                      .then((selectedImages) {
                    setState(() {
                      images = selectedImages.take(4).toList();
                    });
                  }).catchError((error) {});
                },
                child: images.isEmpty
                    ? DottedBorder(
                        options: RoundedRectDottedBorderOptions(
                          dashPattern: const [16, 8],
                          radius: const Radius.circular(20),
                          color: AppColors.primary,
                        ),
                        child: SizedBox(
                          height: 200,
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(CupertinoIcons.photo_on_rectangle,
                                    size: 36, color: AppColors.textMuted),
                                SizedBox(height: 8),
                                Text(
                                  'Add Cover Photos',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : Container(
                        height: 200,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          image: DecorationImage(
                            fit: BoxFit.cover,
                            image: FileImage(File(images[0].path)),
                          ),
                        ),
                      ),
              ),

              // Secondary images
              if (images.length > 1) ...[
                const SizedBox(height: 12),
                Row(
                  spacing: 12,
                  children: images.sublist(1).map((image) {
                    return Expanded(
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(image.path),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],

              const SizedBox(height: 28),

              // ── Event Format Selector (Online/Offline) ──
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Event Format',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => isOnline = false),
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              color: !isOnline
                                  ? AppColors.glassFill
                                  : AppColors.glassFill.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(AppRadii.md),
                              border: Border.all(
                                color: !isOnline
                                    ? AppColors.primary
                                    : AppColors.glassBorder,
                                width: !isOnline ? 2 : 1,
                              ),
                            ),
                            // Circle pinned to far left, label pinned to far right.
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: !isOnline
                                          ? AppColors.primary
                                          : AppColors.textMuted,
                                      width: 2,
                                    ),
                                  ),
                                  child: !isOnline
                                      ? Center(
                                          child: Container(
                                            width: 10,
                                            height: 10,
                                            decoration: const BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        )
                                      : null,
                                ),
                                const Text(
                                  'Offline',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => isOnline = true),
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              color: isOnline
                                  ? AppColors.glassFill
                                  : AppColors.glassFill.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(AppRadii.md),
                              border: Border.all(
                                color: isOnline
                                    ? AppColors.primary
                                    : AppColors.glassBorder,
                                width: isOnline ? 2 : 1,
                              ),
                            ),
                            // Circle pinned to far left, label pinned to far right.
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isOnline
                                          ? AppColors.primary
                                          : AppColors.textMuted,
                                      width: 2,
                                    ),
                                  ),
                                  child: isOnline
                                      ? Center(
                                          child: Container(
                                            width: 10,
                                            height: 10,
                                            decoration: const BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        )
                                      : null,
                                ),
                                const Text(
                                  'Online',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // ── Section header ──
              const Text(
                'Event Details',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 20),

              // ── Form fields ──
              Column(
                spacing: 16,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MyInput(
                    label: 'Event Name',
                    controller: nameController,
                  ),
                  MyInput(
                    label: 'Description',
                    keyboardType: TextInputType.multiline,
                    multiline: true,
                    controller: descriptionController,
                  ),
                  CustomDropdown(
                    onSelected: (val) {
                      setState(() {
                        category = val;
                      });
                    },
                    value: category,
                    placeholder: 'Category',
                    label: 'Category',
                    options: eventTypes
                        .map((type) => MapEntry(type, type))
                        .toList(),
                  ),
                  if (isOnline)
                    Column(
                      spacing: 16,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 8,
                          children: [
                            const Text(
                              'Start Date & Time',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            _OnlineStartDateTimePicker(
                              onStartChanged: (newStart) {
                                setState(() {
                                  start = newStart;
                                  if (durationController.text.isNotEmpty) {
                                    final duration = int.tryParse(durationController.text) ?? 0;
                                    end = start.add(Duration(minutes: duration));
                                  }
                                });
                              },
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 8,
                          children: [
                            const Text(
                              'Live Stream Duration (minutes)',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const Text(
                              'Maximum duration is 20 minutes',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                            MyInput(
                              label: '',
                              controller: durationController,
                              keyboardType: TextInputType.number,
                              placeholder: 'Enter duration (max 20 mins)',
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(RegExp(r'(^\d*)'))
                              ],
                              onChange: (value) {
                                setState(() {
                                  final duration = int.tryParse(value) ?? 0;
                                  if (duration > 20) {
                                    durationController.text = '20';
                                    final d = 20;
                                    end = start.add(Duration(minutes: d));
                                  } else {
                                    end = start.add(Duration(minutes: duration));
                                  }
                                });
                              },
                            ),
                          ],
                        ),
                      ],
                    )
                  else
                    DateTimeRangeSelector(
                      label: 'Date & Time',
                      onChange: (s, e) {
                        setState(() {
                          start = s;
                          end = e;
                        });
                      },
                    ),
                  MyInput(
                    label: 'Budget',
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'(^\d*\.?\d*)'))
                    ],
                    controller: budgetController,
                    prefixIcon: const Icon(
                      CupertinoIcons.money_dollar,
                      color: AppColors.textMuted,
                    ),
                  ),
                  CustomDropdown(
                    onSelected: (val) {
                      setState(() {
                        visibility = val;
                      });
                    },
                    value: visibility,
                    label: 'Event Type',
                    options: const [
                      MapEntry('Private', 'private'),
                      MapEntry('Public', 'public'),
                    ],
                  ),
                  if (visibility == 'public')
                    Column(spacing: 16, children: [
                      CustomDropdown(
                        onSelected: (val) {
                          setState(() {
                            ptype = val;
                          });
                        },
                        value: ptype,
                        label: 'Ticket Type',
                        options: const [
                          MapEntry('Free', 'Free'),
                          MapEntry('Paid', 'Paid'),
                        ],
                      ),
                      if (ptype == 'Paid')
                        Column(
                          spacing: 16,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!isOnline)
                              MyInput(
                                label: 'Maximum tickets per user',
                                controller: maxTicketsController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                      RegExp(r'(^\d*)'))
                                ],
                              ),

                            // ── Payment options ──
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Supported Payment Options',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const Padding(
                                  padding: EdgeInsets.only(bottom: 10),
                                  child: Text(
                                    'Connecting a crypto wallet is recommended — attendees pay no network fees, payouts are instant after the event, and NFT ticket processing is smoother.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textMuted,
                                      height: 1.4,
                                    ),
                                  ),
                                ),

                                // USD row
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: AppColors.glassFill,
                                    borderRadius:
                                        BorderRadius.circular(AppRadii.sm),
                                    border: Border.all(
                                        color: AppColors.glassBorder),
                                  ),
                                  child: Row(
                                    children: [
                                      CupertinoCheckbox(
                                        activeColor: AppColors.primary,
                                        value: supportUSD,
                                        onChanged: (val) {
                                          if (supportUSDC == false &&
                                              val == false) {
                                            return;
                                          }
                                          if (onboardingFinished) {
                                            setState(() {
                                              supportUSD = val!;
                                              determinePayType();
                                            });
                                          }
                                        },
                                      ),
                                      const Text(
                                        'USD',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const Spacer(),
                                      onboardingFinished
                                          ? const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.check_circle_rounded,
                                                  color: AppColors.success,
                                                  size: 16,
                                                ),
                                                SizedBox(width: 6),
                                                Text(
                                                  'Connected',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w500,
                                                    color: AppColors.success,
                                                  ),
                                                ),
                                              ],
                                            )
                                          : _buildCompactButton(
                                              'Connect Stripe',
                                              onConnectStripe,
                                            ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),

                                // USDC row
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: AppColors.glassFill,
                                    borderRadius:
                                        BorderRadius.circular(AppRadii.sm),
                                    border: Border.all(
                                        color: AppColors.glassBorder),
                                  ),
                                  child: Row(
                                    children: [
                                      CupertinoCheckbox(
                                        activeColor: AppColors.primary,
                                        value: supportUSDC,
                                        onChanged: (val) {
                                          if (supportUSD == false &&
                                              val == false) {
                                            return;
                                          }
                                          // Read the LIVE wallet state — not
                                          // the stale cached AuthService
                                          // value — so a wallet connected
                                          // from the billing page is
                                          // immediately accepted here.
                                          if (_isWalletConnected) {
                                            setState(() {
                                              supportUSDC = val!;
                                              determinePayType();
                                            });
                                          }
                                        },
                                      ),
                                      const Text(
                                        'USDC',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const Spacer(),
                                      _isWalletConnected
                                          ? const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.check_circle_rounded,
                                                  color: AppColors.success,
                                                  size: 16,
                                                ),
                                                SizedBox(width: 6),
                                                Text(
                                                  'Connected',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w500,
                                                    color: AppColors.success,
                                                  ),
                                                ),
                                              ],
                                            )
                                          : _buildCompactButton(
                                              'Connect Wallet',
                                              onConnectWallet,
                                            ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            // ── Minimum attendance percentage ──
                            if (!isOnline)
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.glassFill,
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.md),
                                  border: Border.all(
                                      color: AppColors.glassBorder),
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Minimum Attendance %',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'Set the minimum percentage of ticket holders who must attend (QR verified) '
                                      'for the event to be considered successful. If attendance falls below this '
                                      'percentage after the event ends, it will be automatically cancelled '
                                      'and all ticket holders will be refunded.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                        height: 1.4,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    MyInput(
                                      label: 'Percentage (0-100)',
                                      controller: minAttendanceController,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.allow(
                                            RegExp(r'(^\d*)'))
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                            // Price, Quantity & Add
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              spacing: 10,
                              children: [
                                Expanded(
                                  child: MyInput(
                                    label: 'Price',
                                    controller: priceController,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                          RegExp(r'(^\d*\.?\d*)'))
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: MyInput(
                                    label: 'Qty',
                                    controller: ticketCountController,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                          RegExp(r'(^\d*)'))
                                    ],
                                  ),
                                ),
                                GestureDetector(
                                  onTap: _addTicket,
                                  child: Container(
                                    height: 48,
                                    width: 48,
                                    decoration: BoxDecoration(
                                      gradient: AppGradients.primary,
                                      borderRadius: BorderRadius.circular(
                                          AppRadii.sm),
                                    ),
                                    child: const Icon(
                                      Icons.add_rounded,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            MyInput(
                              label: 'Description',
                              controller: ticketDescriptionController,
                              placeholder: "What's included with this ticket?",
                            ),

                            // Tickets list
                            if (_tickets.isNotEmpty)
                              ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxHeight: 250),
                                child: ListView.separated(
                                  shrinkWrap: true,
                                  itemCount: _tickets.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    final ticket = _tickets[index];
                                    return Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 12),
                                      decoration: BoxDecoration(
                                        color: AppColors.glassFill,
                                        borderRadius: BorderRadius.circular(
                                            AppRadii.sm),
                                        border: Border.all(
                                            color: AppColors.glassBorder),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  '#${index + 1}  ${AppHelper.priceToStringByType(ticket.price!, payType!)}  ×  ${ticket.quantity}',
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    color:
                                                        AppColors.textPrimary,
                                                  ),
                                                ),
                                                if (ticket
                                                    .description.isNotEmpty)
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                            top: 4),
                                                    child: Text(
                                                      ticket.description,
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        color: AppColors
                                                            .textMuted,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          GestureDetector(
                                            onTap: () {
                                              setState(() {
                                                _tickets.removeAt(index);
                                              });
                                            },
                                            child: const Icon(
                                              Icons
                                                  .remove_circle_outline_rounded,
                                              color: AppColors.error,
                                              size: 20,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                    ]),
                ],
              ),

              const SizedBox(height: 32),
              MyButton(
                buttonText: 'Create Event',
                onPressed: onCreate,
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactButton(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.xs),
          border: Border.all(color: AppColors.primary),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    // Unsubscribe from Reown's wallet event stream so the page can be GC'd
    // and we don't leak stale closures across navigations.
    final modal = ReownHelper().appKitModal;
    if (_onWalletConnect != null) {
      modal.onModalConnect.unsubscribe(_onWalletConnect!);
    }
    if (_onWalletDisconnect != null) {
      modal.onModalDisconnect.unsubscribe(_onWalletDisconnect!);
    }
    super.dispose();
  }
}

class _OnlineStartDateTimePicker extends StatefulWidget {
  final Function(DateTime) onStartChanged;
  const _OnlineStartDateTimePicker({required this.onStartChanged});

  @override
  State<_OnlineStartDateTimePicker> createState() =>
      _OnlineStartDateTimePickerState();
}

class _OnlineStartDateTimePickerState extends State<_OnlineStartDateTimePicker> {
  final TextEditingController _controller = TextEditingController();
  DateTime? _selectedStart;

  static final DateFormat _displayFormat = DateFormat('MMM d, yyyy h:mm a');

  Future<void> _pickStart() async {
    final now = DateTime.now();
    final minTime = now.add(const Duration(minutes: 5));

    final picked = await showOmniDateTimePicker(
      context: context,
      initialDate: _selectedStart ?? minTime,
      firstDate: now,
    );
    if (picked == null || !mounted) return;

    var start = picked;
    if (_isSameDay(start, now) && start.isBefore(minTime)) {
      start = minTime;
    }

    setState(() {
      _selectedStart = start;
      _controller.text = _displayFormat.format(start);
    });

    widget.onStartChanged(start);
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoTextField(
      controller: _controller,
      onTap: _pickStart,
      style: const TextStyle(
        fontSize: 14,
        color: AppColors.textPrimary,
        height: 1.5,
      ),
      placeholder: 'Start Date & Time',
      readOnly: true,
      placeholderStyle: const TextStyle(
        fontSize: 14,
        color: AppColors.textMuted,
        height: 1.5,
      ),
      prefix: const Padding(
        padding: EdgeInsets.only(left: 8),
        child: Icon(
          CupertinoIcons.calendar,
          color: AppColors.textMuted,
        ),
      ),
      suffix: const Padding(
        padding: EdgeInsets.only(right: 8),
        child: Icon(
          Icons.keyboard_arrow_down,
          color: AppColors.textMuted,
        ),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.sm),
        border: Border.all(color: AppColors.glassBorder),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
