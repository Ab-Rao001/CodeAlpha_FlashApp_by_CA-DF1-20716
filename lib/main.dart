import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const FlashQuizApp());
}

/// Simple flashcard model with question and answer.
class Flashcard {
  Flashcard({
    required this.id,
    required this.question,
    required this.answer,
  });

  final int id;
  final String question;
  final String answer;

  Flashcard copyWith({
    int? id,
    String? question,
    String? answer,
  }) {
    return Flashcard(
      id: id ?? this.id,
      question: question ?? this.question,
      answer: answer ?? this.answer,
    );
  }
}

/// Root app widget with bottom navigation and shared flashcard state.
class FlashQuizApp extends StatefulWidget {
  const FlashQuizApp({super.key});

  @override
  State<FlashQuizApp> createState() => _FlashQuizAppState();
}

class _FlashQuizAppState extends State<FlashQuizApp> {
  int _currentIndex = 0;

  // In-memory list of flashcards, loaded from local storage.
  List<Flashcard> _flashcards = [];

  int _nextId = 3;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadFlashcards();
  }

  Future<void> _loadFlashcards() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList('flashcards') ?? [];
    final cards = <Flashcard>[];
    for (final item in stored) {
      final parts = item.split('||');
      if (parts.length != 3) continue;
      final id = int.tryParse(parts[0]);
      if (id == null) continue;
      cards.add(
        Flashcard(
          id: id,
          question: parts[1],
          answer: parts[2],
        ),
      );
    }
    setState(() {
      _flashcards = cards;
      if (_flashcards.isEmpty) {
        // Seed with a couple of example cards so the app isn't empty first run.
        _flashcards = [
          Flashcard(
            id: 1,
            question: 'What is the capital of France?',
            answer: 'Paris',
          ),
          Flashcard(
            id: 2,
            question: 'What is 2 + 2?',
            answer: '4',
          ),
        ];
      }
      _nextId =
          _flashcards.isEmpty ? 1 : (_flashcards.map((c) => c.id).reduce((a, b) => a > b ? a : b) + 1);
      _currentIndex = _flashcards.isEmpty ? 0 : 0;
      _isLoaded = true;
    });
  }

  Future<void> _persistFlashcards() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = _flashcards
        .map((f) => '${f.id}||${f.question.replaceAll('||', ' ')}||${f.answer.replaceAll('||', ' ')}')
        .toList();
    await prefs.setStringList('flashcards', encoded);
  }

  void _addFlashcard(String question, String answer) {
    setState(() {
      _flashcards.add(
        Flashcard(id: _nextId++, question: question, answer: answer),
      );
    });
    _persistFlashcards();
  }

  void _updateFlashcard(Flashcard updated) {
    final index = _flashcards.indexWhere((f) => f.id == updated.id);
    if (index == -1) return;
    setState(() {
      _flashcards[index] = updated;
    });
    _persistFlashcards();
  }

  void _deleteFlashcard(Flashcard card) {
    setState(() {
      _flashcards.removeWhere((f) => f.id == card.id);
      if (_flashcards.isEmpty) {
        _currentIndex = 0;
      } else if (_currentIndex >= _flashcards.length) {
        _currentIndex = _flashcards.length - 1;
      }
    });
    _persistFlashcards();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Flashcard Quiz',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          useMaterial3: true,
        ),
        home: const Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Flashcard Quiz',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: _MainScaffold(
        flashcards: _flashcards,
        currentIndex: _currentIndex,
        onIndexChanged: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        onAdd: _addFlashcard,
        onUpdate: _updateFlashcard,
        onDelete: _deleteFlashcard,
      ),
    );
  }
}

class _MainScaffold extends StatefulWidget {
  const _MainScaffold({
    required this.flashcards,
    required this.currentIndex,
    required this.onIndexChanged,
    required this.onAdd,
    required this.onUpdate,
    required this.onDelete,
  });

  final List<Flashcard> flashcards;
  final int currentIndex;
  final ValueChanged<int> onIndexChanged;
  final void Function(String question, String answer) onAdd;
  final void Function(Flashcard updated) onUpdate;
  final void Function(Flashcard card) onDelete;

  @override
  State<_MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<_MainScaffold> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedTab,
        children: [
          QuizScreen(
            flashcards: widget.flashcards,
            currentIndex: widget.currentIndex,
            onIndexChanged: widget.onIndexChanged,
          ),
          FlashcardListScreen(
            flashcards: widget.flashcards,
            onAdd: widget.onAdd,
            onUpdate: widget.onUpdate,
            onDelete: widget.onDelete,
          ),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) {
          setState(() {
            _selectedTab = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.quiz_outlined),
            label: 'Quiz',
          ),
          NavigationDestination(
            icon: Icon(Icons.view_agenda_outlined),
            label: 'Flashcards',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

/// Quiz screen showing a single flashcard with navigation and show/hide answer.
class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.flashcards,
    required this.currentIndex,
    required this.onIndexChanged,
  });

  final List<Flashcard> flashcards;
  final int currentIndex;
  final ValueChanged<int> onIndexChanged;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  bool _showAnswer = false;

