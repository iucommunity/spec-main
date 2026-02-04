import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:googleapis/connectors/v1.dart';
import 'package:image_picker/image_picker.dart';
import 'package:reown_appkit/modal/pages/public/appkit_modal_main_wallets_page.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/components/dropdown/custom_dropdown.dart';
import 'package:spectraven/common/components/new/custom_divider.dart';
import 'package:spectraven/common/components/new/datetime_range.dart';
import 'package:spectraven/common/components/new/my_button.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/helpers/reown_helper.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/event_service.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/services/firebase_service.dart';
import 'package:uuid/uuid.dart';
part 'create_event_page_mixin.dart';

class CreateEventPage extends StatefulWidget {
  const CreateEventPage({super.key});

  @override
  _CreateEventPageState createState() => _CreateEventPageState();
}

class _CreateEventPageState extends State<CreateEventPage>
    with CreateEventPageMixin {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: CupertinoPageScaffold(
            navigationBar: CupertinoNavigationBar(
              middle: Text("Create New Event"),
            ),
            child: SafeArea(
                child: SingleChildScrollView(
                    child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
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
                                          dashPattern: [16, 8],
                                          radius: Radius.circular(24),
                                          color: ColorConstants.primaryBlue),
                                      child: SizedBox(
                                          height: 200,
                                          child: Center(
                                              child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                Icon(CupertinoIcons.plus),
                                                Text("Add Cover Photos",
                                                    style: TextStyle(
                                                        color: ColorConstants
                                                            .hint))
                                              ]))))
                                  : Container(
                                      height: 200,
                                      decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(24),
                                          image: DecorationImage(
                                              fit: BoxFit.cover,
                                              image: FileImage(
                                                  File(images[0].path))))),
                            ),
                            if (images.length > 1)
                              Column(children: [
                                const SizedBox(height: 16),
                                Row(
                                  spacing: 16,
                                  children: images
                                      .sublist(1)
                                      .map((image) => Container(
                                          height: (MediaQuery.of(context)
                                                      .size
                                                      .width -
                                                  96) /
                                              4,
                                          width: (MediaQuery.of(context)
                                                      .size
                                                      .width -
                                                  96) /
                                              4,
                                          decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              image: DecorationImage(
                                                  fit: BoxFit.cover,
                                                  image: FileImage(
                                                      File(image.path))))))
                                      .toList(),
                                )
                              ]),
                            CustomDivider(),
                            Text("Event Details", style: TextStyles.textBold),
                            SizedBox(height: 24),
                            Column(
                                spacing: 16,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  MyInput(
                                    label: "Event Name",
                                    controller: nameController,
                                  ),
                                  MyInput(
                                    label: "Description",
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
                                          .toList()),
                                  DateTimeRangeSelector(
                                      label: "Date & Time",
                                      onChange: (s, e) {
                                        setState(() {
                                          start = s;
                                          end = e;
                                        });
                                      }),
                                  MyInput(
                                    label: "Budget",
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                          RegExp(r'(^\d*\.?\d*)'))
                                    ],
                                    controller: budgetController,
                                    prefixIcon: Icon(
                                      CupertinoIcons.money_dollar,
                                      color: ColorConstants.icon,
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
                                      options: [
                                        MapEntry('Private', 'private'),
                                        MapEntry('Public', 'public')
                                      ]),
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
                                          options: [
                                            MapEntry('Free', 'Free'),
                                            MapEntry('Paid', 'Paid')
                                          ]),
                                      if (ptype == 'Paid')
                                        Column(
                                            spacing: 16,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              MyInput(
                                                label:
                                                    'Maximum tickets per user',
                                                controller:
                                                    maxTicketsController,
                                                keyboardType:
                                                    TextInputType.number,
                                                inputFormatters: [
                                                  FilteringTextInputFormatter
                                                      .allow(RegExp(r'(^\d*)'))
                                                ],
                                              ),
                                              Column(
                                                spacing: 8,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    "Supported Payment Options",
                                                    style: TextStyles.label,
                                                  ),
                                                  Row(
                                                    children: [
                                                      CupertinoCheckbox(
                                                          activeColor:
                                                              ColorConstants
                                                                  .primaryBlue,
                                                          value: supportUSD,
                                                          onChanged: (val) {
                                                            if (supportUSDC ==
                                                                    false &&
                                                                val == false) {
                                                              return;
                                                            }
                                                            if (onboardingFinished) {
                                                              setState(() {
                                                                supportUSD =
                                                                    val!;
                                                                determinePayType();
                                                              });
                                                            }
                                                          }),
                                                      const Text("USD"),
                                                      const Spacer(),
                                                      onboardingFinished
                                                          ? Row(
                                                              spacing: 8,
                                                              children: [
                                                                const Icon(
                                                                  Icons
                                                                      .check_circle_outline_rounded,
                                                                  color: ColorConstants
                                                                      .primaryBlue,
                                                                ),
                                                                const Text(
                                                                    "Stripe Connected")
                                                              ],
                                                            )
                                                          : MyButton(
                                                              onPressed:
                                                                  onConnectStripe,
                                                              buttonText:
                                                                  'Connect Stripe',
                                                            )
                                                    ],
                                                  ),
                                                  Row(
                                                    children: [
                                                      CupertinoCheckbox(
                                                          activeColor:
                                                              ColorConstants
                                                                  .primaryBlue,
                                                          value: supportUSDC,
                                                          onChanged: (val) {
                                                            if (supportUSD ==
                                                                    false &&
                                                                val == false) {
                                                              return;
                                                            }
                                                            if (AuthService
                                                                    .meDetail!
                                                                    .walletAddress !=
                                                                '') {
                                                              setState(() {
                                                                supportUSDC =
                                                                    val!;
                                                                determinePayType();
                                                              });
                                                            }
                                                          }),
                                                      const Text("USDC"),
                                                      const Spacer(),
                                                      AuthService.meDetail!
                                                                  .walletAddress !=
                                                              ''
                                                          ? Row(
                                                              spacing: 8,
                                                              children: [
                                                                const Icon(
                                                                  Icons
                                                                      .check_circle_outline_rounded,
                                                                  color: ColorConstants
                                                                      .primaryBlue,
                                                                ),
                                                                const Text(
                                                                    "Wallet Connected")
                                                              ],
                                                            )
                                                          : MyButton(
                                                              onPressed:
                                                                  onConnectWallet,
                                                              buttonText:
                                                                  'Connect Wallet',
                                                            )
                                                    ],
                                                  )
                                                ],
                                              ),
                                              Row(
                                                spacing: 10,
                                                children: [
                                                  Expanded(
                                                      child: MyInput(
                                                    label: 'Price',
                                                    controller: priceController,
                                                    keyboardType:
                                                        TextInputType.number,
                                                    inputFormatters: [
                                                      FilteringTextInputFormatter
                                                          .allow(RegExp(
                                                              r'(^\d*\.?\d*)'))
                                                    ],
                                                  )),
                                                  Expanded(
                                                    child: MyInput(
                                                      label: 'Quantity',
                                                      controller:
                                                          ticketCountController,
                                                      keyboardType:
                                                          TextInputType.number,
                                                      inputFormatters: [
                                                        FilteringTextInputFormatter
                                                            .allow(RegExp(
                                                                r'(^\d*)'))
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              SizedBox(
                                                  width: 200,
                                                  child: ActionButton(
                                                    onPressed: _addTicket,
                                                    buttonText: "Add Ticket",
                                                  )),
                                              ConstrainedBox(
                                                constraints:
                                                    const BoxConstraints(
                                                        maxHeight: 200),
                                                child: ListView.builder(
                                                  shrinkWrap: true,
                                                  itemCount: _tickets.length,
                                                  itemBuilder:
                                                      (context, index) {
                                                    final ticket =
                                                        _tickets[index];
                                                    return Card(
                                                      color: Colors.transparent,
                                                      shadowColor:
                                                          Colors.transparent,
                                                      child: ListTile(
                                                        tileColor:
                                                            Colors.transparent,
                                                        title: Text(
                                                            '#${index + 1} Price:  ${AppHelper.priceToStringByType(ticket.price!, payType!)} | Quantity: ${ticket.quantity}',
                                                            style: TextStyles
                                                                .s14w400),
                                                        trailing: IconButton(
                                                            icon: const Icon(
                                                                Icons.delete,
                                                                color:
                                                                    Colors.red),
                                                            onPressed: () => {
                                                                  setState(() {
                                                                    _tickets
                                                                        .removeAt(
                                                                            index);
                                                                  })
                                                                }),
                                                      ),
                                                    );
                                                  },
                                                ),
                                              ),
                                            ])
                                    ]),
                                ]),
                            const SizedBox(height: 24),
                            MyButton(
                              buttonText: 'Create',
                              onPressed: onCreate,
                            )
                          ],
                        ))))));
  }
}
