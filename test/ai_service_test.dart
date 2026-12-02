import 'package:flutter_test/flutter_test.dart';
import 'package:code/ai_service.dart';

void main() {
  test('checkInput rejects empty notes', () {
    expect(AiService.checkInput('   '), isNotNull);
  });

  test('checkInput rejects notes over 5000 characters', () {
    final String longText = 'a' * 5001;
    expect(AiService.checkInput(longText), isNotNull);
  });

  test('checkInput accepts valid notes', () {
    expect(AiService.checkInput('Normalization reduces redundant data.'), isNull);
  });

  test('checkQuestionInput validates question and 3 options', () {
    expect(AiService.checkQuestionInput('', ['a', 'b', 'c']), isNotNull);
    expect(AiService.checkQuestionInput('Q?', ['a', '', 'c']), isNotNull);
    expect(AiService.checkQuestionInput('Q?', ['a', 'b', 'c']), isNull);
  });

  test('checkCardInput validates front and back', () {
    expect(AiService.checkCardInput('', 'Back'), isNotNull);
    expect(AiService.checkCardInput('Front', ''), isNotNull);
    expect(AiService.checkCardInput('Front', 'Back'), isNull);
  });

  test('buildPrompt includes mode and option', () {
    final String prompt = AiService.buildPrompt(
      'SQL joins combine tables.',
      StudyMode.quiz,
      '5',
    );
    expect(prompt.contains('5'), isTrue);
    expect(prompt.contains('SQL joins combine tables.'), isTrue);
  });

  test('parseQuestions parses formatted reply into Question objects', () {
    const String reply = '''
Q: What does normalization reduce?
A) Redundant data
B) Table count
C) File size
''';
    final questions = AiService.parseQuestions(reply);
    expect(questions.length, 1);
    expect(questions[0].text, 'What does normalization reduce?');
    expect(questions[0].options.length, 3);
    expect(questions[0].options[0], 'Redundant data');
  });

  test('parseFlashcards parses formatted reply into Flashcard objects', () {
    const String reply = '''
Front: What is a primary key?
Back: A unique identifier for each row.
''';
    final cards = AiService.parseFlashcards(reply);
    expect(cards.length, 1);
    expect(cards[0].front, 'What is a primary key?');
    expect(cards[0].back, 'A unique identifier for each row.');
  });

  test('generate produces shorter summary for Short than Detailed', () async {
    const String notes =
        'Database normalization reduces redundant data across tables in a relational database. '
        'A primary key uniquely identifies each row in a database table. '
        'A foreign key links one table to another table using a primary key. '
        'Indexing speeds up database queries on large tables.';

    final shortResult = await AiService.generate(
      notes: notes,
      mode: StudyMode.summary,
      option: 'Short',
    );
    final detailedResult = await AiService.generate(
      notes: notes,
      mode: StudyMode.summary,
      option: 'Detailed',
    );

    expect(shortResult.summaryPoints.length, lessThanOrEqualTo(3));
    expect(
      detailedResult.summaryPoints.length,
      greaterThan(shortResult.summaryPoints.length),
    );
    expect(
      detailedResult.summaryPoints.first.startsWith('Main topics:'),
      isTrue,
    );
  });
}
