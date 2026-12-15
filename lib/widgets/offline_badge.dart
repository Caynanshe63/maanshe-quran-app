import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../platform/offline_status.dart';
import '../l10n.dart';

/// Web/iPhone home-screen app only: tells the user when everything has been
/// stored on the phone, so the internet can be switched off.
class OfflineBadge extends StatefulWidget {
  const OfflineBadge({super.key});

  @override
  State<OfflineBadge> createState() => _OfflineBadgeState();
}

class _OfflineBadgeState extends State<OfflineBadge> {
  String? _status;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) _check();
  }

  Future<void> _check() async {
    final s = await offlineStatus();
    if (!mounted) return;
    setState(() => _status = s);
    if (s != null && s != 'ready') {
      _timer = Timer(const Duration(seconds: 1), _check);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb || _status == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final ready = _status == 'ready';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (ready)
            Icon(Icons.offline_pin, size: 18, color: scheme.primary)
          else
            const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 8),
          Text(
            ready
                ? context.t('Offline ready · internet not needed')
                : context.t(
                    'Saving for offline use… {0}% · keep internet on', [_status]),
            style: TextStyle(
                fontSize: 13,
                color: ready ? scheme.primary : scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
