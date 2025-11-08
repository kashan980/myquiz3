import 'dart:math'; // <-- FIX 1: Changed dot to colon

import 'package:flutter/material.dart';

// 1. --- Data Model ---
// A simple class to hold our flashcard data.
class QuizItem {
  final int id;
  final String question;
  final String answer;
  bool isFlipped;

  QuizItem({
    required this.id,
    required this.question,
    required this.answer,
    this.isFlipped = false,
  });
}

// 2. --- Main Application ---
void main() {
  runApp(const FlashcardApp());
}

class FlashcardApp extends StatelessWidget {
  const FlashcardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Flashcards',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        brightness: Brightness.dark,
        cardTheme: CardThemeData(
          // <-- FIX 2: Added 'Data'
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 4,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
      ),
      home: const FlashcardScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

// 3. --- Main Screen (StatefulWidget) ---
// This widget manages the state of the app.
class FlashcardScreen extends StatefulWidget {
  const FlashcardScreen({super.key});

  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen> {
  // A GlobalKey is needed to control the AnimatedList.
  final GlobalKey<SliverAnimatedListState> _listKey =
      GlobalKey<SliverAnimatedListState>();

  // This holds the actual data for the list.
  List<QuizItem> _quizItems = [];
  int _learnedCount = 0;
  int _totalCount = 0;
  int _nextItemId = 0; // To create unique IDs for keys

  @override
  void initState() {
    super.initState();
    // Load the initial set of questions when the app starts.
    _loadNewQuiz();
  }

  /// Helper to generate dummy data
  List<QuizItem> _generateDummyData(int count) {
    List<String> questions = [
      "What is Flutter?",
      "What is a Widget?",
      "What's the difference between `Stateless` and `Stateful`?",
      "What is `BuildContext`?",
      "What is the purpose of `pubspec.yaml`?",
      "What is Hot Reload?",
      "What is a `Future` in Dart?",
      "What is a `Stream` in Dart?",
      "What is `async`/`await`?",
      "What is the root of all widgets?",
    ];
    List<String> answers = [
      "A UI toolkit from Google for building beautiful, natively compiled applications for mobile, web, and desktop from a single codebase.",
      "The basic building block of a UI in Flutter. Everything is a widget, from a button to padding to a screen.",
      "A `StatelessWidget` is immutable (its properties can't change). A `StatefulWidget` can maintain state that might change during the widget's lifetime.",
      "It's a handle to the location of a widget in the widget tree. It's passed to the `build` method.",
      "The project's manifest file. It manages dependencies (like packages), fonts, images, and other project metadata.",
      "A feature that allows you to quickly inject updated source code files into a running Dart VM, reflecting changes instantly without a full restart.",
      "An object representing a potential value or error that will be available at some time in the future.",
      "A sequence of asynchronous events. It's like an asynchronous `Iterable`.",
      "Keywords used to write asynchronous code that looks like synchronous code, making it easier to read.",
      "The `runApp()` function, which inflates the given widget and attaches it to the screen.",
    ];

    // Use Random to shuffle the list for more "realism" on refresh
    final random = Random();
    questions.shuffle(random);
    answers.shuffle(random);

    return List.generate(count, (i) {
      final id = _nextItemId++;
      return QuizItem(
        id: id,
        question: questions[i % questions.length],
        answer: answers[i % answers.length],
      );
    });
  }

  /// REQUIREMENT 3: Pull to Refresh
  /// Resets the quiz list with new data.
  Future<void> _loadNewQuiz() async {
    // 1. Animate all old items out of the list.
    for (int i = _quizItems.length - 1; i >= 0; i--) {
      if (_listKey.currentState == null) continue; // Check if key is mounted
      final QuizItem item = _quizItems.removeAt(i);
      _listKey.currentState!.removeItem(
        i,
        (context, animation) =>
            _buildRemovedItem(item, animation), // Removal animation
        duration: const Duration(milliseconds: 200),
      );
    }

    // Give the removal animations time to run
    await Future.delayed(Duration(milliseconds: _quizItems.length * 50));

    // 2. Generate new items
    final newItems = _generateDummyData(8);
    _nextItemId = newItems.length;

    // 3. Animate all new items into the list
    for (int i = 0; i < newItems.length; i++) {
      if (_listKey.currentState == null) continue; // Check if key is mounted
      _quizItems.insert(i, newItems[i]);
      _listKey.currentState!.insertItem(
        i,
        duration: const Duration(milliseconds: 200),
      );
    }

    // 4. Update the state for the progress bar
    setState(() {
      _totalCount = _quizItems.length;
      _learnedCount = 0;
    });
  }

  /// REQUIREMENT 6: Add a new question dynamically
  void _addItem() {
    final newId = _nextItemId++;
    final newItem = QuizItem(
      id: newId,
      question: "New Dynamic Question $newId",
      answer: "This card was added dynamically with an animation.",
    );

    // Insert at the top of the list
    _quizItems.insert(0, newItem);
    _listKey.currentState?.insertItem(
      0,
      duration: const Duration(milliseconds: 300),
    );

    // Update the total count
    setState(() {
      _totalCount = _quizItems.length;
    });
  }

  /// REQUIREMENT 2: Swipe to mark as "learned"
  /// This function is called when a card is dismissed.
  void _removeItem(int index, QuizItem item) {
    // We remove the item from our data source...
    _quizItems.removeAt(index);

    // ...and then tell the AnimatedList to animate its removal.
    // The builder function provides the widget for the "out" animation.
    _listKey.currentState?.removeItem(
      index,
      (context, animation) => _buildRemovedItem(item, animation),
      duration: const Duration(milliseconds: 300),
    );

    // Update the progress bar
    setState(() {
      _learnedCount++;
    });
  }

  /// REQUIREMENT 4: Tap to reveal
  /// Flips the card by updating its state.
  void _flipCard(int index) {
    // We just need to call setState to trigger a rebuild
    // of the card, which will flip it.
    setState(() {
      _quizItems[index].isFlipped = !_quizItems[index].isFlipped;
    });
  }

  /// Builds the animated "removal" widget.
  /// This is used by both `_loadNewQuiz` and `_removeItem`.
  Widget _buildRemovedItem(QuizItem item, Animation<double> animation) {
    return FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: SizeTransition(
        sizeFactor: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: FlashcardTile(
          item: item,
          onTap: null, // No tap behavior while removing
        ),
      ),
    );
  }

