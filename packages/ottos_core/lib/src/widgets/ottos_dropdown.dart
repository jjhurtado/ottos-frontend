import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/core_texts.dart';
import '../theme/ottos_colors.dart';
import '../theme/ottos_menu_theme.dart';
import '../utils/search_text.dart';

/// The dropdown of both apps (REQ-027): the menu opens in place, right under
/// the field and as wide as it (above when it does not fit), never as a dialog
/// or sheet. From [searchFrom] options it can be searched.
///
/// It is an [OverlayPortal] and not a [MenuAnchor] because Flutter's menus close
/// when the page around them scrolls, and a dialog scrolls by itself to keep the
/// search box visible when the phone's keyboard opens.
class OttosDropdown<T> extends FormField<T> {
  OttosDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    super.validator,
    this.helperText,
    this.errorText,
    this.isDense = false,
  }) : super(
         initialValue: value,
         enabled: onChanged != null,
         builder: (field) => (field as _OttosDropdownState<T>)._field(),
       );

  final String label;

  /// The chosen option. With none equal to it, nothing is chosen.
  final T? value;

  /// Each value with its text. A null value is an option like the others («Todos»).
  final List<(T, String)> options;

  /// Null disables the field.
  final ValueChanged<T>? onChanged;
  final String? helperText;

  /// An error from outside the form; the [validator]'s goes first.
  final String? errorText;
  final bool isDense;

  /// Fewer options are a plain menu (BR-1).
  static const searchFrom = 8;

  @override
  FormFieldState<T> createState() => _OttosDropdownState<T>();
}

class _OttosDropdownState<T> extends FormFieldState<T> with WidgetsBindingObserver {
  static const _gap = 4.0;
  static const _listPadding = 6.0;
  static const _maxRows = 6;

  final _overlay = OverlayPortalController();
  final _focus = FocusNode();
  final _menuFocus = FocusScopeNode();
  final _searchFocus = FocusNode();
  final _query = TextEditingController();
  ScrollController? _scroll;

  @override
  OttosDropdown<T> get widget => super.widget as OttosDropdown<T>;

  bool get _open => _overlay.isShowing;
  bool get _searchable => widget.options.length >= OttosDropdown.searchFrom;
  bool get _searchInField => _searchable && OttosMenuTheme.of(context).searchInField;
  int get _selected => widget.options.indexWhere((option) => option.$1 == value);
  String get _searchHint => CoreTexts.searchIn(widget.label);

  /// Taller with a bigger text size, so an option is never cut.
  double get _rowHeight =>
      math.max(OttosMenuTheme.of(context).optionHeight, MediaQuery.textScalerOf(context).scale(_optionSize) * 1.5 + 16);
  static const _optionSize = 15.0;

