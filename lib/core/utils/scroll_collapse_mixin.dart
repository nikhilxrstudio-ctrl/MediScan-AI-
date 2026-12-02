import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Reusable scroll-collapse state for controllers whose screen header title
/// collapses into the centered AppBar when scrolled up.
mixin ScrollCollapseMixin on GetxController {
  final ScrollController scrollController = ScrollController();
  final RxBool showCollapsedTitle = false.obs;

  static const double _collapseThreshold = 44.0;

  void initScrollCollapse() {
    scrollController.addListener(_onScrollCollapseChanged);
  }

  void disposeScrollCollapse() {
    scrollController.removeListener(_onScrollCollapseChanged);
    scrollController.dispose();
  }

  void _onScrollCollapseChanged() {
    if (!scrollController.hasClients) return;
    final shouldCollapse = scrollController.offset > _collapseThreshold;
    if (showCollapsedTitle.value != shouldCollapse) {
      showCollapsedTitle.value = shouldCollapse;
    }
  }
}
