/// What the game tells a child to do, said when the helping hand appears.
const promptLetters = 'Put the letters back!';
const promptLetter = 'Put the letter back!';
const promptSentence = 'Put the words in the sentence!';
const promptNumber = 'Put the number back!';
const promptCount = 'Put them all in the shapes!';

/// Said after every finished word and sentence, one at random: the lines
/// for the child's age, and the ones for every age. Each has a studio
/// recording (see tool/voice_list.py, which lists the same lines).
const praiseByAge = <int, List<String>>{
  2: [
    'Good job!',
    'Well done!',
    'Yay!',
    'Amazing!',
    'Lovely!',
    'Clever!',
    'You did it!',
    'Super!',
    'Beautiful!',
    'I love it!',
    'You are special!',
  ],
  3: [
    'You are amazing!',
    'Wonderful!',
    'Fantastic!',
    'Excellent!',
    'Good thinking!',
    "That's beautiful!",
    'Very nice!',
    'I am proud of you!',
    'Great effort!',
    'What a lovely idea!',
  ],
  4: [
    'Brilliant!',
    'Outstanding!',
    'Super effort!',
    'You are a problem-solver!',
    'I like how you tried!',
    'You did that all by yourself!',
    'Keep it up!',
    'You should be proud!',
  ],
  5: [
    'Incredible!',
    'Magnificent!',
    'Spectacular!',
    'You are a star!',
    'You are a fast learner!',
    'You are so talented!',
    'Your hard work paid off!',
    'You made great progress!',
    'Believe in yourself!',
  ],
  6: [
    'Exceptional work!',
    'Remarkable effort!',
    'You are capable!',
    'You are independent!',
    'You showed determination!',
    'You handled that beautifully!',
    'Your patience is impressive!',
    'You have a wonderful attitude!',
    'You are becoming stronger every day!',
    'Be proud of your achievements!',
  ],
};

/// Praise for every age, mixed in with the age's own.
const praiseForAll = [
  'I believe in you.',
  'I love your effort.',
  'You make me smile.',
  'I am proud of your effort.',
  'Every day you learn something new.',
  'You can do hard things.',
];

/// The praise for a child of [age] (2 to 6).
List<String> praiseForAge(int age) => [
  ...praiseByAge[age.clamp(2, 6)]!,
  ...praiseForAll,
];

/// How long a child can sit without touching before the hand shows them.
Duration hintAfter({required bool young}) =>
    young ? const Duration(seconds: 6) : const Duration(seconds: 10);

final _demosShown = <String>{};

/// True the first time each kind of round is played since the app opened,
/// so older children see the demonstration once, not every round.
bool firstTimeThisSession(String kind) => _demosShown.add(kind);
