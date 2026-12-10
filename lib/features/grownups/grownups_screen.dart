import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/age_plan.dart';
import '../../core/providers.dart';
import 'privacy_dialog.dart';

/// Settings for parents. Reached only through the parental gate.
class GrownupsScreen extends ConsumerWidget {
  const GrownupsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sound = ref.watch(soundEnabledProvider);
    final done = ref.watch(completedWordsProvider).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Grown-ups')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Sound'),
            subtitle: const Text('Voice and sound effects'),
            value: sound,
            onChanged: (v) => ref.read(soundEnabledProvider.notifier).set(v),
          ),
          SwitchListTile(
            key: const Key('studio_voice'),
            title: const Text('Studio voice'),
            subtitle: const Text(
              'On: clear recorded voice for words and sentences. '
              'Off: the device’s own voice.',
            ),
            value: ref.watch(studioVoiceProvider),
            onChanged: (v) => ref.read(studioVoiceProvider.notifier).set(v),
          ),
          SwitchListTile(
            key: const Key('intro_every_time'),
            title: const Text('Play the intro every time'),
            subtitle: const Text(
              'On: the intro plays every time the app opens. Off: only the first time.',
            ),
            value: ref.watch(introEveryTimeProvider),
            onChanged: (v) => ref.read(introEveryTimeProvider.notifier).set(v),
          ),
          ListTile(
            key: const Key('player_age'),
            leading: const Icon(Icons.child_care_rounded),
            title: const Text("Player's age"),
            subtitle: Text(
              '${ageLabel(ref.watch(playerAgeProvider))}: '
              '${ageSummary(ref.watch(playerAgeProvider))}',
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push('/age'),
          ),
          ListTile(
            title: const Text('Reset progress'),
            subtitle: Text('$done completed'),
            trailing: const Icon(Icons.restart_alt),
            onTap: () async {
              final yes = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Reset progress?'),
                  content: const Text(
                    'This clears the stars on all words and numbers.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Reset'),
                    ),
                  ],
                ),
              );
              if (yes == true) {
                ref.read(completedWordsProvider.notifier).reset();
              }
            },
          ),
          ListTile(
            key: const Key('privacy_policy'),
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy policy'),
            subtitle: const Text(
              'What Reader Urdu keeps on this device, and what it never collects',
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => showPrivacyPolicy(context),
          ),
          const ListTile(
            title: Text('About'),
            subtitle: Text(
              'Reader Urdu stores progress on this device only. '
              'It collects no personal data.',
            ),
          ),
        ],
      ),
    );
  }
}
