import 'package:flutter/material.dart';

import 'ai_service.dart';
import 'flashcard.dart';
import 'question.dart';
import 'theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'StudyMate',
      theme: AppTheme.lightTheme,
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  // Summary controller
  final TextEditingController _notesController = TextEditingController();

  // Quiz controllers
  final TextEditingController _questionController = TextEditingController();
  final TextEditingController _option1Controller = TextEditingController();
  final TextEditingController _option2Controller = TextEditingController();
  final TextEditingController _option3Controller = TextEditingController();
  int _correctOptionIndex = 0;
  final List<Question> _addedQuestions = [];

  // Cards controllers
  final TextEditingController _cardFrontController = TextEditingController();
  final TextEditingController _cardBackController = TextEditingController();
  final List<Flashcard> _addedCards = [];

  StudyMode _selectedMode = StudyMode.summary;
  String _summaryLength = 'Short';

  bool _isLoading = false;
  String? _errorMessage;
  AiResult? _result;

  @override
  void dispose() {
    _notesController.dispose();
    _questionController.dispose();
    _option1Controller.dispose();
    _option2Controller.dispose();
    _option3Controller.dispose();
    _cardFrontController.dispose();
    _cardBackController.dispose();
    super.dispose();
  }

  void _addQuestion() {
    final List<String> options = [
      _option1Controller.text.trim(),
      _option2Controller.text.trim(),
      _option3Controller.text.trim(),
    ];
    final String? error =
        AiService.checkQuestionInput(_questionController.text, options);

    if (error != null) {
      setState(() => _errorMessage = error);
      return;
    }

    setState(() {
      _addedQuestions.add(
        Question(
          text: _questionController.text.trim(),
          options: options,
          correctIndex: _correctOptionIndex,
        ),
      );
      _questionController.clear();
      _option1Controller.clear();
      _option2Controller.clear();
      _option3Controller.clear();
      _correctOptionIndex = 0;
      _errorMessage = null;
    });
  }

  void _addCard() {
    final String? error = AiService.checkCardInput(
      _cardFrontController.text,
      _cardBackController.text,
    );

    if (error != null) {
      setState(() => _errorMessage = error);
      return;
    }

    setState(() {
      _addedCards.add(
        Flashcard(
          front: _cardFrontController.text.trim(),
          back: _cardBackController.text.trim(),
        ),
      );
      _cardFrontController.clear();
      _cardBackController.clear();
      _errorMessage = null;
    });
  }

  Future<void> _onGeneratePressed() async {
    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _result = null;
    });

    try {
      if (_selectedMode == StudyMode.summary) {
        final AiResult result = await AiService.generate(
          notes: _notesController.text,
          mode: StudyMode.summary,
          option: _summaryLength,
        );
        setState(() {
          _result = result;
          _isLoading = false;
        });
      } else if (_selectedMode == StudyMode.quiz) {
        // If user typed a question but didn't tap + Add yet, include it
        if (_questionController.text.trim().isNotEmpty) {
          _addQuestion();
          if (_errorMessage != null) {
            setState(() => _isLoading = false);
            return;
          }
        }
        if (_addedQuestions.isEmpty) {
          throw Exception('Please add at least one question.');
        }
        setState(() {
          _result = AiResult(questions: List.from(_addedQuestions));
          _isLoading = false;
        });
      } else {
        // If user typed a card but didn't tap + Add yet, include it
        if (_cardFrontController.text.trim().isNotEmpty ||
            _cardBackController.text.trim().isNotEmpty) {
          _addCard();
          if (_errorMessage != null) {
            setState(() => _isLoading = false);
            return;
          }
        }
        if (_addedCards.isEmpty) {
          throw Exception('Please add at least one flashcard.');
        }
        setState(() {
          _result = AiResult(flashcards: List.from(_addedCards));
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('StudyMate')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Input section (changes depending on Summary / Quiz / Cards)
            _buildInputSection(),
            const SizedBox(height: 14),

            // 2. Mode buttons
            Row(
              children: [
                _buildModeButton('Summary', StudyMode.summary),
                const SizedBox(width: 8),
                _buildModeButton('Quiz', StudyMode.quiz),
                const SizedBox(width: 8),
                _buildModeButton('Cards', StudyMode.cards),
              ],
            ),
            const SizedBox(height: 12),

            // 3. Option dropdown (for Summary)
            if (_selectedMode == StudyMode.summary) ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Length:',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    DropdownButton<String>(
                      value: _summaryLength,
                      underline: const SizedBox(),
                      items: const [
                        DropdownMenuItem(value: 'Short', child: Text('Short')),
                        DropdownMenuItem(
                          value: 'Detailed',
                          child: Text('Detailed'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _summaryLength = value);
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // 4. Generate button with spinner
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _onGeneratePressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Generate',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),

            // 5. Result area (and error messages)
            _buildResultArea(),
          ],
        ),
      ),
    );
  }

  Widget _buildInputSection() {
    if (_selectedMode == StudyMode.summary) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: TextField(
          controller: _notesController,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'Paste your lecture notes here...',
            border: InputBorder.none,
            contentPadding: EdgeInsets.all(14),
          ),
        ),
      );
    }

    if (_selectedMode == StudyMode.quiz) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Add Quiz Question (${_addedQuestions.length} added)',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.indigo,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _questionController,
              decoration: const InputDecoration(
                hintText: 'Enter your question...',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Options (select the right answer):',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 6),
            _buildOptionInput(0, _option1Controller, 'Option 1'),
            const SizedBox(height: 6),
            _buildOptionInput(1, _option2Controller, 'Option 2'),
            const SizedBox(height: 6),
            _buildOptionInput(2, _option3Controller, 'Option 3'),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _addQuestion,
              icon: const Icon(Icons.add),
              label: const Text('Add Question'),
            ),
          ],
        ),
      );
    }

    // StudyMode.cards
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Add Flashcard (${_addedCards.length} added)',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.indigo,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _cardFrontController,
            decoration: const InputDecoration(
              hintText: 'Title / Key concept (Front)...',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _cardBackController,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'Answer (Back)...',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _addCard,
            icon: const Icon(Icons.add),
            label: const Text('Add Card'),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionInput(
    int index,
    TextEditingController controller,
    String hint,
  ) {
    return Row(
      children: [
        Radio<int>(
          value: index,
          groupValue: _correctOptionIndex,
          onChanged: (value) {
            if (value != null) {
              setState(() => _correctOptionIndex = value);
            }
          },
        ),
        Expanded(
          child: TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: hint,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModeButton(String label, StudyMode mode) {
    final bool isSelected = _selectedMode == mode;
    return Expanded(
      child: ElevatedButton(
        onPressed: () {
          setState(() {
            _selectedMode = mode;
            _result = null;
            _errorMessage = null;
          });
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: isSelected ? Colors.indigo : Colors.white,
          foregroundColor: isSelected ? Colors.white : Colors.indigo,
          elevation: isSelected ? 2 : 0,
          side: BorderSide(color: Colors.indigo.shade200),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _buildResultArea() {
    if (_errorMessage != null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Text(
          _errorMessage!,
          style: TextStyle(color: Colors.red.shade800),
        ),
      );
    }

    if (_result == null) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: const Center(
          child: Text(
            'Your result shows up here',
            style: TextStyle(color: Colors.grey, fontSize: 15),
          ),
        ),
      );
    }

    if (_selectedMode == StudyMode.summary) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Key Points ($_summaryLength)',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Colors.indigo,
              ),
            ),
            const SizedBox(height: 10),
            for (final point in _result!.summaryPoints)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('• $point', style: const TextStyle(fontSize: 15)),
              ),
          ],
        ),
      );
    } else if (_selectedMode == StudyMode.quiz) {
      return QuizWidget(questions: _result!.questions);
    } else {
      return FlashcardWidget(flashcards: _result!.flashcards);
    }
  }
}

