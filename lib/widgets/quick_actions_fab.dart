import 'package:flutter/material.dart';

/// One quick-action entry in the [QuickActionsFab].
class QuickAction {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
}

/// Speed-dial style FAB. Tap the main button to fan out a vertical stack of
/// labelled mini FABs. Tap any of them to invoke its action.
class QuickActionsFab extends StatefulWidget {
  final List<QuickAction> actions;
  final Color color;
  final Color foregroundColor;
  final IconData openIcon;
  final IconData closeIcon;

  const QuickActionsFab({
    super.key,
    required this.actions,
    this.color = const Color(0xFF0E7C3A),
    this.foregroundColor = Colors.white,
    this.openIcon = Icons.bolt,
    this.closeIcon = Icons.close,
  });

  @override
  State<QuickActionsFab> createState() => _QuickActionsFabState();
}

class _QuickActionsFabState extends State<QuickActionsFab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  bool _open = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() {
      _open = !_open;
      if (_open) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    });
  }

  void _run(VoidCallback action) {
    // Close before navigating so the FAB doesn't sit "open" when we come back.
    if (_open) {
      _open = false;
      _controller.reverse();
    }
    action();
  }

  @override
  Widget build(BuildContext context) {
    // The Stack must be large enough to receive taps for the sub-action
    // buttons that fan out above the main FAB. Without this explicit size,
    // the Scaffold's `floatingActionButton` slot only sizes to the main FAB
    // (56dp), and any sub-action rendered above it is visible but
    // outside the Stack's hit-test region — clicks pass through to the
    // body below.
    const fabSize = 56.0;
    const subSize = 40.0; // FAB.small diameter
    final firstOffset = 70.0;
    final perItem = 60.0;
    final totalHeight = fabSize +
        (widget.actions.isEmpty
            ? 0
            : firstOffset + (widget.actions.length - 1) * perItem + subSize);
    return SizedBox(
      width: 220,
      height: totalHeight,
      child: Stack(
        alignment: Alignment.bottomRight,
        clipBehavior: Clip.none,
        children: [
          for (int i = 0; i < widget.actions.length; i++)
            _SubAction(
              controller: _controller,
              index: i,
              total: widget.actions.length,
              action: widget.actions[i],
              color: widget.color,
              foregroundColor: widget.foregroundColor,
              onTap: () => _run(widget.actions[i].onTap),
            ),
          FloatingActionButton(
            backgroundColor: widget.color,
            foregroundColor: widget.foregroundColor,
            onPressed: _toggle,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (_, __) => Transform.rotate(
                angle: _controller.value * 0.785,
                child: Icon(_open ? widget.closeIcon : widget.openIcon),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubAction extends StatelessWidget {
  final AnimationController controller;
  final int index;
  final int total;
  final QuickAction action;
  final Color color;
  final Color foregroundColor;
  final VoidCallback onTap;

  const _SubAction({
    required this.controller,
    required this.index,
    required this.total,
    required this.action,
    required this.color,
    required this.foregroundColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Sub-actions are placed above the main FAB. Distance grows with index so
    // they fan out in order.
    final distance = 70.0 + index * 60.0;
    return AnimatedBuilder(
      animation: controller,
      builder: (_, child) {
        // Stagger so later items appear slightly later.
        final t = Curves.easeOut.transform(
          (controller.value * (1 + index * 0.15)).clamp(0.0, 1.0),
        );
        return Positioned(
          bottom: distance * t,
          right: 4,
          child: Opacity(
            opacity: t,
            child: IgnorePointer(
              ignoring: t < 0.6,
              child: child,
            ),
          ),
        );
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.72),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              action.label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          FloatingActionButton.small(
            heroTag: 'quick_action_${action.label}',
            backgroundColor: color,
            foregroundColor: foregroundColor,
            onPressed: onTap,
            child: Icon(action.icon),
          ),
        ],
      ),
    );
  }
}
