import 'package:flutter/material.dart';
// Note: You must add the 'provider' package to your pubspec.yaml file:
// dependencies:
//   flutter:
//     sdk: flutter
//   provider: ^6.0.0 (or newer)
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async'; // Needed for Future.delayed
import 'dart:convert'; // Needed for JSON encoding/decoding for the API call

// --- 1. MOCK DATA MODELS & SERVICE ---

/// Represents a simple language learning item.
class Flashcard {
  final String language;
  final String term;
  final String translation;
  final String pronunciation;

  Flashcard(this.language, this.term, this.translation, this.pronunciation);
}

/// Represents a quiz question.
class QuizItem {
  final String question;
  final String correctAnswer;
  final List<String> options;
  final String language;

  QuizItem(this.question, this.correctAnswer, this.options, this.language);
}

/// Mock data for the two supported languages.
final List<Flashcard> mockFlashcards = [
  // Japanese (JA) - Expanded with more common phrases
  Flashcard('JA', 'おはようございます', 'Good Morning', 'Ohayō gozaimasu'),
  Flashcard('JA', 'ありがとうございます', 'Thank you (polite)', 'Arigatō gozaimasu'),
  Flashcard('JA', '水', 'Water', 'Mizu'),
  Flashcard('JA', '一', 'One', 'Ichi'),
  Flashcard('JA', 'すみません', 'Excuse me/Sorry', 'Sumimasen'),
  Flashcard('JA', 'こんにちは', 'Hello/Good afternoon', 'Konnichiwa'),
  Flashcard('JA', 'こんばんは', 'Good evening', 'Konbanwa'),
  Flashcard('JA', 'さようなら', 'Goodbye', 'Sayōnara'),
  Flashcard('JA', 'はい', 'Yes', 'Hai'),
  Flashcard('JA', 'いいえ', 'No', 'Iie'),
  Flashcard('JA', 'お疲れ様', 'Good work/Thank you for your work', 'Otsukaresama'),
  Flashcard('JA', 'いただきます', 'Thank you for the meal (before eating)', 'Itadakimasu'),
  Flashcard('JA', 'ごちそうさま', 'Thank you for the meal (after eating)', 'Gochisōsama'),
  Flashcard('JA', 'お元気ですか', 'How are you?', 'Ogenki desu ka'),
  Flashcard('JA', '元気です', 'I am fine', 'Genki desu'),
  
  // Chinese (ZH) - Expanded with more common phrases
  Flashcard('ZH', '你好', 'Hello', 'Nǐ hǎo'),
  Flashcard('ZH', '谢谢', 'Thank you', 'Xièxiè'),
  Flashcard('ZH', '二', 'Two', 'Èr'),
  Flashcard('ZH', '饭', 'Food', 'Fàn'),
  Flashcard('ZH', '对不起', 'Sorry', 'Duìbùqǐ'),
  Flashcard('ZH', '早上好', 'Good morning', 'Zǎo shang hǎo'),
  Flashcard('ZH', '晚上好', 'Good evening', 'Wǎn shàng hǎo'),
  Flashcard('ZH', '再见', 'Goodbye', 'Zàijiàn'),
  Flashcard('ZH', '是的', 'Yes', 'Shì de'),
  Flashcard('ZH', '不是', 'No', 'Bù shì'),
  Flashcard('ZH', '请', 'Please', 'Qǐng'),
  Flashcard('ZH', '不客气', 'You\'re welcome', 'Bú kèqi'),
  Flashcard('ZH', '没关系', 'It\'s okay/No problem', 'Méi guānxi'),
  Flashcard('ZH', '你好吗', 'How are you?', 'Nǐ hǎo ma'),
  Flashcard('ZH', '我很好', 'I am fine', 'Wǒ hěn hǎo'),
];

