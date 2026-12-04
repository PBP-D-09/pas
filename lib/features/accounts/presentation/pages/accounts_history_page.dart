import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/errors/app_failure.dart';
import '../../domain/entities/account.dart';
import '../providers/accounts_provider.dart';
import '../widgets/accounts_widgets.dart';

class AccountsHistoryPage extends StatefulWidget {
  const AccountsHistoryPage({super.key});

  @override
  State<AccountsHistoryPage> createState() => _AccountsHistoryPageState();
}

class _AccountsHistoryPageState extends State<AccountsHistoryPage> {
  Future<({List<EcoActivity> eco, List<DietActivity> diet})>? _history;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  void _load() {
    final history = context.read<AccountsProvider>().getHistory();
    setState(() {
      _history = history;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Riwayat aktivitas')),
    body: FutureBuilder(
      future: _history,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final history = snapshot.data;
        if (history == null) {
          final error = snapshot.error;
          return AccountsMessage(
            message: error is AppFailure
                ? error.message
                : 'Riwayat tidak dapat dimuat.',
            onRetry: _load,
          );
        }
        final dates = MaterialLocalizations.of(context);
        return AccountContent(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AccountSection(
                title: 'Riwayat Eco Points',
                children: [
                  if (history.eco.isEmpty)
                    const Text('Belum ada riwayat Eco Points.'),
                  for (final item in history.eco)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.description),
                      subtitle: Text(
                        dates.formatMediumDate(item.createdAt.toLocal()),
                      ),
                      trailing: Text('${item.points} poin'),
                    ),
                ],
              ),
              AccountSection(
                title: 'Aktivitas diet',
                children: [
                  if (history.diet.isEmpty)
                    const Text('Belum ada aktivitas diet.'),
                  for (final item in history.diet)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.summary),
                      subtitle: Text(dates.formatMediumDate(item.date)),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
}
