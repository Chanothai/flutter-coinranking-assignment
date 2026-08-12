import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_assignment/features/coin_list/presentation/bloc/coin_list_bloc.dart';
import 'package:mobile_assignment/l10n/app_localizations.dart';

/// The search field pinned above the coin list (task 5, design `05-1.png`).
///
/// It reports keystrokes and nothing else. There is no `Timer` here: the
/// 1-second debounce is an event transformer inside [CoinListBloc], which is
/// the only way it can be tested without pumping frames, and the only way it
/// survives this widget being rebuilt (D3, `CLAUDE.md`).
class CoinSearchField extends StatefulWidget {
  const CoinSearchField({super.key});

  @override
  State<CoinSearchField> createState() => _CoinSearchFieldState();
}

class _CoinSearchFieldState extends State<CoinSearchField> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// The user typed or deleted a character.
  ///
  /// `onChanged` rather than a controller listener on purpose: a listener also
  /// fires when only the cursor or the selection moves, which would re-run the
  /// search every time the user tapped into the field.
  void _onChanged(String value) => _submit(value);

  /// The clear button (task 5: "reset the search").
  void _onClearPressed() {
    _controller.clear();
    // `clear()` does not call `onChanged` — a programmatic edit is not a
    // keystroke — so the Bloc has to be told here.
    _submit('');
  }

  void _submit(String value) {
    final bloc = context.read<CoinListBloc>()
      // Always down the debounced pipeline, even when empty: an empty query
      // supersedes one that is still waiting out its second, so a search the
      // user has abandoned cannot fire after they cleared the field.
      ..add(CoinListSearchQueryChanged(value));

    // And immediately, undebounced, so the ranking comes straight back
    // instead of a second later.
    if (value.trim().isEmpty) bloc.add(const CoinListSearchCleared());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _controller,
        builder: (context, value, child) {
          return TextField(
            controller: _controller,
            onChanged: _onChanged,
            textInputAction: TextInputAction.search,
            // The API matches names and symbols ("Bitcoin" or "BTC"), and the
            // keyboard second-guessing either of those costs a request.
            autocorrect: false,
            style: theme.textTheme.bodyLarge,
            decoration: InputDecoration(
              hintText: l10n.searchHint,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: value.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      tooltip: l10n.searchClearTooltip,
                      onPressed: _onClearPressed,
                    ),
              filled: true,
              fillColor: theme.colorScheme.surfaceContainerHighest,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              // The design's field is a plain rounded rectangle with no
              // outline, focused or not.
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(28)),
                borderSide: BorderSide.none,
              ),
            ),
          );
        },
      ),
    );
  }
}
