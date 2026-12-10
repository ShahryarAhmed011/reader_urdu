import 'package:flutter/material.dart';

import '../../core/palette.dart';
import '../../core/privacy_policy.dart';

/// Shows the privacy policy in a popup over the Grown-ups screen. The same
/// text is published as a web page for the store listing (see
/// `privacy_policy.dart`).
Future<void> showPrivacyPolicy(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => const PrivacyPolicyDialog(),
);

class PrivacyPolicyDialog extends StatelessWidget {
  const PrivacyPolicyDialog({super.key});

  @override
  Widget build(BuildContext context) {
    const body = TextStyle(fontSize: 16, height: 1.45, color: inkColor);
    final heading = TextStyle(
      fontSize: 19,
      height: 1.25,
      fontVariations: fontWeightAxis(700),
      color: inkColor,
    );

    Widget block(PolicyBlock b) => switch (b) {
      PolicyText(:final text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: SelectableText(text, style: body),
      ),
      PolicyList(:final items) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 8, right: 10),
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: tealColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Expanded(child: SelectableText(item, style: body)),
                  ],
                ),
              ),
          ],
        ),
      ),
    };

    return Dialog(
      key: const Key('privacy_policy_popup'),
      backgroundColor: paperColor,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Title and close button, always in view.
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 10, 8, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Privacy policy',
                      style: heading.copyWith(fontSize: 22),
                    ),
                  ),
                  IconButton(
                    key: const Key('privacy_policy_close'),
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: Scrollbar(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
                  children: [
                    Text(
                      'Last updated $policyUpdated',
                      style: body.copyWith(
                        fontSize: 14,
                        color: inkColor.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const SelectableText(policyIntro, style: body),
                    for (final section in policySections) ...[
                      const SizedBox(height: 16),
                      Text(section.heading, style: heading),
                      const SizedBox(height: 6),
                      for (final b in section.blocks) block(b),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