  /// Builds a single list item for the SliverAnimatedList.
  Widget _buildItem(
    BuildContext context,
    int index,
    Animation<double> animation,
  ) {
    final item = _quizItems[index];

    // The animation is provided by the SliverAnimatedList
    // for insertion.
    return SizeTransition(
      sizeFactor: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: Dismissible(
        key: ValueKey(item.id), // A unique key is crucial
        direction: DismissDirection.startToEnd,
        // This function is called *after* the dismiss animation
        onDismissed: (direction) {
          _removeItem(index, item);
        },
        background: Container(
          color: Colors.green,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          alignment: Alignment.centerLeft,
          child: const Icon(Icons.check_circle, color: Colors.white),
        ),
        child: FlashcardTile(item: item, onTap: () => _flipCard(index)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // REQUIREMENT 6: Floating Action Button to add items
      floatingActionButton: FloatingActionButton(
        onPressed: _addItem,
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        // REQUIREMENT 3: Pull to refresh
        onRefresh: _loadNewQuiz,
        child: CustomScrollView(
          slivers: [
            // REQUIREMENT 5: Optional collapsing header
            SliverAppBar(
              expandedHeight: 120.0,
              pinned: true,
              floating: false,
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  'Progress: $_learnedCount of $_totalCount Learned',
                  style: const TextStyle(fontSize: 16),
                ),
                background: Container(
                  color: Colors.blueGrey[800],
                  child: const Icon(
                    Icons.school,
                    size: 50,
                    color: Colors.white60,
                  ),
                ),
                centerTitle: true,
              ),
            ),
            // REQUIREMENT 1: Scrollable List
            // We use SliverAnimatedList to handle all list animations.
            SliverAnimatedList(
              key: _listKey,
              initialItemCount: _quizItems.length,
              itemBuilder: _buildItem,
            ),
          ],
        ),
      ),
    );
  }
}

// 4. --- Flashcard Tile Widget (Stateless) ---
// This widget represents a single card. It is stateless
// and just rebuilds when its `item` data changes.
class FlashcardTile extends StatelessWidget {
  final QuizItem item;
  final VoidCallback? onTap;

  const FlashcardTile({super.key, required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        // REQUIREMENT 4: Tap to reveal
        onTap: onTap,
        child: Container(
          height: 150,
          padding: const EdgeInsets.all(16),
          // AnimatedCrossFade gives a nice flip effect
          child: AnimatedCrossFade(
            duration: const Duration(milliseconds: 300),
            // Show QUESTION on the front
            firstChild: Center(
              child: Text(
                item.question,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            // Show ANSWER on the back
            secondChild: Center(
              child: Text(
                item.answer,
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: Colors.lightGreenAccent),
              ),
            ),
            // This bool controls which child is visible
            crossFadeState: item.isFlipped
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
          ),
        ),
      ),
    );
  }
}
