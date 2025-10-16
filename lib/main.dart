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
import 'dart:math' as math;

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
  
  // Learning days tracking
  Map<String, List<String>> _learningDays = {}; // language -> list of dates (YYYY-MM-DD)
  
  // Getters
  int getQuizScore(String language) => _quizScores[language] ?? 0;
  int getQuizAttempts(String language) => _quizAttempts[language] ?? 0;
  int getCompletedFlashcards(String language) => _completedFlashcards[language]?.length ?? 0;
  int getFlashcardStreak(String language) => _flashcardStreaks[language] ?? 0;
  
  // Get actual learning streak (consecutive days)
  int getLearningStreak(String language) {
    final days = _learningDays[language] ?? [];
    if (days.isEmpty) return 0;
    
    // Sort dates and calculate consecutive days
    final sortedDays = days.toSet().toList()..sort();
    int streak = 0;
    DateTime? lastDate;
    
    // Start from today and count backwards
    final today = DateTime.now();
    final todayStr = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    
    // Check if user learned today or yesterday
    if (sortedDays.contains(todayStr)) {
      lastDate = today;
      streak = 1;
    } else if (sortedDays.contains(_getDateString(today.subtract(const Duration(days: 1))))) {
      lastDate = today.subtract(const Duration(days: 1));
      streak = 1;
    } else {
      return 0; // No recent activity
    }
    
    // Count consecutive days backwards
    for (int i = 1; i < 365; i++) { // Max 365 days
      final checkDate = lastDate!.subtract(Duration(days: i));
      final checkDateStr = _getDateString(checkDate);
      
      if (sortedDays.contains(checkDateStr)) {
        streak++;
        lastDate = checkDate;
      } else {
        break;
      }
    }
    
    return streak;
  }
  
  String _getDateString(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
  
  // Update quiz score
  Future<void> updateQuizScore(String userId, String language, int score, int totalQuestions) async {
    _quizScores[language] = score;
    _quizAttempts[language] = (_quizAttempts[language] ?? 0) + 1;
    
    // Mark today as a learning day
    _markLearningDay(language);
    
    await _db.collection('userProgress').doc(userId).set({
      'quizScores': _quizScores,
      'quizAttempts': _quizAttempts,
      'learningDays': _learningDays,
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    
    notifyListeners();
  }
  
  // Mark flashcard as completed
  Future<void> markFlashcardCompleted(String userId, String language, String flashcardTerm) async {
    _completedFlashcards[language] ??= <String>{};
    _completedFlashcards[language]!.add(flashcardTerm);
    
    // Mark today as a learning day
    _markLearningDay(language);
    
    await _db.collection('userProgress').doc(userId).set({
      'completedFlashcards': _completedFlashcards.map((k, v) => MapEntry(k, v.toList())),
      'learningDays': _learningDays,
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    
    notifyListeners();
  }
  
  // Mark today as a learning day
  void _markLearningDay(String language) {
    _learningDays[language] ??= <String>[];
    final today = DateTime.now();
    final todayStr = _getDateString(today);
    
    if (!_learningDays[language]!.contains(todayStr)) {
      _learningDays[language]!.add(todayStr);
    }
  }
  
  // Load user progress from Firebase
  Future<void> loadUserProgress(String userId) async {
    try {
      final doc = await _db.collection('userProgress').doc(userId).get();
      if (doc.exists) {
        final data = doc.data()!;
        _quizScores = Map<String, int>.from(data['quizScores'] ?? {});
        _quizAttempts = Map<String, int>.from(data['quizAttempts'] ?? {});
        
        // Convert completed flashcards back to Set
        final completedData = data['completedFlashcards'] as Map<String, dynamic>? ?? {};
        _completedFlashcards = completedData.map((k, v) => MapEntry(k, Set<String>.from(v)));
        
        // Load learning days
        final learningDaysData = data['learningDays'] as Map<String, dynamic>? ?? {};
        _learningDays = learningDaysData.map((k, v) => MapEntry(k, List<String>.from(v)));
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

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));
    
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);

    return DefaultTabController(
      length: 4, // Dashboard, Flashcards, Quiz, Translate
      child: Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 200.0,
              floating: false,
              pinned: true,
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
              flexibleSpace: FlexibleSpaceBar(
                title: FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: Text(
                      'Welcome, ${authService.currentUser!.email.split('@')[0]}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.deepPurple.shade700,
                        Colors.deepPurple.shade400,
                        Colors.purpleAccent.shade400,
                      ],
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        top: -50,
                        right: -50,
                        child: Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.1),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -30,
                        left: -30,
                        child: Container(
                          width: 150,
                          height: 150,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.1),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                // Language Selector
                Container(
                  margin: const EdgeInsets.only(right: 8.0),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: DropdownButton<String>(
                      value: authService.selectedLanguage,
                      icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                      underline: const SizedBox(),
                      dropdownColor: Colors.deepPurple.shade600,
                      items: const [
                        DropdownMenuItem(value: 'JA', child: Text('🇯🇵 Japanese', style: TextStyle(color: Colors.white))),
                        DropdownMenuItem(value: 'ZH', child: Text('🇨🇳 Chinese', style: TextStyle(color: Colors.white))),
                      ],
                      onChanged: (String? newValue) {
                        if (newValue != null) {
                          authService.setSelectedLanguage(newValue);
                        }
                      },
                    ),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(right: 8.0),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.logout),
                    tooltip: 'Logout',
                    onPressed: authService.logout,
                  ),
                ),
              ],
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _SliverAppBarDelegate(
                TabBar(
                  indicatorColor: Colors.deepPurple,
                  labelColor: Colors.deepPurple,
                  unselectedLabelColor: Colors.grey,
                  indicatorSize: TabBarIndicatorSize.label,
                  indicatorWeight: 3,
                  tabs: [
                    Tab(icon: Icon(Icons.dashboard_rounded), text: 'Dashboard'),
                    Tab(icon: Icon(Icons.layers_rounded), text: 'Flashcards'),
                    Tab(icon: Icon(Icons.quiz_rounded), text: 'Quiz'),
                    Tab(icon: Icon(Icons.translate_rounded), text: 'Translate'),
                  ],
                ),
              ),
            ),
            SliverFillRemaining(
              child: TabBarView(
                children: [
                  DashboardScreen(userId: authService.currentUser!.id, languageCode: authService.selectedLanguage),
                  const FlashcardScreen(),
                  const QuizScreen(),
                  const TranslationScreen(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar _tabBar;

  _SliverAppBarDelegate(this._tabBar);

  @override
  double get minExtent => _tabBar.preferredSize.height;

  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Colors.white,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}

// --- 5. FEATURE SCREENS (Dashboard, Flashcards, Quiz) ---

class DashboardScreen extends StatefulWidget {
  final String userId;
  final String languageCode;

  const DashboardScreen({required this.userId, required this.languageCode, super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with TickerProviderStateMixin {
  late AnimationController _animationController;
  late List<Animation<double>> _animations;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _animations = List.generate(6, (index) {
      return Tween<double>(
        begin: 0.0,
        end: 1.0,
      ).animate(CurvedAnimation(
        parent: _animationController,
        curve: Interval(
          index * 0.1,
          (index * 0.1) + 0.6,
          curve: Curves.easeOutCubic,
        ),
      ));
    });

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  String _getLanguageName(String code) {
    return code == 'JA' ? 'Japanese' : 'Chinese';
  }

  @override
  Widget build(BuildContext context) {
    final progressService = Provider.of<UserProgressService>(context);
    final langName = _getLanguageName(widget.languageCode);
    final quizLength = mockQuizItems.where((item) => item.language == widget.languageCode).length;
    final totalFlashcards = mockFlashcards.where((c) => c.language == widget.languageCode).length;
    final completedFlashcards = progressService.getCompletedFlashcards(widget.languageCode);
    final quizScore = progressService.getQuizScore(widget.languageCode);
    final learningStreak = progressService.getLearningStreak(widget.languageCode);
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Header with animated title
          AnimatedBuilder(
            animation: _animations[0],
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, 20 * (1 - _animations[0].value)),
                child: Opacity(
                  opacity: _animations[0].value,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.deepPurple.shade50, Colors.purpleAccent.shade100],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.deepPurple,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Icon(
                            widget.languageCode == 'JA' ? Icons.flag : Icons.flag_circle,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Learning Progress',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.deepPurple,
                                ),
                              ),
                              Text(
                                langName,
                                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  color: Colors.deepPurple.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 25),
          
          // Progress Overview Card
          AnimatedBuilder(
            animation: _animations[1],
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, 20 * (1 - _animations[1].value)),
                child: Opacity(
                  opacity: _animations[1].value,
                  child: _buildProgressOverviewCard(
                    context,
                    completedFlashcards,
                    totalFlashcards,
                    quizScore,
                    quizLength,
                    learningStreak,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 25),

          // Statistics Grid
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 15,
            mainAxisSpacing: 15,
            childAspectRatio: 1.5,
            children: [
              _buildAnimatedStatCard(context, 2, 'Words Learned', '$completedFlashcards', 
                '$completedFlashcards/$totalFlashcards', Colors.green, Icons.check_circle_rounded),
              _buildAnimatedStatCard(context, 3, 'Quiz Score', '$quizScore/$quizLength', 
                '${((quizScore/quizLength) * 100).toStringAsFixed(0)}%', Colors.blue, Icons.quiz_rounded),
              _buildAnimatedStatCard(context, 4, 'Learning Streak', '$learningStreak', 
                'Days 🔥', Colors.orange, Icons.local_fire_department_rounded),
              _buildAnimatedStatCard(context, 5, 'Quiz Attempts', '${progressService.getQuizAttempts(widget.languageCode)}', 
                'Attempts', Colors.purple, Icons.analytics_rounded),
            ],
          ),
          
          const SizedBox(height: 30),
          
          // Quick Actions
          AnimatedBuilder(
            animation: _animations[5],
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, 20 * (1 - _animations[5].value)),
                child: Opacity(
                  opacity: _animations[5].value,
                  child: _buildQuickActions(context),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildProgressOverviewCard(BuildContext context, int completed, int total, int quizScore, int quizLength, int streak) {
    final progressPercentage = total > 0 ? (completed / total) * 100 : 0;
    final quizPercentage = quizLength > 0 ? (quizScore / quizLength) * 100 : 0;
    
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.deepPurple.shade50, Colors.purpleAccent.shade100],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Overall Progress',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.deepPurple,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.deepPurple,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${progressPercentage.toStringAsFixed(0)}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            LinearProgressIndicator(
              value: progressPercentage / 100,
              backgroundColor: Colors.grey.shade300,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.deepPurple),
              minHeight: 8,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _buildMiniProgress(
                    'Words', 
                    completed, 
                    total, 
                    Colors.green,
                    Icons.book_rounded,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: _buildMiniProgress(
                    'Quiz', 
                    quizScore, 
                    quizLength, 
                    Colors.blue,
                    Icons.quiz_rounded,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: _buildMiniProgress(
                    'Streak', 
                    streak, 
                    30, // Target streak
                    Colors.orange,
                    Icons.local_fire_department_rounded,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniProgress(String label, int current, int target, Color color, IconData icon) {
    final percentage = target > 0 ? (current / target) * 100 : 0;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 4),
            Text(
              '$current/$target',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: color,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: math.min(percentage / 100, 1.0),
          backgroundColor: color.withOpacity(0.2),
          valueColor: AlwaysStoppedAnimation<Color>(color),
          minHeight: 4,
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildAnimatedStatCard(BuildContext context, int animationIndex, String title, String mainValue, String subValue, Color color, IconData icon) {
    return AnimatedBuilder(
      animation: _animations[animationIndex],
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - _animations[animationIndex].value)),
          child: Opacity(
            opacity: _animations[animationIndex].value,
            child: Card(
              elevation: 6,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(icon, color: Colors.white, size: 20),
                        ),
                        Text(
                          subValue,
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      mainValue,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: Colors.deepPurple,
          ),
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            Expanded(
              child: _buildActionButton(
                'Start Quiz',
                Icons.quiz_rounded,
                Colors.blue,
                () => DefaultTabController.of(context)?.animateTo(2),
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: _buildActionButton(
                'Flashcards',
                Icons.layers_rounded,
                Colors.green,
                () => DefaultTabController.of(context)?.animateTo(1),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton(String title, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color, color.withOpacity(0.8)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FlashcardScreen extends StatefulWidget {
  const FlashcardScreen({super.key});

  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen> with TickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _nextCard() {
    if (_currentIndex < _getCurrentCards().length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousCard() {
    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  List<Flashcard> _getCurrentCards() {
    final authService = Provider.of<AuthService>(context, listen: false);
    return mockFlashcards.where((card) => card.language == authService.selectedLanguage).toList();
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final currentCards = _getCurrentCards();

    if (currentCards.isEmpty) {
      return const Center(child: Text('No flashcards found for this language.'));
    }

    return Column(
      children: [
        // Progress indicator
        Container(
          padding: const EdgeInsets.all(20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Flashcards',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.deepPurple,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_currentIndex + 1}/${currentCards.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        
        // Progress bar
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          child: LinearProgressIndicator(
            value: (_currentIndex + 1) / currentCards.length,
            backgroundColor: Colors.grey.shade300,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.deepPurple),
            minHeight: 4,
          ),
        ),
        
        const SizedBox(height: 20),
        
        // Flashcard area
        Expanded(
          child: Stack(
            children: [
              // Main flashcard
              Center(
                child: SizedBox(
                  height: 450,
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: (index) {
                      setState(() {
                        _currentIndex = index;
                      });
                    },
                    itemCount: currentCards.length,
                    itemBuilder: (context, index) {
                      return _FlashcardWidget(
                        card: currentCards[index],
                        animationController: _animationController,
                        scaleAnimation: _scaleAnimation,
                      );
                    },
                  ),
                ),
              ),
              
              // Navigation arrows
              Positioned(
                left: 20,
                top: 0,
                bottom: 0,
                child: Center(
                  child: AnimatedOpacity(
                    opacity: _currentIndex > 0 ? 1.0 : 0.3,
                    duration: const Duration(milliseconds: 200),
                    child: _buildNavigationButton(
                      Icons.arrow_back_ios_rounded,
                      _previousCard,
                      _currentIndex > 0,
                    ),
                  ),
                ),
              ),
              
              Positioned(
                right: 20,
                top: 0,
                bottom: 0,
                child: Center(
                  child: AnimatedOpacity(
                    opacity: _currentIndex < currentCards.length - 1 ? 1.0 : 0.3,
                    duration: const Duration(milliseconds: 200),
                    child: _buildNavigationButton(
                      Icons.arrow_forward_ios_rounded,
                      _nextCard,
                      _currentIndex < currentCards.length - 1,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        
        // Bottom navigation
        Container(
          padding: const EdgeInsets.all(20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildBottomButton(
                'Previous',
                Icons.arrow_back_rounded,
                _previousCard,
                _currentIndex > 0,
                Colors.grey,
              ),
              _buildBottomButton(
                'Next',
                Icons.arrow_forward_rounded,
                _nextCard,
                _currentIndex < currentCards.length - 1,
                Colors.deepPurple,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNavigationButton(IconData icon, VoidCallback onTap, bool enabled) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(
          icon,
          color: enabled ? Colors.deepPurple : Colors.grey,
          size: 24,
        ),
      ),
    );
  }

  Widget _buildBottomButton(String label, IconData icon, VoidCallback onTap, bool enabled, Color color) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: enabled ? color : Colors.grey.shade300,
          borderRadius: BorderRadius.circular(25),
          boxShadow: enabled ? [
            BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ] : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: enabled ? Colors.white : Colors.grey,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: enabled ? Colors.white : Colors.grey,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FlashcardWidget extends StatefulWidget {
  final Flashcard card;
  final AnimationController animationController;
  final Animation<double> scaleAnimation;
  
  const _FlashcardWidget({
    required this.card,
    required this.animationController,
    required this.scaleAnimation,
  });

  @override
  State<_FlashcardWidget> createState() => _FlashcardWidgetState();
}

class _FlashcardWidgetState extends State<_FlashcardWidget> with TickerProviderStateMixin {
  bool _showTranslation = false;
  bool _isCompleted = false;
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _flipAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _flipController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  void _toggleCard() {
    widget.animationController.forward().then((_) {
      widget.animationController.reverse();
    });
    
    _flipController.forward().then((_) {
      setState(() {
        _showTranslation = !_showTranslation;
      });
      _flipController.reverse();
    });
    
    // Mark as completed when user sees the translation
    if (!_showTranslation && !_isCompleted) {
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
      child: AnimatedBuilder(
        animation: widget.scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: widget.scaleAnimation.value,
            child: AnimatedBuilder(
              animation: _flipAnimation,
              builder: (context, child) {
                final isShowingFront = _flipAnimation.value < 0.5;
                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.001)
                    ..rotateY(_flipAnimation.value * math.pi),
                  child: Card(
                    margin: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 40.0),
                    elevation: 15,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: _showTranslation 
                            ? [Colors.deepPurple.shade50, Colors.purpleAccent.shade100]
                            : [Colors.white, Colors.grey.shade50],
                        ),
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(
                          color: _isCompleted ? Colors.green : Colors.deepPurple, 
                          width: 3
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(30.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Header with completion indicator
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              if (_isCompleted)
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.green,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Icon(Icons.check_circle, color: Colors.white, size: 24),
                                )
                              else
                                const SizedBox(width: 40),
                              if (_isCompleted)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.green,
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  child: const Text(
                                    'Completed!', 
                                    style: TextStyle(
                                      color: Colors.white, 
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                )
                              else
                                const SizedBox(width: 80),
                            ],
                          ),
                          const SizedBox(height: 30),
                          
                          // Main content
                          Expanded(
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  // Language flag
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.deepPurple.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                    child: Text(
                                      widget.card.language == 'JA' ? '🇯🇵' : '🇨🇳',
                                      style: const TextStyle(fontSize: 30),
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  
                                  // Main text
                                  Text(
                                    _showTranslation ? widget.card.translation : widget.card.term,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: _showTranslation ? 36 : 42,
                                      fontWeight: FontWeight.bold,
                                      color: _showTranslation ? Colors.deepPurple : Colors.black87,
                                      height: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  
                                  // Pronunciation (only when showing translation)
                                  if (_showTranslation)
                                    Container(
                                      padding: const EdgeInsets.all(15),
                                      decoration: BoxDecoration(
                                        color: Colors.deepPurple.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(15),
                                      ),
                                      child: Column(
                                        children: [
                                          Text(
                                            'Pronunciation:',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: Colors.grey.shade600,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            widget.card.pronunciation,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontStyle: FontStyle.italic,
                                              color: Colors.deepPurple.shade700,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          
                          // Bottom instruction
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _showTranslation ? 'Tap to see the word' : 'Tap to see the translation',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> with TickerProviderStateMixin {
  int _currentQuestionIndex = 0;
  int _score = 0;
  bool _isAnswered = false;
  String? _selectedOption;
  String? _message;
  late AnimationController _questionAnimationController;
  late AnimationController _optionAnimationController;
  late Animation<double> _questionSlideAnimation;
  late Animation<double> _optionFadeAnimation;

  @override
  void initState() {
    super.initState();
    _questionAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _optionAnimationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    
    _questionSlideAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _questionAnimationController,
      curve: Curves.easeOutCubic,
    ));
    
    _optionFadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _optionAnimationController,
      curve: Curves.easeInOut,
    ));
    
    _questionAnimationController.forward();
    Future.delayed(const Duration(milliseconds: 300), () {
      _optionAnimationController.forward();
    });
  }

  @override
  void dispose() {
    _questionAnimationController.dispose();
    _optionAnimationController.dispose();
    super.dispose();
  }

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
        
        // Reset animations for next question
        _questionAnimationController.reset();
        _optionAnimationController.reset();
        _questionAnimationController.forward();
        Future.delayed(const Duration(milliseconds: 300), () {
          _optionAnimationController.forward();
        });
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
    
    // Reset animations
    _questionAnimationController.reset();
    _optionAnimationController.reset();
    _questionAnimationController.forward();
    Future.delayed(const Duration(milliseconds: 300), () {
      _optionAnimationController.forward();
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
          // Header with progress
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.deepPurple.shade50, Colors.purpleAccent.shade100],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Quiz',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.deepPurple,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.deepPurple,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${_currentQuestionIndex + 1}/${quizItems.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                LinearProgressIndicator(
                  value: (_currentQuestionIndex + 1) / quizItems.length,
                  backgroundColor: Colors.grey.shade300,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.deepPurple),
                  minHeight: 8,
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Score: $_score',
                      style: TextStyle(
                        color: Colors.deepPurple,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${((_currentQuestionIndex + 1) / quizItems.length * 100).toStringAsFixed(0)}% Complete',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          
          // Question card with animation
          AnimatedBuilder(
            animation: _questionSlideAnimation,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, 30 * (1 - _questionSlideAnimation.value)),
                child: Opacity(
                  opacity: _questionSlideAnimation.value,
                  child: Card(
                    elevation: 10,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                    child: Container(
                      padding: const EdgeInsets.all(30.0),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.white, Colors.grey.shade50],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.deepPurple.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Icon(
                              Icons.quiz_rounded,
                              color: Colors.deepPurple,
                              size: 30,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            currentItem.question,
                            style: const TextStyle(
                              fontSize: 24, 
                              fontWeight: FontWeight.bold,
                              height: 1.3,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 30),
          
          // Options with animation
          AnimatedBuilder(
            animation: _optionFadeAnimation,
            builder: (context, child) {
              return Opacity(
                opacity: _optionFadeAnimation.value,
                child: Column(
                  children: currentItem.options.asMap().entries.map((entry) {
                    int index = entry.key;
                    String option = entry.value;
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: 15.0,
                        top: index == 0 ? 0 : 0,
                      ),
                      child: _buildOptionButton(option, currentItem, index),
                    );
                  }).toList(),
                ),
              );
            },
          ),
          const SizedBox(height: 30),
          
          // Message container
          if (_message != null)
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              child: _buildMessageContainer(),
            ),
          const SizedBox(height: 20),
          
          // Next button
          if (_isAnswered)
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              child: _buildNextButton(quizItems),
            ),
        ],
      ),
    );
  }

  Widget _buildOptionButton(String option, QuizItem currentItem, int index) {
    Color? color;
    IconData? icon;
    bool isSelected = option == _selectedOption;
    bool isCorrect = option == currentItem.correctAnswer;

    if (_isAnswered) {
      if (isCorrect) {
        color = Colors.green.shade600;
        icon = Icons.check_circle_rounded;
      } else if (isSelected) {
        color = Colors.red.shade600;
        icon = Icons.cancel_rounded;
      } else {
        color = Colors.grey.shade300;
      }
    } else {
      color = isSelected ? Colors.deepPurple.shade100 : Colors.deepPurple.shade50;
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _isAnswered ? null : () => _checkAnswer(option, currentItem),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: _isAnswered ? Colors.white : Colors.deepPurple,
          elevation: 0,
          padding: const EdgeInsets.all(20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: _isAnswered && isCorrect 
                ? Colors.green 
                : isSelected 
                  ? Colors.deepPurple 
                  : Colors.transparent,
              width: _isAnswered && isCorrect ? 2 : isSelected ? 2 : 0,
            ),
          ),
        ),
        child: Row(
          children: [
            // Option letter
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _isAnswered 
                  ? (isCorrect ? Colors.green.shade700 : isSelected ? Colors.red.shade700 : Colors.grey.shade400)
                  : (isSelected ? Colors.deepPurple : Colors.deepPurple.withOpacity(0.2)),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: Text(
                  String.fromCharCode(65 + index), // A, B, C, D
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Text(
                option,
                style: TextStyle(
                  fontSize: 16, 
                  fontWeight: FontWeight.w600, 
                  color: _isAnswered && (isCorrect || isSelected) 
                    ? Colors.white 
                    : Colors.black87,
                ),
              ),
            ),
            if (icon != null) 
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(icon, color: Colors.white, size: 20),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageContainer() {
    bool isCorrect = _message!.startsWith('Correct');
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isCorrect 
            ? [Colors.green.shade50, Colors.green.shade100]
            : [Colors.red.shade50, Colors.red.shade100],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isCorrect ? Colors.green.shade300 : Colors.red.shade300,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: (isCorrect ? Colors.green : Colors.red).withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isCorrect ? Colors.green : Colors.red,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Text(
              _message!,
              style: TextStyle(
                color: isCorrect ? Colors.green.shade800 : Colors.red.shade800,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNextButton(List<QuizItem> quizItems) {
    bool isLastQuestion = _currentQuestionIndex == quizItems.length - 1;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.teal.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: () => _nextQuestion(quizItems),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.teal,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              isLastQuestion ? 'See Results' : 'Next Question',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 10),
            Icon(
              isLastQuestion ? Icons.emoji_events_rounded : Icons.arrow_forward_rounded,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsScreen(int totalQuestions) {
    final percentage = (_score / totalQuestions) * 100;
    Color scoreColor;
    IconData scoreIcon;
    String scoreMessage;
    
    if (percentage >= 90) {
      scoreColor = Colors.green;
      scoreIcon = Icons.emoji_events_rounded;
      scoreMessage = 'Excellent!';
    } else if (percentage >= 70) {
      scoreColor = Colors.blue;
      scoreIcon = Icons.star_rounded;
      scoreMessage = 'Great Job!';
    } else if (percentage >= 50) {
      scoreColor = Colors.orange;
      scoreIcon = Icons.thumb_up_rounded;
      scoreMessage = 'Good Effort!';
    } else {
      scoreColor = Colors.red;
      scoreIcon = Icons.sentiment_dissatisfied_rounded;
      scoreMessage = 'Keep Practicing!';
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.deepPurple.shade50,
            Colors.purpleAccent.shade100,
          ],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Score icon with animation
              Container(
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  color: scoreColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                  border: Border.all(color: scoreColor, width: 3),
                ),
                child: Icon(
                  scoreIcon,
                  size: 80,
                  color: scoreColor,
                ),
              ),
              const SizedBox(height: 30),
              
              // Score message
              Text(
                scoreMessage,
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: scoreColor,
                ),
              ),
              const SizedBox(height: 10),
              
              // Quiz complete text
              Text(
                'Quiz Complete!',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.deepPurple,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 30),
              
              // Score display
              Container(
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [scoreColor.withOpacity(0.1), scoreColor.withOpacity(0.05)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: scoreColor.withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    Text(
                      'Your Final Score',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '$_score / $totalQuestions',
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: scoreColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                      decoration: BoxDecoration(
                        color: scoreColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${percentage.toStringAsFixed(0)}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              
              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(25),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.deepPurple.withOpacity(0.3),
                            blurRadius: 15,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: _restartQuiz,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Restart Quiz'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(25),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.teal.withOpacity(0.3),
                            blurRadius: 15,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: () => DefaultTabController.of(context)?.animateTo(0),
                        icon: const Icon(Icons.dashboard_rounded),
                        label: const Text('Dashboard'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                          elevation: 0,
                        ),
                      ),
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