/// Mock data for the quiz. Now 10 questions per language.
final List<QuizItem> mockQuizItems = [
  // Japanese (JA) - 10 items
  QuizItem('What is "Good Morning" (polite) in Japanese?', 'Ohayō gozaimasu (おはようございます)', ['Konnichiwa (こんにちは)', 'Arigatō gozaimasu (ありがとうございます)', 'Ohayō gozaimasu (おはようございます)'], 'JA'),
  QuizItem('How do you say "Thank you" (polite)?', 'Arigatō gozaimasu (ありがとうございます)', ['Dōmo (どうも)', 'Arigatō gozaimasu (ありがとうございます)', 'Gomen nasai (ごめんなさい)'], 'JA'),
  QuizItem('What is the word for "One"?', 'Ichi (一)', ['Ni (二)', 'Ichi (一)', 'San (三)'], 'JA'),
  QuizItem('How do you say "Water" in Japanese?', 'Mizu (水)', ['Kasa (傘)', 'Mizu (水)', 'Pan (パン)'], 'JA'),
  QuizItem('What is "Excuse me/Sorry"?', 'Sumimasen (すみません)', ['Sayōnara (さようなら)', 'Sumimasen (すみません)', 'Dōzo (どうぞ)'], 'JA'),
  QuizItem('How do you ask "What is this?"', 'Kore wa nan desu ka? (これは何ですか?)', ['Doko desu ka? (どこですか?)', 'Kore wa nan desu ka? (これは何ですか?)', 'Ikura desu ka? (いくらですか?)'], 'JA'),
  QuizItem('What is the number "Ten"?', 'Jū (十)', ['Go (五)', 'Nana (七)', 'Jū (十)'], 'JA'),
  QuizItem('How do you say "Yes"?', 'Hai (はい)', ['Iie (いいえ)', 'Hai (はい)', 'Moshi moshi (もしもし)'], 'JA'),
  QuizItem('Which means "I understand"?', 'Wakarimasu (分かります)', ['Wakarimasen (分かりません)', 'Wakarimasu (分かります)', 'Tanoshii (楽しい)'], 'JA'),
  QuizItem('What is the phrase for "Goodbye" (formal)?', 'Sayōnara (さようなら)', ['Ja ne (じゃあね)', 'Oyasumi (おやすみ)', 'Sayōnara (さようなら)'], 'JA'),

  // Chinese (ZH) - 10 items
  QuizItem('What is "Hello" in Chinese?', 'Nǐ hǎo (你好)', ['Zǎo shang hǎo (早上好)', 'Xièxiè (谢谢)', 'Nǐ hǎo (你好)'], 'ZH'),
  QuizItem('How do you say "Thank you"?', 'Xièxiè (谢谢)', ['Bú kèqi (不客气)', 'Duìbùqǐ (对不起)', 'Xièxiè (谢谢)'], 'ZH'),
  QuizItem('Which word means "Good Morning"?', 'Zǎo shang hǎo (早上好)', ['Wǎn shàng hǎo (晚上好)', 'Zǎo shang hǎo (早上好)', 'Zàijiàn (再见)'], 'ZH'),
  QuizItem('How do you apologize?', 'Duìbùqǐ (对不起)', ['Méi guānxi (没关系)', 'Duìbùqǐ (对不起)', 'Qǐngwèn (请问)'], 'ZH'),
  QuizItem('What is the number "Two"?', 'Èr (二)', ['Yī (一)', 'Sān (三)', 'Èr (二)'], 'ZH'),
  QuizItem('How do you say "Please"?', 'Qǐng (请)', ['Mǎi (买)', 'Qǐng (请)', 'Chī (吃)'], 'ZH'),
  QuizItem('What does "Zàijiàn" mean?', 'Goodbye', ['Hello', 'Goodbye', 'How are you?'], 'ZH'),
  QuizItem('What is the word for "Food"?', 'Fàn (饭)', ['Shuǐ (水)', 'Chá (茶)', 'Fàn (饭)'], 'ZH'),
  QuizItem('How do you ask "How much money"?', 'Duōshǎo qián (多少钱)', ['Nǎlǐ (哪里)', 'Shénme (什么)', 'Duōshǎo qián (多少钱)'], 'ZH'),
  QuizItem('Which means "I love you"?', 'Wǒ ài nǐ (我爱你)', ['Wǒ hěn hǎo (我很好)', 'Tā shì shéi (她是谁)', 'Wǒ ài nǐ (我爱你)'], 'ZH'),
];

/// A simple user model.
class AppUser {
  final String id;
  final String email;
  AppUser({required this.id, required this.email});
}