class QuizWidget extends StatefulWidget {
  final List<Question> questions;

  const QuizWidget({super.key, required this.questions});

  @override
  State<QuizWidget> createState() => _QuizWidgetState();
}

class _QuizWidgetState extends State<QuizWidget> {
  int _currentIndex = 0;
  int _score = 0;
  final Map<int, int> _selectedAnswers = {};

  @override
  Widget build(BuildContext context) {
    if (widget.questions.isEmpty) {
      return const Text('No questions available.');
    }

    final Question q = widget.questions[_currentIndex];
    final int? selected = _selectedAnswers[_currentIndex];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Question ${_currentIndex + 1} of ${widget.questions.length}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.indigo,
                ),
              ),
              Text(
                'Score: $_score / ${widget.questions.length}',
                style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            q.text,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < q.options.length; i++)
            GestureDetector(
              onTap: selected != null
                  ? null
                  : () {
                      setState(() {
                        _selectedAnswers[_currentIndex] = i;
                        if (i == q.correctIndex) {
                          _score++;
                        }
                      });
                    },
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: selected == i
                      ? (i == q.correctIndex
                          ? Colors.green.shade50
                          : Colors.red.shade50)
                      : Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: selected == i
                        ? (i == q.correctIndex ? Colors.green : Colors.red)
                        : Colors.grey.shade300,
                  ),
                ),
                child: Text('○ ${q.options[i]}'),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: _currentIndex > 0
                    ? () => setState(() => _currentIndex--)
                    : null,
                child: const Text('Previous'),
              ),
              TextButton(
                onPressed: _currentIndex < widget.questions.length - 1
                    ? () => setState(() => _currentIndex++)
                    : null,
                child: const Text('Next'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class FlashcardWidget extends StatefulWidget {
  final List<Flashcard> flashcards;

  const FlashcardWidget({super.key, required this.flashcards});

  @override
  State<FlashcardWidget> createState() => _FlashcardWidgetState();
}

class _FlashcardWidgetState extends State<FlashcardWidget> {
  int _currentIndex = 0;
  bool _isFlipped = false;
  bool _isFinished = false;
  int _gotItCount = 0;
  int _reviewCount = 0;

  void _nextCard({required bool gotIt}) {
    setState(() {
      if (gotIt) {
        _gotItCount++;
      } else {
        _reviewCount++;
      }

      if (_currentIndex < widget.flashcards.length - 1) {
        _currentIndex++;
        _isFlipped = false;
      } else {
        _isFinished = true;
      }
    });
  }

  void _restart() {
    setState(() {
      _currentIndex = 0;
      _isFlipped = false;
      _isFinished = false;
      _gotItCount = 0;
      _reviewCount = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.flashcards.isEmpty) {
      return const Text('No flashcards available.');
    }

    if (_isFinished) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          children: [
            const Text(
              'All Cards Complete!',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Colors.indigo,
              ),
            ),
            const SizedBox(height: 8),
            Text('Got it: $_gotItCount  |  Review: $_reviewCount'),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _restart,
              child: const Text('Restart Cards'),
            ),
          ],
        ),
      );
    }

    final Flashcard card = widget.flashcards[_currentIndex];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Card ${_currentIndex + 1} of ${widget.flashcards.length}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.indigo,
                ),
              ),
              Text(
                'Got it: $_gotItCount  |  Review: $_reviewCount',
                style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => setState(() => _isFlipped = !_isFlipped),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _isFlipped ? Colors.indigo.shade50 : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.indigo.shade200),
              ),
              child: Column(
                children: [
                  Text(
                    _isFlipped ? card.back : card.front,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '(tap to flip)',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _nextCard(gotIt: true),
                  child: const Text('Got it'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _nextCard(gotIt: false),
                  child: const Text('Review'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
