import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/network/connectivity_service.dart';
import '../../../core/utils/validators.dart';
import '../../../viewmodels/settings_view_model.dart';
import '../../widgets/common.dart';

/// Lets the user point the app at their own BingeVault API.
Future<void> showServerSettingsSheet(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _ServerSettingsSheet(),
    );

class _ServerSettingsSheet extends StatefulWidget {
  const _ServerSettingsSheet();
  @override
  State<_ServerSettingsSheet> createState() => _ServerSettingsSheetState();
}

class _ServerSettingsSheetState extends State<_ServerSettingsSheet> {
  final _form = GlobalKey<FormState>();
  late final _url = TextEditingController(text: context.read<SettingsViewModel>().apiBaseUrl);
  bool _testing = false;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _testing = true);
    final settings = context.read<SettingsViewModel>();
    final net = context.read<ConnectivityService>();
    await settings.setApiBaseUrl(_url.text);
    final status = await net.refresh();
    if (!mounted) return;
    setState(() => _testing = false);
    if (status == NetworkStatus.online) {
      showSnack(context, 'Connected to the BingeVault server');
      Navigator.pop(context);
    } else {
      showSnack(context, 'Saved, but the server did not respond (${status.label.toLowerCase()})', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: Form(
        key: _form,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Server address', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text('The BingeVault API that stores and syncs your vault. '
              'Use http://10.0.2.2:4000 for a local server from the Android emulator.'),
          const SizedBox(height: 16),
          TextFormField(
            controller: _url,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: const InputDecoration(labelText: 'API base URL', prefixIcon: Icon(Icons.dns_rounded)),
            validator: Validators.serverUrl,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _testing ? null : _save,
            icon: _testing
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.wifi_find_rounded),
            label: const Text('Save & test connection'),
          ),
        ]),
      ),
    );
  }
}
