import 'package:material_ui/material_ui.dart';

/// An RN `<Modal visible transparent animationType="fade">` rendered in
/// place: the form owns its dialogs and shows them by state, as legacy did.
/// Place it last in a full-screen [Stack].
class InlineModal extends StatelessWidget {
  const InlineModal({
    super.key,
    required this.visible,
    required this.onRequestClose,
    required this.child,
    this.barrier = const Color(0x99000000),
  });

  final bool visible;

  /// The back button (RN `onRequestClose`).
  final VoidCallback onRequestClose;
  final Widget child;
  final Color barrier;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: const Duration(milliseconds: 200),
          child: !visible
              ? const SizedBox.shrink()
              : PopScope(
                  canPop: false,
                  onPopInvokedWithResult: (didPop, _) {
                    if (!didPop) onRequestClose();
                  },
                  child: Semantics(
                    scopesRoute: true,
                    explicitChildNodes: true,
                    child: ColoredBox(
                      color: barrier,
                      child: SafeArea(
                        child: Material(
                          type: MaterialType.transparency,
                          child: child,
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
