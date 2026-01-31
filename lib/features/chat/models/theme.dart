import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:flutter/material.dart';

class AppTheme {
  final Color? appBarColor;
  final Color? backArrowColor;
  final Color? backgroundColor;
  final Color? replyDialogColor;
  final Color? replyTitleColor;
  final Color? textFieldBackgroundColor;

  final Color? outgoingChatBubbleColor;

  final Color? inComingChatBubbleColor;

  final Color? inComingChatBubbleTextColor;
  final Color? repliedMessageColor;
  final Color? repliedTitleTextColor;
  final Color? textFieldTextColor;

  final Color? closeIconColor;
  final Color? shareIconBackgroundColor;

  final Color? sendButtonColor;
  final Color? cameraIconColor;
  final Color? galleryIconColor;
  final Color? recordIconColor;
  final Color? stopIconColor;
  final Color? swipeToReplyIconColor;
  final Color? replyMessageColor;
  final Color? appBarTitleTextStyle;
  final Color? messageReactionBackGroundColor;
  final Color? messageTimeIconColor;
  final Color? messageTimeTextColor;
  final Color? reactionPopupColor;
  final Color? replyPopupColor;
  final Color? replyPopupButtonColor;
  final Color? replyPopupTopBorderColor;
  final Color? reactionPopupTitleColor;
  final Color? flashingCircleDarkColor;
  final Color? flashingCircleBrightColor;
  final Color? waveformBackgroundColor;
  final Color? waveColor;
  final Color? replyMicIconColor;
  final Color? messageReactionBorderColor;

  final Color? verticalBarColor;
  final Color? chatHeaderColor;
  final Color? themeIconColor;
  final Color? shareIconColor;
  final double? elevation;
  final Color? linkPreviewIncomingChatColor;
  final Color? linkPreviewOutgoingChatColor;
  final TextStyle? linkPreviewIncomingTitleStyle;
  final TextStyle? linkPreviewOutgoingTitleStyle;
  final TextStyle? incomingChatLinkTitleStyle;
  final TextStyle? outgoingChatLinkTitleStyle;
  final TextStyle? outgoingChatLinkBodyStyle;
  final TextStyle? incomingChatLinkBodyStyle;

  AppTheme({
    this.cameraIconColor,
    this.galleryIconColor,
    this.flashingCircleDarkColor,
    this.flashingCircleBrightColor,
    this.outgoingChatLinkBodyStyle,
    this.incomingChatLinkBodyStyle,
    this.incomingChatLinkTitleStyle,
    this.outgoingChatLinkTitleStyle,
    this.linkPreviewOutgoingChatColor,
    this.linkPreviewIncomingChatColor,
    this.linkPreviewIncomingTitleStyle,
    this.linkPreviewOutgoingTitleStyle,
    this.repliedTitleTextColor,
    this.swipeToReplyIconColor,
    this.textFieldTextColor,
    this.reactionPopupColor,
    this.replyPopupButtonColor,
    this.replyPopupTopBorderColor,
    this.reactionPopupTitleColor,
    this.appBarColor,
    this.backArrowColor,
    this.backgroundColor,
    this.replyDialogColor,
    this.replyTitleColor,
    this.textFieldBackgroundColor,
    this.outgoingChatBubbleColor,
    this.inComingChatBubbleColor,
    this.inComingChatBubbleTextColor,
    this.repliedMessageColor,
    this.closeIconColor,
    this.shareIconBackgroundColor,
    this.sendButtonColor,
    this.replyMessageColor,
    this.appBarTitleTextStyle,
    this.messageReactionBackGroundColor,
    this.messageReactionBorderColor,
    this.verticalBarColor,
    this.chatHeaderColor,
    this.themeIconColor,
    this.shareIconColor,
    this.elevation,
    this.messageTimeIconColor,
    this.messageTimeTextColor,
    this.replyPopupColor,
    this.recordIconColor,
    this.stopIconColor,
    this.waveformBackgroundColor,
    this.waveColor,
    this.replyMicIconColor,
  });
}

class DarkTheme extends AppTheme {
  DarkTheme({
    Color super.flashingCircleDarkColor = Colors.grey,
    Color super.flashingCircleBrightColor = const Color(0xffeeeeee),
    TextStyle super.incomingChatLinkTitleStyle = const TextStyle(color: Colors.white),
    TextStyle super.outgoingChatLinkTitleStyle = const TextStyle(color: Colors.white),
    TextStyle super.outgoingChatLinkBodyStyle = const TextStyle(color: Colors.white),
    TextStyle super.incomingChatLinkBodyStyle = const TextStyle(color: Colors.white),
    double super.elevation = 1,
    Color super.repliedTitleTextColor = Colors.white,
    super.swipeToReplyIconColor = Colors.white,
    Color super.textFieldTextColor = ColorConstants.typo,
    Color super.appBarColor = const Color(0xff161616),
    Color super.backArrowColor = ColorConstants.typo,
    Color super.backgroundColor = const Color(0xFFF6F6F6),
    Color super.replyDialogColor = const Color(0x8C232323),
    Color super.linkPreviewOutgoingChatColor = const Color(0xff9f85ff),
    Color super.linkPreviewIncomingChatColor = const Color(0xff9f85ff),
    TextStyle super.linkPreviewIncomingTitleStyle = const TextStyle(),
    TextStyle super.linkPreviewOutgoingTitleStyle = const TextStyle(),
    Color super.replyTitleColor = Colors.white,
    Color super.textFieldBackgroundColor = Colors.white,
    Color super.outgoingChatBubbleColor = ColorConstants.primaryBlue,
    Color super.inComingChatBubbleColor = Colors.white,
    Color super.reactionPopupColor = const Color(0xff383152),
    Color super.replyPopupColor = const Color(0xff383152),
    Color super.replyPopupButtonColor = Colors.white,
    Color super.replyPopupTopBorderColor = Colors.black54,
    Color super.reactionPopupTitleColor = Colors.white,
    Color super.inComingChatBubbleTextColor = ColorConstants.typo,
    Color super.repliedMessageColor = const Color(0xff666666),
    Color super.closeIconColor = Colors.white,
    Color super.shareIconBackgroundColor = const Color(0xff383152),
    Color super.sendButtonColor = ColorConstants.icon,
    Color super.cameraIconColor = const Color(0xff757575),
    Color super.galleryIconColor = const Color(0xff757575),
    Color recorderIconColor = const Color(0xff757575),
    Color super.stopIconColor = const Color(0xff757575),
    Color super.replyMessageColor = Colors.grey,
    Color super.appBarTitleTextStyle = ColorConstants.typo,
    Color super.messageReactionBackGroundColor = const Color(0xff383152),
    Color super.messageReactionBorderColor = const Color(0xff272336),
    Color super.verticalBarColor = ColorConstants.primaryBlue,
    Color super.chatHeaderColor = Colors.white,
    Color super.themeIconColor = Colors.white,
    Color super.shareIconColor = Colors.white,
    Color super.messageTimeIconColor = Colors.white,
    Color super.messageTimeTextColor = Colors.white,
    Color super.waveformBackgroundColor = const Color(0xff383152),
    Color super.waveColor = Colors.white,
    Color super.replyMicIconColor = Colors.white,
  }) : super(
          recordIconColor: recorderIconColor,
        );
}
