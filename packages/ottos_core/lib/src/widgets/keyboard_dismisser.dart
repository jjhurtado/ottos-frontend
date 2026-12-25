import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Closes the phone's keyboard when the user leaves a text field (REQ-027 US-1).
/// One per app, in `MaterialApp.builder`; pages need nothing.
///
/// Flutter leaves the field focused when a touch lands outside it on Android and
/// iOS. The tap itself is not consumed, so what was tapped still reacts. Text
/// fields and autocomplete options share a tap region: going from one field to
/// another, or choosing a suggestion, does not close the keyboard.
class KeyboardDismisser extends StatelessWidget {
  const KeyboardDismisser({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Actions(
      actions: {
        EditableTextTapOutsideIntent: CallbackAction<EditableTextTapOutsideIntent>(
          onInvoke: (intent) {
            intent.focusNode.unfocus();
            return null;
          },
        ),
      },
      // A drag that starts on the field itself is not outside it.
      child: NotificationListener<ScrollStartNotification>(
        onNotification: (notification) {
          if (notification.dragDetails != null) _unfocusTextField(within: notification.context);
          return false;
        },
        child: child,
      ),
    );
  }
}

/// Leaves the text field before a page or dialog opens without a tap outside
/// it (a notification, a screen reader), so closing it does not focus the field
/// again and bring the keyboard back (REQ-027 AC-1.3).
class KeyboardDismissObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    // With a desktop keyboard, going back to the field after a dialog is right.
    switch (defaultTargetPlatform) {
      case TargetPlatform.android || TargetPlatform.iOS:
        _unfocusTextField();
      case _:
    }
  }
}

/// Unfocuses the text field with the focus, if any; with [within], only when it
/// is inside that widget: a scroll inside the field, or of the suggestions that
/// hang from it, does not count.
void _unfocusTextField({BuildContext? within}) {
  final focus = FocusManager.instance.primaryFocus;
  final context = focus?.context;
  if (context == null || context.findAncestorStateOfType<EditableTextState>() == null) return;
  var inside = within == null;
  if (!inside) {
    context.visitAncestorElements((element) {
      inside = element == within;
      return !inside;
    });
  }
  if (inside) focus!.unfocus();
}
