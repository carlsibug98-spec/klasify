import 'package:flutter/material.dart';

import '../services/api_endpoint_store.dart';
import '../services/api_health.dart';
import '../theme/app_theme.dart';

/// Opens the one sheet that edits the API address, from either the login
/// screen or Settings & privacy.
///
/// Returns true when the user saved a new address.
Future<bool> showSyncServerSheet(
  BuildContext context, {
  ApiEndpointStore? store,
  Future<ApiHealthResult> Function(String baseUrl)? healthCheck,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppTheme.sheetRadius),
      ),
    ),
    builder: (_) => SyncServerSheet(
      store: store ?? ApiEndpointStore.instance,
      healthCheck: healthCheck,
    ),
  );
  return saved ?? false;
}

/// Edits the API base URL stored on this device.
///
/// The address is the only thing that changes when the backend moves: the
/// sheet validates it, can probe `/health` before saving, and never writes
/// anything until "Save address" is pressed.
class SyncServerSheet extends StatefulWidget {
  const SyncServerSheet({super.key, required this.store, this.healthCheck});

  final ApiEndpointStore store;

  /// Test seam for the reachability probe. Defaults to [checkApiHealth].
  final Future<ApiHealthResult> Function(String baseUrl)? healthCheck;

  @override
  State<SyncServerSheet> createState() => _SyncServerSheetState();
}

class _SyncServerSheetState extends State<SyncServerSheet> {
  late final TextEditingController _controller;
  String? _error;
  bool _showError = false;
  bool _testing = false;
  bool _saving = false;
  ApiHealthResult? _test;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.store.current);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String _) {
    setState(() {
      _test = null;
      if (_showError) {
        _error = ApiEndpointStore.validationError(_controller.text);
      }
    });
  }

  Future<void> _save() async {
    final error = ApiEndpointStore.validationError(_controller.text);
    if (error != null) {
      setState(() {
        _showError = true;
        _error = error;
      });
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.store.save(_controller.text);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiEndpointException catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _showError = true;
          _error = e.message;
        });
      }
    }
  }

  Future<void> _testConnection() async {
    final error = ApiEndpointStore.validationError(_controller.text);
    if (error != null) {
      setState(() {
        _showError = true;
        _error = error;
      });
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _testing = true;
      _test = null;
      _error = null;
    });
    final probe = widget.healthCheck ?? checkApiHealth;
    final result = await probe(ApiEndpointStore.normalize(_controller.text));
    if (mounted) {
      setState(() {
        _testing = false;
        _test = result;
      });
    }
  }

  void _useDefault() {
    setState(() {
      _controller.text = widget.store.defaultUrl;
      _error = null;
      _showError = false;
      _test = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.pageInset,
                10,
                AppTheme.pageInset,
                24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.dns_outlined,
                          size: 22,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: AppTheme.itemGap),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                'Sync server',
                                style: textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.store.isCustom
                                  ? 'Custom address on this phone'
                                  : 'Using the address built into this app',
                              style: textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Klasify connects to the PHP API on your laptop. When the '
                    'tunnel address changes, paste the new one here — no '
                    'reinstall needed.',
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      height: 1.45,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _controller,
                    autocorrect: false,
                    enableSuggestions: false,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.done,
                    onChanged: _onChanged,
                    onSubmitted: (_) => _save(),
                    style: textTheme.bodyMedium?.copyWith(
                      fontSize: 14,
                      height: 1.3,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Server address',
                      hintText: 'https://example.ngrok-free.app/klasify-api',
                      errorText: _showError ? _error : null,
                      errorMaxLines: 3,
                      prefixIcon: const Icon(Icons.link_rounded, size: 20),
                      filled: true,
                      fillColor: scheme.surfaceContainerHighest.withValues(
                        alpha: 0.3,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: scheme.outlineVariant),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: scheme.outlineVariant),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: scheme.onSurface,
                          width: 1.5,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: OutlinedButton.icon(
                      onPressed: _testing || _saving ? null : _testConnection,
                      icon: _testing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(
                              Icons.wifi_tethering_rounded,
                              size: 18,
                            ),
                      label: Text(
                        _testing ? 'Checking…' : 'Test connection',
                      ),
                    ),
                  ),
                  if (_test != null) ...[
                    const SizedBox(height: 10),
                    Semantics(
                      liveRegion: true,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            _test!.ok
                                ? Icons.check_circle_rounded
                                : Icons.error_outline_rounded,
                            size: 16,
                            color: _test!.ok
                                ? AppTheme.successForegroundOf(context)
                                : scheme.error,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _test!.message,
                              style: textTheme.bodySmall?.copyWith(
                                height: 1.35,
                                color: _test!.ok
                                    ? AppTheme.successForegroundOf(context)
                                    : scheme.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Save address'),
                    ),
                  ),
                  if (widget.store.isCustom)
                    Center(
                      child: TextButton(
                        onPressed: _saving ? null : _useDefault,
                        child: Text(
                          'Use default address',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
