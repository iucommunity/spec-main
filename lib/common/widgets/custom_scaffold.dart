import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';

class CustomScaffold extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final Widget? trailing;
  final Color? navigationBarBackgroundColor;
  final bool automaticallyImplyLeading;
  final EdgeInsetsDirectional? navigationBarPadding;
  const CustomScaffold({
    super.key,
    required this.title,
    required this.children,
    this.onRefresh,
    this.trailing,
    this.navigationBarBackgroundColor,
    this.automaticallyImplyLeading = true,
    this.navigationBarPadding,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Container(
        color: AppColors.background,
        child: CustomScrollView(
          slivers: [
            onRefresh != null
                ? CupertinoSliverRefreshControl(
                    onRefresh: onRefresh,
                  )
                : const SliverToBoxAdapter(),
            SliverPadding(
              padding: const EdgeInsets.all(20),
              sliver: SliverSafeArea(
                sliver: SliverList(
                  delegate: SliverChildListDelegate(children),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
