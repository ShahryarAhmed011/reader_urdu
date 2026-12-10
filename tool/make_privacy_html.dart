// Writes docs/privacy-policy.html: the privacy policy as a web page, for the
// Google Play and App Store listings. The text comes from
// lib/core/privacy_policy.dart, the same text the app shows under
// Grown-ups > Privacy policy, so the two always match.
//
// Run from the project root after changing the policy:
//     dart run tool/make_privacy_html.dart
//
// The page is self-contained: no outside fonts, scripts or trackers.
import 'dart:io';

import 'package:word_parade/core/privacy_policy.dart';

String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

/// Escaped text, with the contact address as an email link.
String _text(String s) => _esc(s).replaceAll(
  policyContact,
  '<a href="mailto:$policyContact">$policyContact</a>',
);

String _block(PolicyBlock b) => switch (b) {
  PolicyText(:final text) => '      <p>${_text(text)}</p>\n',
  PolicyList(:final items) =>
    '      <ul>\n'
        '${items.map((i) => '        <li>${_text(i)}</li>\n').join()}'
        '      </ul>\n',
};

void main() {
  final out = StringBuffer()
    ..write('''<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${_esc(policyApp)} privacy policy</title>
  <meta name="description" content="How ${_esc(policyApp)}, a learning app for children aged 2 to 6, handles information. It collects no personal data.">
  <style>
    :root {
      --paper: #FBFAF6; --card: #FFFFFF; --ink: #3F4650; --soft: #6B7280;
      --accent: #2F7F8F; --rule: #E9E3D7;
      --c0: #E8452C; --c1: #2B6FD6; --c2: #E09A00; --c3: #2E9E6B;
      --c4: #7B3FA0; --c5: #B01479;
    }
    @media (prefers-color-scheme: dark) {
      :root {
        --paper: #15171B; --card: #1E2127; --ink: #E9E7E2; --soft: #A6ABB3;
        --accent: #6CC3D3; --rule: #2C3038;
        --c0: #FF7A63; --c1: #6EA6FF; --c2: #FFC24D; --c3: #5FD49E;
        --c4: #C08CF0; --c5: #F070B8;
      }
    }
    * { box-sizing: border-box; }
    body {
      margin: 0; background: var(--paper); color: var(--ink);
      font: 17px/1.6 system-ui, -apple-system, "Segoe UI", Roboto,
        "Helvetica Neue", Arial, sans-serif;
      -webkit-text-size-adjust: 100%;
    }
    main { max-width: 720px; margin: 0 auto; padding: 40px 16px 56px; }
    .brand {
      margin: 0; font-size: 46px; line-height: 1.05; font-weight: 800;
      letter-spacing: 0.02em;
    }
    h1 { margin: 6px 0 2px; font-size: 26px; line-height: 1.25; }
    .updated { margin: 0 0 24px; color: var(--soft); font-size: 15px; }
    h2 { margin: 32px 0 8px; font-size: 21px; line-height: 1.3; }
    p { margin: 0 0 12px; }
    ul { margin: 0 0 12px; padding-left: 1.3em; }
    li { margin: 6px 0; }
    li::marker { color: var(--accent); }
    a { color: var(--accent); text-underline-offset: 2px; }
    .summary {
      margin-top: 28px; padding: 6px 22px 10px; background: var(--card);
      border: 1px solid var(--rule); border-radius: 20px;
    }
    .summary h2 { margin-top: 16px; }
    footer {
      margin-top: 40px; padding-top: 16px; border-top: 1px solid var(--rule);
      color: var(--soft); font-size: 14px;
    }
  </style>
</head>
<body>
  <main>
    <p class="brand">''');
  // The app's name in the game's piece colours.
  final letters = policyApp.split('');
  for (var i = 0; i < letters.length; i++) {
    out.write(
      '<span style="color: var(--c${i % 6})">${_esc(letters[i])}</span>',
    );
  }
  out.write('''</p>
    <h1>Privacy policy</h1>
    <p class="updated">Last updated $policyUpdated</p>
    <p>${_text(policyIntro)}</p>
''');
  for (final (i, section) in policySections.indexed) {
    // The short version stands out at the top.
    final summary = i == 0;
    out
      ..write(summary ? '    <section class="summary">\n' : '    <section>\n')
      ..write('      <h2>${_esc(section.heading)}</h2>\n');
    for (final b in section.blocks) {
      out.write(_block(b));
    }
    out.write('    </section>\n');
  }
  out.write('''    <footer>
      ${_esc(policyApp)} is made by ${_esc(policyDeveloper)}. Contact:
      <a href="mailto:$policyContact">$policyContact</a>
    </footer>
  </main>
</body>
</html>
''');

  final file = File('docs/privacy-policy.html')
    ..createSync(recursive: true)
    ..writeAsStringSync(out.toString());
  stdout.writeln('Wrote ${file.path}');
}
