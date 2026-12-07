import 'package:flutter/material.dart';

/// An always-visible [Scrollbar] that owns its [ScrollController] and hands
/// it to the scroll view it wraps.
///
/// A `Scrollbar(thumbVisibility: true)` with no controller falls back to the
/// PrimaryScrollController, which desktop platforms don't attach to nested
/// scroll views — it then throws "The Scrollbar's ScrollController has no
/// ScrollPosition attached" on every frame. Always use this instead.
class ControlledScrollbar extends StatefulWidget {
  const ControlledScrollbar({super.key, required this.builder, this.thumbVisibility = true});

  /// Builds the scroll view; it must use the given controller.
  final Widget Function(ScrollController controller) builder;
  final bool thumbVisibility;

  @override
  State<ControlledScrollbar> createState() => _ControlledScrollbarState();
}

class _ControlledScrollbarState extends State<ControlledScrollbar> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scrollbar(controller: _controller, thumbVisibility: widget.thumbVisibility, child: widget.builder(_controller));
  }
}
