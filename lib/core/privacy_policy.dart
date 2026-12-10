/// The privacy policy, written once and shown two ways: in the app (Grown-ups
/// > Privacy policy) and as a web page for the store listing, which
/// `tool/make_privacy_html.dart` writes to `docs/privacy-policy.html`.
///
/// Plain Dart with no Flutter imports, so that tool can read it too. When
/// the app changes how it handles information (a new feature, a new
/// package), update this text and [policyUpdated], then run the
/// tool again.
library;

const policyApp = 'Reader Urdu';
const policyDeveloper = 'The Reader team';
const policyContact = 'neurotechglobal@gmail.com';
const policyUpdated = '10 December 2026';

/// A paragraph or a bulleted list.
sealed class PolicyBlock {
  const PolicyBlock();
}

class PolicyText extends PolicyBlock {
  const PolicyText(this.text);

  final String text;
}

class PolicyList extends PolicyBlock {
  const PolicyList(this.items);

  final List<String> items;
}

class PolicySection {
  const PolicySection(this.heading, this.blocks);

  final String heading;
  final List<PolicyBlock> blocks;
}

const policyIntro =
    '$policyApp is a learning app for children aged 2 to 6, made by '
    '$policyDeveloper ("we", "us"). Children play with letters, words, '
    'numbers and sentences. We built $policyApp so that it collects no '
    'personal information. This policy explains what the app keeps on your '
    'device, and what it never does.';

const policySections = <PolicySection>[
  PolicySection('The short version', [
    PolicyList([
      'We do not collect, share or sell any personal information, from '
          'children or from adults.',
      'There are no accounts, no sign-in, no ads, no analytics and no '
          'tracking.',
      '$policyApp works offline and never uses the internet.',
      'Everything in $policyApp is free. There are no purchases and no '
          'subscriptions.',
      'Your child\'s progress and your settings stay on your device.',
    ]),
  ]),
  PolicySection('What stays on your device', [
    PolicyText(
      '$policyApp keeps a small amount of information on the device so that '
      'it works as expected. It never leaves the device, and we cannot see '
      'it:',
    ),
    PolicyList([
      'Learning progress: which letters, words, numbers and sentences have '
          'been completed (shown as stars).',
      'Settings chosen in the Grown-ups area: the player\'s age (2 to 6), '
          'which sets the levels; sound on or off; the studio voice or the '
          'device\'s own voice; and whether the intro plays every time.',
      'Whether the intro and the age question have been seen.',
    ]),
    PolicyText(
      'None of this is linked to a name or to any other detail that '
      'identifies your child. If your device\'s own backup is turned on (for '
      'example Google or iCloud backup), the operating system may include '
      'this app data in your personal backup. That backup belongs to your '
      'account, and we have no access to it.',
    ),
  ]),
  PolicySection('What we never collect', [
    PolicyText(
      '$policyApp does not collect names, email addresses, photos, voice '
      'recordings, location, contacts, device identifiers, advertising IDs '
      'or usage data. It does not use the camera or the microphone.',
    ),
  ]),
  PolicySection('Other companies', [
    PolicyList([
      'No advertising, analytics, crash reporting or social media services '
          'are built into $policyApp.',
      'Device voice: when "Studio voice" is turned off in Grown-ups, or for '
          'a few sounds that have no recording yet, $policyApp asks the '
          'device\'s built-in text-to-speech service to say a word or a '
          'letter sound. Only the app\'s own words are passed to it (for '
          'example "ball"), never personal information. That service is part '
          'of your device (provided by Apple, Google or the device maker) and '
          'is covered by their privacy policies.',
      'App stores: downloading $policyApp from Google Play or the App Store '
          'is covered by Google\'s or Apple\'s own privacy policies. The '
          'stores may show us overall, anonymous statistics, such as the '
          'number of installs or crashes, which do not identify you or your '
          'child.',
      '$policyApp has no links to websites or other apps.',
    ]),
  ]),
  PolicySection('Children\'s privacy', [
    PolicyText(
      '$policyApp is made for children. It collects no personal information '
      'from anyone, so there is nothing for us to share, sell or disclose. '
      'We built it this way to respect children\'s privacy laws such as the '
      'Children\'s Online Privacy Protection Act (COPPA) in the United '
      'States, the GDPR in the European Union and the United Kingdom, and '
      'Google Play\'s Families Policy.',
    ),
    PolicyText(
      'The Grown-ups area, where settings are changed and this policy is '
      'shown, sits behind a parental gate: its button must be held down for '
      'two seconds before it opens.',
    ),
  ]),
  PolicySection('Your choices', [
    PolicyList([
      'To clear your child\'s progress, open Grown-ups and choose Reset '
          'progress.',
      'To remove everything $policyApp has stored, uninstall the app. Its '
          'information is deleted from the device with it.',
      'We hold no information about you or your child, so there is nothing '
          'for us to look up, correct or delete. You are still welcome to '
          'contact us with any question.',
    ]),
  ]),
  PolicySection('Security', [
    PolicyText(
      'Because nothing is sent anywhere, your child\'s progress and your '
      'settings are protected by your device\'s own security, such as its '
      'screen lock.',
    ),
  ]),
  PolicySection('Changes to this policy', [
    PolicyText(
      'If we ever change how $policyApp handles information, for example to '
      'add a new feature, we will update this policy and the date at the top '
      'before the change is released. The current policy is always in the '
      'app, under Grown-ups, and at the web address given in the app store '
      'listing.',
    ),
  ]),
  PolicySection('Contact us', [
    PolicyText(
      'Questions about this policy or your child\'s privacy? Email '
      '$policyDeveloper at $policyContact.',
    ),
  ]),
];
