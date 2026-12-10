// Paths to bundled assets. One folder per kind under `assets/`; design
// sources and review files live in `design/` and are not bundled.

const catalogAsset = 'assets/content/catalog.json';

const characterNames = [
  'bear', 'elephant', 'fox', 'owl', 'penguin', 'rabbit', 'snail', 'turtle', //
];

/// One pattern per piece colour, in the same order as `pieceColors`.
const patternNames = [
  'dots',
  'diagonal',
  'stripes',
  'waves',
  'plus',
  'confetti',
  'checks',
  'zigzag', //
];

String characterSvg(String name) => 'assets/characters/$name.svg';

/// Buttons, card shapes, icons and the paper background.
String uiSvg(String name) => 'assets/ui/$name.svg';
String patternSvg(String name) => 'assets/patterns/pattern_$name.svg';

/// The highest number card there is (ages 5 and 6; see `age_plan.dart`).
const lastNumber = 100;

const _toNineteen = [
  'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', //
  'ten', 'eleven', 'twelve', 'thirteen', 'fourteen', 'fifteen', 'sixteen',
  'seventeen', 'eighteen', 'nineteen',
];
const _tens = [
  'twenty', 'thirty', 'forty', 'fifty', 'sixty', 'seventy', 'eighty', //
  'ninety',
];

/// The name of [n], from 1 to [lastNumber]: "seven", "twenty-one", "forty",
/// "one hundred".
String numberName(int n) {
  assert(n >= 1 && n <= lastNumber);
  if (n < 20) return _toNineteen[n - 1];
  if (n == 100) return 'one hundred';
  final tens = _tens[n ~/ 10 - 2];
  return n % 10 == 0 ? tens : '$tens-${_toNineteen[n % 10 - 1]}';
}

/// The name of one digit of a longer number, "0" to "9": "zero", "one".
String digitName(String digit) =>
    digit == '0' ? 'zero' : numberName(int.parse(digit));

/// The highest number that is also counted out, object by object. Above it
/// a number round is the digits only: thirty things to drag is a chore, and
/// they would not fit on a phone.
const lastCountedNumber = 10;

/// What is counted in each number round, 1 to [lastCountedNumber], as drawn
/// in `assets/numbers/<n>/item.svg`: one of it, and more than one. Must match
/// COUNTED in tool/voice_list.py, which lists the recordings.
const countedThings = [
  ('apple', 'apples'),
  ('shoe', 'shoes'),
  ('banana', 'bananas'),
  ('car', 'cars'),
  ('cup', 'cups'),
  ('balloon', 'balloons'),
  ('leaf', 'leaves'),
  ('cookie', 'cookies'),
  ('orange', 'oranges'),
  ('star', 'stars'),
];

/// Said as the [count]th thing lands in number [n]'s round: "one banana",
/// "two bananas", "three bananas". Null for a number with nothing counted.
String? countLine(int n, int count) {
  if (n < 1 || n > countedThings.length) return null;
  final (one, many) = countedThings[n - 1];
  return '${numberName(count)} ${count == 1 ? one : many}';
}

/// The object counted for number [n]. Placeholder: the parade
/// animals, then the star and sparkle, until per-number art exists.
String numberItemSvg(int n) => n <= characterNames.length
    ? characterSvg(characterNames[n - 1])
    : uiSvg(n == 9 ? 'icon_star' : 'sparkle');

/// Path relative to `assets/`, as the audio player expects it.
String sfxSource(String name) => 'sfx/$name.mp3';
