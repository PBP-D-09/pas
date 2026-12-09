import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/routing/app_routes.dart';

class LandingPage extends StatelessWidget {
  const LandingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
    );

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 260),
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Image.asset(
                          'assets/landing/sustainabowl-hero.jpg',
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Semantics(
                    header: true,
                    child: Text.rich(
                      TextSpan(
                        text: 'Sustaina',
                        children: [
                          TextSpan(
                            text: 'Bowl',
                            style: TextStyle(color: colors.onTertiaryContainer),
                          ),
                        ],
                      ),
                      style: theme.textTheme.headlineLarge?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Pesan makanan sehat sesuai kebutuhan dietmu, dengan '
                    'pilihan kemasan yang lebih ramah lingkungan.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.primaryContainer,
                          foregroundColor: colors.onPrimaryContainer,
                          shape: buttonShape,
                        ),
                        onPressed: () => context.go(AppRoutes.catalog),
                        icon: const Icon(Icons.restaurant_menu),
                        label: const Text('Jelajahi katalog'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Color.alphaBlend(
                            colors.secondaryContainer.withValues(alpha: 0.45),
                            colors.surface,
                          ),
                          foregroundColor: colors.onSecondaryContainer,
                          side: BorderSide(color: colors.secondaryContainer),
                          shape: buttonShape,
                        ),
                        onPressed: () => context.go(AppRoutes.map),
                        icon: const Icon(Icons.map),
                        label: const Text('Temukan tenan'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const _BenefitCard(
                    icon: Icons.tune,
                    title: 'Preferensi diet',
                    description:
                        'Sesuaikan pilihan makanan dengan kebutuhan dietmu.',
                  ),
                  const SizedBox(height: 8),
                  const _BenefitCard(
                    icon: Icons.eco_outlined,
                    title: 'Pilihan kemasan',
                    description:
                        'Pilih wadah pakai ulang atau kotak yang bisa '
                        'dikomposkan.',
                  ),
                  const SizedBox(height: 8),
                  const _BenefitCard(
                    icon: Icons.info_outline,
                    title: 'Informasi alergen',
                    description: 'Periksa informasi alergen saat memilih menu.',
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

class _BenefitCard extends StatelessWidget {
  const _BenefitCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card.outlined(
      margin: EdgeInsets.zero,
      color: Color.alphaBlend(
        colors.primaryContainer.withValues(alpha: 0.45),
        colors.surface,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: colors.primaryContainer),
      ),
      child: ListTile(
        iconColor: colors.onPrimaryContainer,
        textColor: colors.onPrimaryContainer,
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(description),
      ),
    );
  }
}
