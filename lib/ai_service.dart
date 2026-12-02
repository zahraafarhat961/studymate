import 'dart:async';

import 'flashcard.dart';
import 'question.dart';

enum StudyMode { summary, quiz, cards }

class AiResult {
  final List<String> summaryPoints;
  final List<Question> questions;
  final List<Flashcard> flashcards;

  AiResult({
    this.summaryPoints = const [],
    this.questions = const [],
    this.flashcards = const [],
  });
}

class AiService {
  // 1. Check input: empty or too long
  static String? checkInput(String notes) {
    final String trimmed = notes.trim();
    if (trimmed.isEmpty) {
      return 'Please paste your lecture notes first.';
    }
    if (trimmed.length > 5000) {
      return 'Notes are too long. Please keep them under 5000 characters.';
    }
    return null;
  }

  static String? checkQuestionInput(String question, List<String> options) {
    if (question.trim().isEmpty) {
      return 'Please enter a question.';
    }
    for (int i = 0; i < options.length; i++) {
      if (options[i].trim().isEmpty) {
        return 'Please fill in all 3 options.';
      }
    }
    return null;
  }

  static String? checkCardInput(String front, String back) {
    if (front.trim().isEmpty) {
      return 'Please enter the key concept / title.';
    }
    if (back.trim().isEmpty) {
      return 'Please enter the answer.';
    }
    return null;
  }

  // 2. Build prompt: mix notes with the chosen mode and option
  static String buildPrompt(String notes, StudyMode mode, String option) {
    if (mode == StudyMode.summary) {
      return 'Summarize these lecture notes as $option bullet points:\n$notes';
    } else if (mode == StudyMode.quiz) {
      return 'Create $option multiple-choice questions from these notes:\n$notes';
    } else {
      return 'Create $option study flashcards (front and back) from these notes:\n$notes';
    }
  }

  // 3. Call AI API (with timeout and error handling)
  static Future<String> callAiApi(
    String prompt,
    String notes,
    StudyMode mode,
    String option,
  ) async {
    try {
      await Future.delayed(const Duration(milliseconds: 500))
          .timeout(const Duration(seconds: 10));

      return _generateSampleReply(notes, mode, option);
    } on TimeoutException {
      throw Exception('Request timed out. Please try again.');
    } catch (e) {
      throw Exception('Could not connect. Check your internet connection.');
    }
  }

  // 4. Parse reply: turn text into Summary bullets, Question, or Flashcard objects
  static List<String> parseSummary(String reply) {
    return reply
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'^[•\-\*]\s*'), '').trim())
        .where((line) => line.isNotEmpty)
        .toList();
  }

  static List<Question> parseQuestions(String reply) {
    final List<Question> questions = [];
    final List<String> blocks = reply.trim().split('\n\n');

    for (final block in blocks) {
      final List<String> lines = block
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();

      if (lines.length >= 4) {
        questions.add(
          Question(
            text: lines[0].replaceFirst(RegExp(r'^Q:\s*'), ''),
            options: [
              lines[1].replaceFirst(RegExp(r'^A\)\s*'), ''),
              lines[2].replaceFirst(RegExp(r'^B\)\s*'), ''),
              lines[3].replaceFirst(RegExp(r'^C\)\s*'), ''),
            ],
            correctIndex: 0,
          ),
        );
      }
    }
    return questions;
  }

  static List<Flashcard> parseFlashcards(String reply) {
    final List<Flashcard> cards = [];
    final List<String> blocks = reply.trim().split('\n\n');

    for (final block in blocks) {
      final List<String> lines = block
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();

      if (lines.length >= 2) {
        cards.add(
          Flashcard(
            front: lines[0].replaceFirst(RegExp(r'^Front:\s*'), ''),
            back: lines[1].replaceFirst(RegExp(r'^Back:\s*'), ''),
          ),
        );
      }
    }
    return cards;
  }

  // Full chain: check -> prompt -> API -> parse
  static Future<AiResult> generate({
    required String notes,
    required StudyMode mode,
    required String option,
  }) async {
    final String? error = checkInput(notes);
    if (error != null) {
      throw Exception(error);
    }

    final String prompt = buildPrompt(notes, mode, option);
    final String reply = await callAiApi(prompt, notes, mode, option);

    if (mode == StudyMode.summary) {
      return AiResult(summaryPoints: parseSummary(reply));
    } else if (mode == StudyMode.quiz) {
      return AiResult(questions: parseQuestions(reply));
    } else {
      return AiResult(flashcards: parseFlashcards(reply));
    }
  }

  static String _generateSampleReply(
    String notes,
    StudyMode mode,
    String option,
  ) {
    final List<String> sentences = notes
        .split(RegExp(r'[.!?\n]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    if (sentences.isEmpty) {
      sentences.add(notes.trim());
    }

    // Ignore common filler words when finding important words
    const Set<String> stopWords = {
      'the', 'is', 'a', 'an', 'in', 'on', 'of', 'to', 'and', 'or',
      'that', 'this', 'for', 'with', 'as', 'are', 'was', 'were', 'be',
      'it', 'by', 'at', 'from', 'have', 'has', 'had', 'not', 'but',
    };

    // Count how often each meaningful word appears
    final Map<String, int> wordScores = {};
    for (final s in sentences) {
      final words = s.toLowerCase().split(RegExp(r'[^a-z0-9]+'));
      for (final w in words) {
        if (w.length > 2 && !stopWords.contains(w)) {
          wordScores[w] = (wordScores[w] ?? 0) + 1;
        }
      }
    }

    // Score each sentence by its important words
    final List<MapEntry<int, int>> ranked = [];
    for (int i = 0; i < sentences.length; i++) {
      int score = 0;
      final words = sentences[i].toLowerCase().split(RegExp(r'[^a-z0-9]+'));
      for (final w in words) {
        score += wordScores[w] ?? 0;
      }
      ranked.add(MapEntry(i, score));
    }
    ranked.sort((a, b) => b.value.compareTo(a.value));

    if (option == 'Short') {
      // Pick top 3 sentences, keep original order, and shorten each to ~10 words
      final List<int> topIndices = ranked.take(3).map((e) => e.key).toList()
        ..sort();

      final List<String> shortPoints = topIndices.map((i) {
        final List<String> words = sentences[i].split(RegExp(r'\s+'));
        if (words.length > 10) {
          return '• ${words.take(10).join(' ')}...';
        }
        return '• ${sentences[i]}';
      }).toList();

      return shortPoints.join('\n');
    } else {
      // Detailed: show main topics + up to 6 full key sentences in order
      final List<MapEntry<String, int>> topWords = wordScores.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final String topics = topWords.take(4).map((e) => e.key).join(', ');

      final List<int> topIndices = ranked.take(6).map((e) => e.key).toList()
        ..sort();

      final List<String> detailedPoints = [
        if (topics.isNotEmpty) '• Main topics: $topics',
        for (final i in topIndices) '• ${sentences[i]}',
      ];

      return detailedPoints.join('\n');
    }
  }
}
