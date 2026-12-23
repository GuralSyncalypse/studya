import 'dart:convert';

const sampleBankTitle = 'Number practice';

// Keep the default bank larger than a ten-question session.
String sampleBankJson({int count = 12, int chapters = 3}) => jsonEncode({
  'version': 1,
  'title': sampleBankTitle,
  'questions': [
    for (var i = 0; i < count; i++)
      {
        'id': i + 1,
        'chapter': 'Chapter ${i % chapters + 1}',
        'text': i.isEven
            ? 'What is $i + 1?'
            : 'Which numbers are greater than ${i + 1}?',
        'options': {
          'A': '$i',
          'B': '${i + 1}',
          'C': '${i + 2}',
          'D': '${i + 3}',
        },
        'answer': i.isEven ? 'B' : ['C', 'D'],
        'explanation': i.isEven
            ? 'Adding one to $i gives ${i + 1}.'
            : 'Both C and D are greater than ${i + 1}.',
      },
  ],
});