/// Handles user progress tracking for quizzes and flashcards
class UserProgressService with ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  
  // Quiz scores by language
  Map<String, int> _quizScores = {};
  Map<String, int> _quizAttempts = {};
  
  // Flashcard progress by language
  Map<String, Set<String>> _completedFlashcards = {};
  Map<String, int> _flashcardStreaks = {};
  
  // Getters
  int getQuizScore(String language) => _quizScores[language] ?? 0;
  int getQuizAttempts(String language) => _quizAttempts[language] ?? 0;
  int getCompletedFlashcards(String language) => _completedFlashcards[language]?.length ?? 0;
  int getFlashcardStreak(String language) => _flashcardStreaks[language] ?? 0;
  
  // Update quiz score
  Future<void> updateQuizScore(String userId, String language, int score, int totalQuestions) async {
    _quizScores[language] = score;
    _quizAttempts[language] = (_quizAttempts[language] ?? 0) + 1;
    
    await _db.collection('userProgress').doc(userId).set({
      'quizScores': _quizScores,
      'quizAttempts': _quizAttempts,
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    
    notifyListeners();
  }
  
  // Mark flashcard as completed
  Future<void> markFlashcardCompleted(String userId, String language, String flashcardTerm) async {
    _completedFlashcards[language] ??= <String>{};
    _completedFlashcards[language]!.add(flashcardTerm);
    
    // Update streak (simple implementation - increment for each completion)
    _flashcardStreaks[language] = (_flashcardStreaks[language] ?? 0) + 1;
    
    await _db.collection('userProgress').doc(userId).set({
      'completedFlashcards': _completedFlashcards.map((k, v) => MapEntry(k, v.toList())),
      'flashcardStreaks': _flashcardStreaks,
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    
    notifyListeners();
  }
  
  // Load user progress from Firebase
  Future<void> loadUserProgress(String userId) async {
    try {
      final doc = await _db.collection('userProgress').doc(userId).get();
      if (doc.exists) {
        final data = doc.data()!;
        _quizScores = Map<String, int>.from(data['quizScores'] ?? {});
        _quizAttempts = Map<String, int>.from(data['quizAttempts'] ?? {});
        _flashcardStreaks = Map<String, int>.from(data['flashcardStreaks'] ?? {});
        
        // Convert completed flashcards back to Set
        final completedData = data['completedFlashcards'] as Map<String, dynamic>? ?? {};
        _completedFlashcards = completedData.map((k, v) => MapEntry(k, Set<String>.from(v)));
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading user progress: $e');
    }
  }
}

/// Handles user authentication state using ChangeNotifier (Provider pattern).
class AuthService with ChangeNotifier {
  AppUser? _currentUser;
  bool _isLoading = false;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  AppUser? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;

  String selectedLanguage = 'JA'; // Default language

  void setSelectedLanguage(String lang) {
    selectedLanguage = lang;
    notifyListeners();
  }

  // Simulates a successful login
  Future<void> login(String email, String password, BuildContext context) async {
    _isLoading = true;
    notifyListeners();

    // Simulate network delay
    await Future.delayed(const Duration(seconds: 2));

    if (email == 'user@example.com' && password == 'password') {
      _currentUser = AppUser(id: '123', email: email);
      // Ensure user doc exists
      await _db.collection('users').doc(_currentUser!.id).set({
        'email': _currentUser!.email,
        'createdAt': FieldValue.serverTimestamp(),
        'lastLoginAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      
      // Load user progress after successful login
      final progressService = Provider.of<UserProgressService>(context, listen: false);
      await progressService.loadUserProgress(_currentUser!.id);
    } else {
      // For demonstration, a fake error is shown
      debugPrint('Login failed: Invalid credentials');
    }

    _isLoading = false;
    notifyListeners();
  }

  // Simulates a successful registration and auto-login
  Future<void> register(String email, String password, BuildContext context) async {
    _isLoading = true;
    notifyListeners();

    // Simulate network delay and user creation
    await Future.delayed(const Duration(seconds: 2));

    // Simple validation
    if (email.isNotEmpty && password.length >= 6) {
      _currentUser = AppUser(id: '456', email: email); // Auto-login after success
      await _db.collection('users').doc(_currentUser!.id).set({
        'email': _currentUser!.email,
        'createdAt': FieldValue.serverTimestamp(),
        'lastLoginAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      
      // Load user progress after successful registration
      final progressService = Provider.of<UserProgressService>(context, listen: false);
      await progressService.loadUserProgress(_currentUser!.id);
    } else {
      debugPrint('Registration failed: Invalid input');
    }

    _isLoading = false;
    notifyListeners();
  }

  // Simulates logging out
  void logout() {
    _currentUser = null;
    notifyListeners();
  }
}

// --- 2. MAIN APPLICATION SETUP ---

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(
    // Inject the AuthService and UserProgressService into the widget tree
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => AuthService()),
        ChangeNotifierProvider(create: (context) => UserProgressService()),
      ],
      child: const LanguageLearningApp(),
    ),
  );
}

class LanguageLearningApp extends StatelessWidget {
  const LanguageLearningApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PolyglotPal',
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
        useMaterial3: true,
        fontFamily: 'Inter',
      ),
      // Watch the authentication state to decide which screen to show
      home: Consumer<AuthService>(
        builder: (context, authService, child) {
          if (authService.isAuthenticated) {
            return const HomeScreen();
          } else {
            return const LoginPage();
          }
        },
      ),
    );
  }
}

// --- 3. AUTHENTICATION SCREENS ---

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController(text: 'user@example.com');
  final TextEditingController _passwordController = TextEditingController(text: 'password');

  void _login() {
    final authService = Provider.of<AuthService>(context, listen: false);
    authService.login(_emailController.text, _passwordController.text, context);
  }

  @override
  Widget build(BuildContext context) {
    // Watch for loading state changes
    final authService = Provider.of<AuthService>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('PolyglotPal Login', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Icon(Icons.language, size: 80, color: Colors.deepPurple),
              const SizedBox(height: 24),
              Text(
                'Learn Japanese & Chinese!',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.deepPurple),
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _emailController,
                decoration: InputDecoration(
                  labelText: 'Email',
                  prefixIcon: const Icon(Icons.email),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: authService.isLoading ? null : _login,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: authService.isLoading
                    ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                )
                    : const Text('Log In', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => const RegistrationPage()),
                  );
                },
                child: const Text('New user? Register Here', style: TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(height: 16),
              const Text(
                'Use: user@example.com / password',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RegistrationPage extends StatefulWidget {
  const RegistrationPage({super.key});

  @override
  State<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  void _register() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    await authService.register(_emailController.text, _passwordController.text, context);
    if (authService.isAuthenticated) {
      // Pop to HomeScreen after successful registration (auto-login)
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Register Account', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Icon(Icons.person_add, size: 80, color: Colors.deepPurple),
              const SizedBox(height: 24),
              Text(
                'Create Your PolyglotPal Account',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.deepPurple),
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email',
                  prefixIcon: const Icon(Icons.email),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Password (min 6 characters)',
                  prefixIcon: const Icon(Icons.lock),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: authService.isLoading ? null : _register,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: authService.isLoading
                    ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                )
                    : const Text('Register', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


// --- 4. MAIN APPLICATION HOME (After Login) ---

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);

    return DefaultTabController(
      length: 4, // Dashboard, Flashcards, Quiz, Translate
      child: Scaffold(
        appBar: AppBar(
          title: Text('Welcome, ${authService.currentUser!.email.split('@')[0]}', style: const TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: Colors.deepPurple,
          foregroundColor: Colors.white,
          actions: [
            // Language Selector
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: DropdownButton<String>(
                value: authService.selectedLanguage,
                icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(value: 'JA', child: Text('🇯🇵 Japanese', style: TextStyle(color: Colors.deepPurple))),
                  DropdownMenuItem(value: 'ZH', child: Text('🇨🇳 Chinese', style: TextStyle(color: Colors.deepPurple))),
                ],
                onChanged: (String? newValue) {
                  if (newValue != null) {
                    authService.setSelectedLanguage(newValue);
                  }
                },
              ),
            ),
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Logout',
              onPressed: authService.logout,
            ),
          ],
          bottom: const TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.deepPurpleAccent,
            tabs: [
              Tab(icon: Icon(Icons.dashboard), text: 'Dashboard'),
              Tab(icon: Icon(Icons.layers), text: 'Flashcards'),
              Tab(icon: Icon(Icons.quiz), text: 'Quiz'),
              Tab(icon: Icon(Icons.translate), text: 'Translate'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            DashboardScreen(userId: authService.currentUser!.id, languageCode: authService.selectedLanguage),
            const FlashcardScreen(),
            const QuizScreen(),
            const TranslationScreen(),
          ],
        ),
      ),
    );
  }
}

// --- 5. FEATURE SCREENS (Dashboard, Flashcards, Quiz) ---

class DashboardScreen extends StatelessWidget {
  final String userId;
  final String languageCode;

  const DashboardScreen({required this.userId, required this.languageCode, super.key});

  String _getLanguageName(String code) {
    return code == 'JA' ? 'Japanese' : 'Chinese';
  }

  @override
  Widget build(BuildContext context) {
    final progressService = Provider.of<UserProgressService>(context);
    final langName = _getLanguageName(languageCode);
    final quizLength = mockQuizItems.where((item) => item.language == languageCode).length;
    final totalFlashcards = mockFlashcards.where((c) => c.language == languageCode).length;
    
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'My Learning Progress: $langName',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.deepPurple),
          ),
          const SizedBox(height: 20),
          _buildStatCard(context, 'Total Words Available', '$totalFlashcards', Colors.purpleAccent),
          _buildStatCard(context, 'Words Completed', '${progressService.getCompletedFlashcards(languageCode)}', Colors.green),
          _buildStatCard(context, 'Total Quiz Questions', '$quizLength', Colors.indigo),
          _buildStatCard(context, 'Quiz Score', '${progressService.getQuizScore(languageCode)}/$quizLength', Colors.teal),
          _buildStatCard(context, 'Quiz Attempts', '${progressService.getQuizAttempts(languageCode)}', Colors.blue),
          _buildStatCard(context, 'Learning Streak', '${progressService.getFlashcardStreak(languageCode)} Days 🔥', Colors.orange),
          const SizedBox(height: 30),
          Text(
            'User ID: $userId',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, String title, String value, Color color) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class FlashcardScreen extends StatelessWidget {
  const FlashcardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final currentCards = mockFlashcards.where((card) => card.language == authService.selectedLanguage).toList();

    if (currentCards.isEmpty) {
      return const Center(child: Text('No flashcards found for this language.'));
    }

    return Center(
      child: SizedBox(
        height: 400, // Fixed height for the card area
        child: PageView.builder(
          itemCount: currentCards.length,
          itemBuilder: (context, index) {
            return _FlashcardWidget(card: currentCards[index]);
          },
        ),
      ),
    );
  }
}

