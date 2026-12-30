import 'package:citymate/features/settings/data/store_review.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';

class StoreReviewRow extends StatefulWidget {
  const StoreReviewRow({required this.store, super.key});

  static const label = 'Uygulamayı değerlendir';
  final StoreReview store;

  @override
  State<StoreReviewRow> createState() => _StoreReviewRowState();
}

class _StoreReviewRowState extends State<StoreReviewRow> {
  bool _opening = false;
  bool _failed = false;

  Future<void> _open() async {
    if (!mounted || _opening) return;
    final route = ModalRoute.of(context);
    if (route == null || !route.isCurrent) return;
    setState(() {
      _opening = true;
      _failed = false;
    });
    var launched = false;
    try {
      launched = await widget.store.open(
        allowFallback: () =>
            mounted &&
            route.isCurrent &&
            WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed,
      );
    } on Object {
      // Keep platform diagnostics out of the UI.
    }
    if (!mounted || !route.isActive) return;
    setState(() {
      _opening = false;
      _failed = !launched;
    });
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.store.storeName;
    return Semantics(
      liveRegion: _opening || _failed,
      child: SettingsRow(
        label: StoreReviewRow.label,
        subtitle: _opening
            ? '$name açılıyor…'
            : _failed
            ? '$name açılamadı. İnternet bağlantını kontrol edip tekrar dokun.'
            : name,
        onTap: _opening ? null : _open,
      ),
    );
  }
}