  List<(T, String)> get _matches {
    final query = foldForSearch(_query.text.trim());
    if (query.isEmpty) return widget.options;
    return [
      for (final option in widget.options)
        if (foldForSearch(option.$2).contains(query)) option,
    ];
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(OttosDropdown<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) setValue(widget.value);
    if (_open && !widget.enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _close();
      });
    }
  }

  /// The keyboard opened or closed: the menu has another room.
  @override
  void didChangeMetrics() {
    if (_open) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _focus.dispose();
    _menuFocus.dispose();
    _searchFocus.dispose();
    _query.dispose();
    _scroll?.dispose();
    super.dispose();
  }

  void _show() {
    _query.clear();
    _scroll?.dispose();
    // The chosen option in sight, with a couple before it.
    final hidden = math.max(0, widget.options.length - _maxRows);
    _scroll = ScrollController(initialScrollOffset: (_selected - 2).clamp(0, hidden) * _rowHeight);
    setState(_overlay.show);
    (_searchInField ? _searchFocus : _menuFocus).requestFocus();
  }

  /// The focus goes back to the field, not to a text field: no keyboard.
  void _close() {
    if (!_open) return;
    _focus.requestFocus();
    setState(_overlay.hide);
  }

  void _choose((T, String) option) {
    _close();
    didChange(option.$1);
    widget.onChanged?.call(option.$1);
  }

  void _chooseFirstMatch() {
    final matches = _matches;
    if (_query.text.trim().isEmpty || matches.isEmpty) return _close();
    _choose(matches.first);
  }

  void _searched(String _) {
    if (_scroll?.hasClients ?? false) _scroll!.jumpTo(0);
    setState(() {});
  }

  Widget _field() {
    final arrows = _open && !_searchInField;
    return PopScope(
      // The phone's back button closes the menu, not the page.
      canPop: !_open,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Shortcuts(
        shortcuts: {
          if (_open) const SingleActivator(LogicalKeyboardKey.escape): const DismissIntent(),
          if (arrows) ...const {
            SingleActivator(LogicalKeyboardKey.arrowDown): DirectionalFocusIntent(
              TraversalDirection.down,
              ignoreTextFields: false,
            ),
            SingleActivator(LogicalKeyboardKey.arrowUp): DirectionalFocusIntent(
              TraversalDirection.up,
              ignoreTextFields: false,
            ),
          },
        },
        child: Actions(
          actions: {
            if (_open)
              DismissIntent: CallbackAction<DismissIntent>(
                onInvoke: (_) {
                  _close();
                  return null;
                },
              ),
          },
          child: OverlayPortal.overlayChildLayoutBuilder(
            controller: _overlay,
            overlayLocation: OverlayChildLocation.rootOverlay,
            overlayChildBuilder: _menu,
            child: TapRegion(
              groupId: this,
              consumeOutsideTaps: _open,
              onTapOutside: _open ? (_) => _close() : null,
              child: _open && _searchInField ? _searchField() : _closedField(),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration get _decoration {
    final error = errorText ?? widget.errorText;
    return InputDecoration(
      labelText: widget.label,
      helperText: widget.helperText,
      errorText: error,
      isDense: widget.isDense,
      enabled: widget.enabled,
      floatingLabelStyle: _open && error == null ? const TextStyle(color: OttosColors.tealDark) : null,
    );
  }

  Widget _closedField() {
    final theme = Theme.of(context);
    final color = widget.enabled ? null : theme.disabledColor;
    final selected = _selected;
    // With a keyboard the focus shows; after a tap it would look still open.
    final focused = _focus.hasFocus && FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: widget.enabled,
        expanded: _open,
        child: InkWell(
          focusNode: _focus,
          borderRadius: BorderRadius.circular(10),
          onTap: widget.enabled ? () => _open ? _close() : _show() : null,
          onFocusChange: (_) => setState(() {}),
          child: InputDecorator(
            decoration: _decoration,
            isEmpty: selected < 0,
            isFocused: _open || focused,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    selected < 0 ? '' : widget.options[selected].$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(color: color),
                  ),
                ),
                Icon(_open ? Icons.expand_less : Icons.expand_more, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The app: the field turns into the search box.
  Widget _searchField() => TextField(
    controller: _query,
    focusNode: _searchFocus,
    decoration: _decoration.copyWith(
      hintText: _searchHint,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      prefixIcon: const Icon(Icons.search),
      suffixIcon: IconButton(
        tooltip: MaterialLocalizations.of(context).closeButtonLabel,
        onPressed: _close,
        icon: const Icon(Icons.expand_less),
      ),
    ),
    // Over the keyboard with some options under it, not only the field.
    scrollPadding: EdgeInsets.fromLTRB(20, 20, 20, _rowHeight * 3),
    onChanged: _searched,
    onSubmitted: (_) => _chooseFirstMatch(),
  );

  Widget _menu(BuildContext context, OverlayChildLayoutInfo info) {
    final anchor = MatrixUtils.transformRect(info.childPaintTransform, Offset.zero & info.childSize);
    // The overlay's, not the ones here: a dialog hides the keyboard from its content.
    final media = Overlay.of(this.context, rootOverlay: true).context.getInheritedWidgetOfExactType<MediaQuery>()!.data;
    final top = media.padding.top + _gap;
    final bottom = info.overlaySize.height - math.max(media.viewInsets.bottom, media.padding.bottom) - _gap;
    final below = bottom - anchor.bottom - _gap;
    final above = anchor.top - _gap - top;

    final searchInMenu = _searchable && !_searchInField;
    final rowHeight = _rowHeight;
    double heightFor(int rows) =>
        rows.clamp(1, _maxRows) * rowHeight + _listPadding * 2 + (searchInMenu ? rowHeight + 1 : 0);
    final matches = _matches;
    // By all the options: searching must not make the menu jump to the other side.
    final under = below >= heightFor(widget.options.length) || below >= above;
    final height = math.max(0.0, math.min(heightFor(matches.length), under ? below : above));

    return Stack(
      children: [
        Positioned(
          left: anchor.left,
          width: anchor.width,
          top: under ? anchor.bottom + _gap : anchor.top - _gap - height,
          height: height,
          child: TapRegion(
            groupId: this,
            consumeOutsideTaps: true,
            // Tapping an option is not leaving the search box.
            child: TextFieldTapRegion(
              child: FocusScope(
                node: _menuFocus,
                child: NotificationListener<ScrollNotification>(
                  // The menu's scroll is not the page's.
                  onNotification: (_) => true,
                  child: OttosMenuSurface(
                    child: Column(
                      children: [
                        if (searchInMenu) ...[
                          SizedBox(
                            height: rowHeight,
                            child: Center(child: _searchRow()),
                          ),
                          const Divider(height: 1, color: OttosColors.menuBorder),
                        ],
                        Expanded(child: matches.isEmpty ? _noMatches() : _list(matches, rowHeight)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// The panel: the search box is the menu's first row.
  Widget _searchRow() => TextField(
    controller: _query,
    focusNode: _searchFocus,
    autofocus: true,
    textAlignVertical: TextAlignVertical.center,
    style: const TextStyle(fontSize: _optionSize),
    decoration: InputDecoration(
      hintText: _searchHint,
      prefixIcon: const Icon(Icons.search, size: 20),
      prefixIconConstraints: const BoxConstraints(minWidth: 44),
      isDense: true,
      contentPadding: EdgeInsets.zero,
      filled: false,
      border: InputBorder.none,
      focusedBorder: InputBorder.none,
    ),
    onChanged: _searched,
    onSubmitted: (_) => _chooseFirstMatch(),
  );

  Widget _noMatches() => Semantics(
    liveRegion: true,
    child: const Center(
      child: Text(
        CoreTexts.noMatches,
        style: TextStyle(fontSize: _optionSize, color: OttosColors.inkSecondary),
      ),
    ),
  );

  Widget _list(List<(T, String)> matches, double rowHeight) {
    final chosen = _selected;
    return Scrollbar(
      controller: _scroll,
      child: ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.symmetric(vertical: _listPadding),
        itemExtent: rowHeight,
        itemCount: matches.length,
        itemBuilder: (_, index) {
          final option = matches[index];
          final selected = chosen >= 0 && option == widget.options[chosen];
          return Semantics(
            button: true,
            selected: selected,
            child: InkWell(
              // For the arrow keys; a search starts in its box.
              autofocus: !_searchable && index == math.max(0, chosen),
              onTap: () => _choose(option),
              child: Ink(
                color: selected ? OttosColors.menuSelected : null,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        option.$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: _optionSize,
                          fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                        ),
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(width: 12),
                      const Icon(Icons.check, size: 20, color: OttosColors.tealDark),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
