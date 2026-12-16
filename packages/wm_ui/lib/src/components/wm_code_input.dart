import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/wm_metrics.dart';
import '../theme/wm_tokens.dart';
import '../theme/wm_type.dart';

enum _BoxState { idle, active, filled, error, disabled }

class WmCodeInput extends StatefulWidget {
  const WmCodeInput({
    required this.onCompleted,
    this.length = 6,
    this.onChanged,
    this.controller,
    this.hasError = false,
    this.enabled = true,
    this.autofocus = false,
    this.semanticLabel,
    super.key,
  }) : assert(length > 0);

  final ValueChanged<String> onCompleted;
  final int length;
  final ValueChanged<String>? onChanged;

  /// Pass one if the screen needs to clear the code. Must not change.
  final TextEditingController? controller;

  /// Wrong or expired code: red boxes, digits selected for retyping.
  final bool hasError;

  /// False while locked out after too many tries.
  final bool enabled;

  final bool autofocus;
  final String? semanticLabel;

  @override
  State<WmCodeInput> createState() => _WmCodeInputState();
}

class _WmCodeInputState extends State<WmCodeInput> {
  late final TextEditingController _controller;
  late final bool _ownsController;
  final FocusNode _focusNode = FocusNode();
  String _lastText = '';
  _BoxState _stateFor(int index, String text) {
    if (!widget.enabled) return _BoxState.disabled;
    if (widget.hasError) return _BoxState.error;
    final activeIndex = math.min(text.length, widget.length - 1);
    if (_focusNode.hasFocus && index == activeIndex) return _BoxState.active;
    return index < text.length ? _BoxState.filled : _BoxState.idle;
  }

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? TextEditingController();
    _lastText = _controller.text;
    _controller.addListener(_handleChange);
    _focusNode.addListener(_handleFocus);
  }

  void _handleFocus() => setState(() {});

  @override
  void dispose() {
    _controller.removeListener(_handleChange);
    if (_ownsController) _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _handleChange() {
    final text = _controller.text;

    if (text == _lastText) {
      final selection = _controller.selection;
      if (selection.isCollapsed && selection.baseOffset != text.length) {
        _controller.selection = TextSelection.collapsed(offset: text.length);
      }
      return;
    }

    _lastText = text;
    setState(() {});
    widget.onChanged?.call(text);

    if (text.length == widget.length) {
      _focusNode.unfocus(); // keyboard down while the code is checked
      widget.onCompleted(text);
    }
  }

  @override
  void didUpdateWidget(WmCodeInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    assert(
      oldWidget.controller == widget.controller,
      'WmCodeInput does not support swapping its controller.',
    );
    if (widget.hasError && !oldWidget.hasError) {
      // Select every digit: the next keypress replaces the whole code.
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
      _focusNode.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = _controller.text;
    final maxWidth = widget.length * 48 + (widget.length - 1) * WmSize.xs;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Stack(
          children: [
            ExcludeSemantics(
              child: Row(
                spacing: WmSize.xs,
                children: [
                  for (var i = 0; i < widget.length; i++)
                    Expanded(
                      child: _CodeBox(
                        digit: i < text.length ? text[i] : '',
                        state: _stateFor(i, text),
                      ),
                    ),
                ],
              ),
            ),
            Positioned.fill(
              child: Semantics(
                label:
                    widget.semanticLabel ??
                    'Verification code, ${widget.length} digits',
                child: TextSelectionTheme(
                  data: const TextSelectionThemeData(
                    selectionColor: Colors.transparent,
                    selectionHandleColor: Colors.transparent,
                  ),
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    enabled: widget.enabled,
                    autofocus: widget.autofocus,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    autocorrect: false,
                    enableSuggestions: false,
                    showCursor: false,

                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(widget.length),
                    ],
                    style: const TextStyle(color: Colors.transparent),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      filled: false,
                      isCollapsed: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CodeBox extends StatelessWidget {
  const _CodeBox({required this.digit, required this.state});

  final String digit;
  final _BoxState state;

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    final (Color border, double width, Color fill, Color ink) = switch (state) {
      _BoxState.idle => (t.outline, 1.5, t.surface, t.text),
      _BoxState.active ||
      _BoxState.filled => (t.primaryText, 2.0, t.surface, t.text),
      _BoxState.error => (t.error, 2.0, t.errorTint, t.errorText),
      _BoxState.disabled => (t.line, 1.5, t.disabledFill, t.disabledText),
    };

    return AspectRatio(
      aspectRatio: 48 / 58,
      child: AnimatedContainer(
        duration: WmMotion.of(context),
        curve: WmMotion.curve,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: const BorderRadius.all(Radius.circular(WmRadius.card)),
          border: Border.all(color: border, width: width),
          boxShadow: [
            if (state == _BoxState.active)
              BoxShadow(
                color: t.primary.withValues(alpha: 0.12),
                spreadRadius: 4,
              ),
          ],
        ),
        child: Text(
          digit,
          style: WmType.title.copyWith(fontWeight: FontWeight.w800, color: ink),
        ),
      ),
    );
  }
}