class _FlashcardWidget extends StatefulWidget {
  final Flashcard card;
  const _FlashcardWidget({required this.card});

  @override
  State<_FlashcardWidget> createState() => _FlashcardWidgetState();
}

class _FlashcardWidgetState extends State<_FlashcardWidget> {
  bool _showTranslation = false;
  bool _isCompleted = false;

  void _toggleCard() {
    setState(() {
      _showTranslation = !_showTranslation;
    });
    
    // Mark as completed when user sees the translation
    if (_showTranslation && !_isCompleted) {
      _markAsCompleted();
    }
  }
  
  void _markAsCompleted() {
    if (!_isCompleted) {
      setState(() {
        _isCompleted = true;
      });
      
      // Update progress in the service
      final authService = Provider.of<AuthService>(context, listen: false);
      final progressService = Provider.of<UserProgressService>(context, listen: false);
      progressService.markFlashcardCompleted(authService.currentUser!.id, widget.card.language, widget.card.term);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _toggleCard,
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 40.0),
        elevation: 10,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        color: _showTranslation ? Colors.deepPurple.shade50 : Colors.white,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: _isCompleted ? Colors.green : Colors.deepPurple, 
              width: 3
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.all(30.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_isCompleted)
                    const Icon(Icons.check_circle, color: Colors.green, size: 30),
                  const SizedBox(),
                  if (_isCompleted)
                    const Text('Completed!', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                _showTranslation ? widget.card.translation : widget.card.term,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: _showTranslation ? Colors.deepPurple : Colors.black87,
                ),
              ),
              const SizedBox(height: 20),
              if (_showTranslation)
                Text(
                  'Pronunciation: ${widget.card.pronunciation}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontStyle: FontStyle.italic,
                    color: Colors.black54,
                  ),
                ),
              const Spacer(),
              Text(
                _showTranslation ? 'Tap to see the word' : 'Tap to see the translation',
                style: TextStyle(color: Colors.grey.shade600),
              )
            ],
          ),
        ),
      ),
    );
  }
}

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int _currentQuestionIndex = 0;
  int _score = 0;
  bool _isAnswered = false;
  String? _selectedOption;
  String? _message;

  void _checkAnswer(String selectedAnswer, QuizItem currentItem) {
    if (_isAnswered) return;

    setState(() {
      _selectedOption = selectedAnswer;
      _isAnswered = true;
      if (selectedAnswer == currentItem.correctAnswer) {
        _score++;
        _message = 'Correct! Great job.';
      } else {
        _message = 'Incorrect. The correct answer was: ${currentItem.correctAnswer}';
      }
    });
  }

  void _nextQuestion(List<QuizItem> quizItems) {
    setState(() {
      if (_currentQuestionIndex < quizItems.length - 1) {
        _currentQuestionIndex++;
        _isAnswered = false;
        _selectedOption = null;
        _message = null;
      } else {
        // Quiz is finished, save the score
        final authService = Provider.of<AuthService>(context, listen: false);
        final progressService = Provider.of<UserProgressService>(context, listen: false);
        progressService.updateQuizScore(authService.currentUser!.id, authService.selectedLanguage, _score, quizItems.length);
        
        _message = 'Quiz Finished! Your final score is $_score/${quizItems.length}.';
        _isAnswered = true; // Prevents re-answering the final screen
      }
    });
  }

  void _restartQuiz() {
    setState(() {
      _currentQuestionIndex = 0;
      _score = 0;
      _isAnswered = false;
      _selectedOption = null;
      _message = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final quizItems = mockQuizItems.where((item) => item.language == authService.selectedLanguage).toList();

    if (quizItems.isEmpty) {
      return const Center(child: Text('No quiz available for this language yet.'));
    }

    // Check if the quiz is fully complete
    if (_currentQuestionIndex >= quizItems.length && _message != null && _isAnswered) {
      return _buildResultsScreen(quizItems.length);
    }

    final currentItem = quizItems[_currentQuestionIndex];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LinearProgressIndicator(
            value: (_currentQuestionIndex + 1) / quizItems.length,
            backgroundColor: Colors.grey.shade300,
            color: Colors.deepPurple,
          ),
          const SizedBox(height: 10),
          Text(
            'Question ${_currentQuestionIndex + 1} of ${quizItems.length}',
            style: const TextStyle(fontSize: 16, color: Colors.deepPurple),
          ),
          const SizedBox(height: 30),
          Card(
            elevation: 5,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: Padding(
              padding: const EdgeInsets.all(25.0),
              child: Text(
                currentItem.question,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 20),
          ...currentItem.options.map((option) => _buildOptionButton(option, currentItem)),
          const SizedBox(height: 30),
          if (_message != null)
            _buildMessageContainer(),
          const SizedBox(height: 20),
          if (_isAnswered)
            ElevatedButton(
              onPressed: () => _nextQuestion(quizItems),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(
                _currentQuestionIndex == quizItems.length - 1 ? 'See Results' : 'Next Question',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOptionButton(String option, QuizItem currentItem) {
    Color? color;
    IconData? icon;

    if (_isAnswered) {
      if (option == currentItem.correctAnswer) {
        color = Colors.green.shade600;
        icon = Icons.check_circle;
      } else if (option == _selectedOption) {
        color = Colors.red.shade600;
        icon = Icons.cancel;
      } else {
        color = Colors.grey.shade300;
      }
    } else {
      color = Colors.deepPurple.shade50;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: ElevatedButton(
        onPressed: _isAnswered ? null : () => _checkAnswer(option, currentItem),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: _isAnswered ? Colors.white : Colors.deepPurple,
          elevation: 2,
          padding: const EdgeInsets.all(15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          side: _isAnswered && option == currentItem.correctAnswer ? const BorderSide(color: Colors.green, width: 2) : null,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                option,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: _isAnswered && (option == currentItem.correctAnswer || option == _selectedOption) ? Colors.white : Colors.black87),
              ),
            ),
            if (icon != null) Icon(icon, color: _isAnswered ? Colors.white : Colors.black87),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageContainer() {
    bool isCorrect = _message!.startsWith('Correct');
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isCorrect ? Colors.green.shade50 : Colors.red.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isCorrect ? Colors.green.shade300 : Colors.red.shade300),
      ),
      child: Text(
        _message!,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: isCorrect ? Colors.green.shade800 : Colors.red.shade800,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildResultsScreen(int totalQuestions) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.star, size: 80, color: Colors.orange),
            const SizedBox(height: 20),
            Text(
              'Quiz Complete!',
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.bold, color: Colors.deepPurple),
            ),
            const SizedBox(height: 10),
            Text(
              'Your Final Score:',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Text(
              '$_score / $totalQuestions',
              style: Theme.of(context).textTheme.displayLarge?.copyWith(fontWeight: FontWeight.w900, color: Colors.teal),
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              onPressed: _restartQuiz,
              icon: const Icon(Icons.refresh),
              label: const Text('Restart Quiz'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- 6. NEW FEATURE: TRANSLATION SCREEN ---

class TranslationScreen extends StatefulWidget {
  const TranslationScreen({super.key});

  @override
  State<TranslationScreen> createState() => _TranslationScreenState();
}

class _TranslationScreenState extends State<TranslationScreen> {
  final TextEditingController _englishController = TextEditingController();
  String _translationResult = '';
  bool _isLoadingTranslation = false;

  // Helper function to handle the API call with resilient fallbacks for web
  Future<void> _performTranslation(String textToTranslate, String targetLangCode) async {
    if (textToTranslate.trim().isEmpty) {
      setState(() => _translationResult = 'Please enter text to translate.');
      return;
    }

    setState(() {
      _isLoadingTranslation = true;
      _translationResult = 'Translating...';
    });

    // First check if we have a direct translation in our flashcards
    String? directTranslation = _getDirectTranslation(textToTranslate.toLowerCase().trim(), targetLangCode);
    if (directTranslation != null) {
      setState(() => _translationResult = directTranslation);
      setState(() => _isLoadingTranslation = false);
      return;
    }

    final List<String> libreTranslateEndpoints = [
      'https://libretranslate.de/translate',
      'https://translate.argosopentech.com/translate',
      'https://translate.mentality.rip/translate',
    ];
    final toCode = targetLangCode == 'JA' ? 'ja' : 'zh';
    final librePayload = {
      'q': textToTranslate,
      'source': 'en',
      'target': toCode,
      'format': 'text'
    };

    try {
      String? translated;

      if (kIsWeb) {
        // Try LibreTranslate first for better accuracy
        for (final endpoint in libreTranslateEndpoints) {
          try {
            final response = await http
                .post(
                  Uri.parse(endpoint),
                  headers: {'Content-Type': 'application/json'},
                  body: jsonEncode(librePayload),
                )
                .timeout(const Duration(seconds: 15));
            if (response.statusCode == 200) {
              final Map<String, dynamic> jsonResponse = jsonDecode(response.body) as Map<String, dynamic>;
              translated = (jsonResponse['translatedText'] as String?)?.trim();
              if (translated != null && translated.isNotEmpty && !_isKatakanaTransliteration(translated, targetLangCode)) {
                break;
              }
            }
          } catch (_) {}
        }

        // If LibreTranslate fails or gives poor results, try MyMemory
        if (translated == null || translated.isEmpty || _isKatakanaTransliteration(translated, targetLangCode)) {
          final String pair = targetLangCode == 'JA' ? 'en|ja' : 'en|zh-CN';
          final uri = Uri.parse('https://api.mymemory.translated.net/get').replace(queryParameters: {
            'q': textToTranslate,
            'langpair': pair,
          });
          try {
            final response = await http.get(uri).timeout(const Duration(seconds: 15));
            if (response.statusCode == 200) {
              final Map<String, dynamic> data = jsonDecode(response.body) as Map<String, dynamic>;
              final myMemoryResult = (data['responseData']?['translatedText'] as String?)?.trim();
              if (myMemoryResult != null && myMemoryResult.isNotEmpty && !_isKatakanaTransliteration(myMemoryResult, targetLangCode)) {
                translated = myMemoryResult;
              }
            }
          } catch (_) {}
        }
      } else {
        // Non-web (mobile/desktop) can use LibreTranslate directly
        for (final endpoint in libreTranslateEndpoints) {
          try {
            final response = await http
                .post(
                  Uri.parse(endpoint),
                  headers: {'Content-Type': 'application/json'},
                  body: jsonEncode(librePayload),
                )
                .timeout(const Duration(seconds: 15));

            if (response.statusCode == 200) {
              final Map<String, dynamic> jsonResponse = jsonDecode(response.body) as Map<String, dynamic>;
              translated = (jsonResponse['translatedText'] as String?)?.trim();
              if (translated != null && translated.isNotEmpty && !_isKatakanaTransliteration(translated, targetLangCode)) {
                break; // success
              }
            }
          } catch (_) {
            // try next endpoint
          }
        }
        // Fallback to MyMemory if needed
        if (translated == null || translated.isEmpty || _isKatakanaTransliteration(translated, targetLangCode)) {
          final String pair = targetLangCode == 'JA' ? 'en|ja' : 'en|zh-CN';
          final uri = Uri.parse('https://api.mymemory.translated.net/get').replace(queryParameters: {
            'q': textToTranslate,
            'langpair': pair,
          });
          try {
            final response = await http.get(uri).timeout(const Duration(seconds: 15));
            if (response.statusCode == 200) {
              final Map<String, dynamic> data = jsonDecode(response.body) as Map<String, dynamic>;
              final myMemoryResult = (data['responseData']?['translatedText'] as String?)?.trim();
              if (myMemoryResult != null && myMemoryResult.isNotEmpty && !_isKatakanaTransliteration(myMemoryResult, targetLangCode)) {
                translated = myMemoryResult;
              }
            }
          } catch (_) {}
        }
      }

      if (translated != null && translated.isNotEmpty) {
        setState(() => _translationResult = translated!);
      } else {
        setState(() => _translationResult = 'Translation failed. Please try again or check if the text is in our learning database.');
      }
    } catch (e) {
      setState(() => _translationResult = 'An error occurred during translation: ${e.toString()}');
    } finally {
      setState(() => _isLoadingTranslation = false);
    }
  }

  // Check if translation is just katakana transliteration (poor quality)
  bool _isKatakanaTransliteration(String text, String targetLangCode) {
    if (targetLangCode != 'JA') return false;
    
    // Check if the text contains mostly katakana characters (which indicates transliteration)
    final katakanaRegex = RegExp(r'[\u30A0-\u30FF]+');
    final hiraganaRegex = RegExp(r'[\u3040-\u309F]+');
    final kanjiRegex = RegExp(r'[\u4E00-\u9FAF]+');
    
    // If it's mostly katakana and contains common transliteration patterns, it's likely poor quality
    if (katakanaRegex.hasMatch(text) && !hiraganaRegex.hasMatch(text) && !kanjiRegex.hasMatch(text)) {
      return true;
    }
    
    // Check for common transliteration patterns
    final commonTransliterations = ['グッド', 'モーニング', 'サンキュー', 'ハロー', 'イエス', 'ノー'];
    return commonTransliterations.any((pattern) => text.contains(pattern));
  }

  // Get direct translation from our flashcard database
  String? _getDirectTranslation(String englishText, String targetLangCode) {
    final matchingCards = mockFlashcards.where((card) => 
      card.language == targetLangCode && 
      card.translation.toLowerCase().contains(englishText)
    ).toList();
    
    if (matchingCards.isNotEmpty) {
      return matchingCards.first.term;
    }
    
    // Also check reverse - if user types the English meaning, give the foreign term
    final reverseMatch = mockFlashcards.where((card) => 
      card.language == targetLangCode && 
      card.translation.toLowerCase() == englishText
    ).toList();
    
    if (reverseMatch.isNotEmpty) {
      return reverseMatch.first.term;
    }
    
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final targetLangCode = authService.selectedLanguage;
    final targetLangName = targetLangCode == 'JA' ? 'Japanese' : 'Chinese';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'English to $targetLangName Translator',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: Colors.deepPurple),
          ),
          const SizedBox(height: 15),
          // English Input Area
          TextField(
            controller: _englishController,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: 'Enter English Text',
              hintText: 'Type a word or sentence here...',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 20),
          // Translate Button
          ElevatedButton.icon(
            onPressed: _isLoadingTranslation
                ? null
                : () => _performTranslation(_englishController.text, targetLangCode),
            icon: _isLoadingTranslation
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.send),
            label: Text(_isLoadingTranslation ? 'Translating...' : 'Translate to $targetLangName'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 30),
          // Translation Output
          Text(
            'Translation Result:',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.deepPurple),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.deepPurple.shade200, width: 2),
            ),
            constraints: const BoxConstraints(minHeight: 100),
            child: SelectableText(
              _translationResult.isEmpty ? 'The translated text will appear here.' : _translationResult,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w500, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}