  @override
  void didUpdateWidget(covariant QuizScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _showAnswer = false;
    }
  }

  void _goPrevious() {
    if (widget.flashcards.isEmpty) return;
    if (widget.currentIndex == 0) return;
    widget.onIndexChanged(widget.currentIndex - 1);
  }

  void _goNext() {
    if (widget.flashcards.isEmpty) return;
    if (widget.currentIndex >= widget.flashcards.length - 1) return;
    widget.onIndexChanged(widget.currentIndex + 1);
  }

  @override
  Widget build(BuildContext context) {
    final hasCards = widget.flashcards.isNotEmpty;
    final Flashcard? currentCard =
        hasCards ? widget.flashcards[widget.currentIndex] : null;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Flashcard Quiz',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Center(
                child: hasCards
                    ? Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _showAnswer
                                    ? currentCard!.answer
                                    : currentCard!.question,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(height: 1.4),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.menu_book_outlined,
                            size: 64,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No flashcards yet',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Add some flashcards in the Flashcards tab.',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: Colors.grey[600]),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 16),
            if (hasCards)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Card ${widget.currentIndex + 1} of ${widget.flashcards.length}',
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: Colors.grey[600]),
                  ),
                ],
              ),
            const SizedBox(height: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton(
                  onPressed: hasCards ? _goPrevious : null,
                  child: const Text('Previous'),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: hasCards
                      ? () {
                          setState(() {
                            _showAnswer = !_showAnswer;
                          });
                        }
                      : null,
                  child: Text(_showAnswer ? 'Hide Answer' : 'Show Answer'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: hasCards ? _goNext : null,
                  child: const Text('Next'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Flashcards list screen allowing add, edit, and delete.
class FlashcardListScreen extends StatelessWidget {
  const FlashcardListScreen({
    super.key,
    required this.flashcards,
    required this.onAdd,
    required this.onUpdate,
    required this.onDelete,
  });

  final List<Flashcard> flashcards;
  final void Function(String question, String answer) onAdd;
  final void Function(Flashcard updated) onUpdate;
  final void Function(Flashcard card) onDelete;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Flashcards'),
        centerTitle: true,
      ),
      body: flashcards.isEmpty
          ? const Center(
              child: Text('No flashcards yet. Tap the + button to add one.'),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemBuilder: (context, index) {
                final card = flashcards[index];
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  tileColor: Colors.grey[100],
                  title: Text(
                    card.question,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    card.answer,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () async {
                    final result =
                        await Navigator.of(context).push<FlashcardFormResult>(
                      MaterialPageRoute(
                        builder: (_) => FlashcardFormScreen(
                          initialQuestion: card.question,
                          initialAnswer: card.answer,
                          title: 'Edit Flashcard',
                        ),
                      ),
                    );
                    if (result == null) return;
                    if (result.isDeleted) {
                      onDelete(card);
                    } else if (result.question != null &&
                        result.answer != null) {
                      onUpdate(
                        card.copyWith(
                          question: result.question!,
                          answer: result.answer!,
                        ),
                      );
                    }
                  },
                );
              },
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemCount: flashcards.length,
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.of(context).push<FlashcardFormResult>(
            MaterialPageRoute(
              builder: (_) => const FlashcardFormScreen(
                title: 'Add Flashcard',
              ),
            ),
          );
          if (result == null) return;
          if (result.question != null && result.answer != null) {
            onAdd(result.question!, result.answer!);
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Add'),
      ),
    );
  }
}

/// Result object for the add/edit flashcard form.
class FlashcardFormResult {
  FlashcardFormResult({
    this.question,
    this.answer,
    this.isDeleted = false,
  });

  final String? question;
  final String? answer;
  final bool isDeleted;
}

/// Add/Edit flashcard form screen.
class FlashcardFormScreen extends StatefulWidget {
  const FlashcardFormScreen({
    super.key,
    this.initialQuestion,
    this.initialAnswer,
    required this.title,
  });

  final String? initialQuestion;
  final String? initialAnswer;
  final String title;

  @override
  State<FlashcardFormScreen> createState() => _FlashcardFormScreenState();
}

class _FlashcardFormScreenState extends State<FlashcardFormScreen> {
  late final TextEditingController _questionController;
  late final TextEditingController _answerController;

  @override
  void initState() {
    super.initState();
    _questionController =
        TextEditingController(text: widget.initialQuestion ?? '');
    _answerController = TextEditingController(text: widget.initialAnswer ?? '');
  }

  @override
  void dispose() {
    _questionController.dispose();
    _answerController.dispose();
    super.dispose();
  }

  void _save() {
    final question = _questionController.text.trim();
    final answer = _answerController.text.trim();
    if (question.isEmpty || answer.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in both question and answer.'),
        ),
      );
      return;
    }
    Navigator.of(context).pop(
      FlashcardFormResult(
        question: question,
        answer: answer,
      ),
    );
  }

  void _delete() {
    Navigator.of(context).pop(
      FlashcardFormResult(isDeleted: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialQuestion != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        centerTitle: true,
        actions: [
          if (isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
              tooltip: 'Delete',
            ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Question',
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(color: Colors.grey[700]),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _questionController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Enter your question here...',
                  filled: true,
                  fillColor: Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Answer',
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(color: Colors.grey[700]),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _answerController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Provide the answer...',
                  filled: true,
                  fillColor: Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _save,
                      child: const Text('Save'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Placeholder profile screen.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('Profile (coming soon)'),
      ),
    );
  }
}


