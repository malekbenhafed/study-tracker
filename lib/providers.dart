import 'dart:convert';
import 'dart:typed_data'; // Standard Uint8List
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:crypto/crypto.dart';
import 'models.dart';
import 'storage_service.dart';

// Helper for hashing
String hashPassword(String password) {
  final bytes = utf8.encode(password);
  return sha256.convert(bytes).toString();
}

class ThemeProvider with ChangeNotifier {
  final StorageService _storage = StorageService();
  ThemeMode _themeMode = ThemeMode.dark;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  ThemeProvider() {
    _loadFromStorage();
  }

  void _loadFromStorage() {
    final modeStr = _storage.getThemeMode();
    _themeMode = modeStr == 'light' ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    if (_themeMode == ThemeMode.light) {
      _themeMode = ThemeMode.dark;
      await _storage.saveThemeMode('dark');
    } else {
      _themeMode = ThemeMode.light;
      await _storage.saveThemeMode('light');
    }
    notifyListeners();
  }
}

class AuthProvider with ChangeNotifier {
  final StorageService _storage = StorageService();
  UserModel? _currentUser;
  bool _isLoading = false;

  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;

  AuthProvider() {
    tryAutoLogin();
  }

  Future<void> tryAutoLogin() async {
    _isLoading = true;
    notifyListeners();
    
    final email = _storage.getLoggedInUserEmail();
    if (email != null) {
      final user = _storage.getUser(email);
      if (user != null) {
        _currentUser = user;
      } else {
        await _storage.saveLoggedInUserEmail(null);
      }
    }
    
    _isLoading = false;
    notifyListeners();
  }

  Future<String?> login(String email, String password) async {
    if (email.trim().isEmpty || password.trim().isEmpty) {
      return "Email and password cannot be empty.";
    }

    _isLoading = true;
    notifyListeners();

    try {
      final normalizedEmail = email.trim().toLowerCase();
      final user = _storage.getUser(normalizedEmail);
      if (user == null) {
        _isLoading = false;
        notifyListeners();
        return "No user found with this email.";
      }

      final enteredHash = hashPassword(password);
      if (user.passwordHash != enteredHash) {
        _isLoading = false;
        notifyListeners();
        return "Incorrect password.";
      }

      _currentUser = user;
      await _storage.saveLoggedInUserEmail(normalizedEmail);
      
      _isLoading = false;
      notifyListeners();
      return null; // Success
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return "Login error: ${e.toString()}";
    }
  }

  Future<String?> register(String email, String username, String password) async {
    if (email.trim().isEmpty || username.trim().isEmpty || password.trim().isEmpty) {
      return "All fields are required.";
    }
    if (!email.contains('@')) {
      return "Please enter a valid email address.";
    }
    if (password.length < 6) {
      return "Password must be at least 6 characters long.";
    }

    _isLoading = true;
    notifyListeners();

    try {
      final normalizedEmail = email.trim().toLowerCase();
      final existingUser = _storage.getUser(normalizedEmail);
      if (existingUser != null) {
        _isLoading = false;
        notifyListeners();
        return "A user with this email already exists.";
      }

      final hash = hashPassword(password);
      final newUser = UserModel(
        email: normalizedEmail,
        username: username.trim(),
        passwordHash: hash,
        createdAt: DateTime.now(),
      );

      await _storage.saveUser(newUser);
      _currentUser = newUser;
      await _storage.saveLoggedInUserEmail(normalizedEmail);

      _isLoading = false;
      notifyListeners();
      return null; // Success
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return "Registration error: ${e.toString()}";
    }
  }

  Future<void> logout() async {
    _currentUser = null;
    await _storage.saveLoggedInUserEmail(null);
    notifyListeners();
  }
}

class StudyProvider with ChangeNotifier {
  final StorageService _storage = StorageService();
  String? _currentUserEmail;

  List<SubjectModel> _subjects = [];
  List<LessonModel> _lessons = [];

  // State-based routing navigation variables
  int _activeTabIndex = 0;
  String? _activeSubjectId;
  String? _activeLessonId;

  List<SubjectModel> get subjects => _subjects;
  List<LessonModel> get lessons => _lessons;

  int get activeTabIndex => _activeTabIndex;
  String? get activeSubjectId => _activeSubjectId;
  String? get activeLessonId => _activeLessonId;

  void loadData(String userEmail) {
    _currentUserEmail = userEmail;
    _subjects = _storage.getSubjectsForUser(userEmail);
    _lessons = _storage.getLessonsForUser(userEmail);
    notifyListeners();
  }

  void clearData() {
    _currentUserEmail = null;
    _subjects = [];
    _lessons = [];
    _activeTabIndex = 0;
    _activeSubjectId = null;
    _activeLessonId = null;
    notifyListeners();
  }

  // Navigation Methods
  void setTabIndex(int index) {
    _activeTabIndex = index;
    _activeSubjectId = null;
    _activeLessonId = null;
    notifyListeners();
  }

  void navigateToSubject(String subjectId) {
    _activeSubjectId = subjectId;
    _activeLessonId = null;
    notifyListeners();
  }

  void navigateToLesson(String subjectId, String lessonId) {
    _activeSubjectId = subjectId;
    _activeLessonId = lessonId;
    notifyListeners();
  }

  void goBack() {
    if (_activeLessonId != null) {
      _activeLessonId = null;
    } else if (_activeSubjectId != null) {
      _activeSubjectId = null;
    }
    notifyListeners();
  }

  // --- Subjects CRUD ---
  Future<void> addSubject(String name, String description, int colorValue) async {
    if (_currentUserEmail == null) return;
    
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final newSubject = SubjectModel(
      id: id,
      userEmail: _currentUserEmail!,
      name: name.trim(),
      description: description.trim(),
      colorValue: colorValue,
    );

    await _storage.saveSubject(newSubject);
    _subjects.add(newSubject);
    notifyListeners();
  }

  Future<void> updateSubject(SubjectModel updatedSubject) async {
    await _storage.saveSubject(updatedSubject);
    final index = _subjects.indexWhere((s) => s.id == updatedSubject.id);
    if (index != -1) {
      _subjects[index] = updatedSubject;
      notifyListeners();
    }
  }

  Future<void> deleteSubject(String subjectId) async {
    await _storage.deleteSubject(subjectId);
    _subjects.removeWhere((s) => s.id == subjectId);
    // Cascade remove lessons in local memory state
    _lessons.removeWhere((l) => l.subjectId == subjectId);
    notifyListeners();
  }

  // --- Lessons CRUD ---
  Future<String> addLesson(String subjectId, String title, String notes) async {
    if (_currentUserEmail == null) return '';

    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final newLesson = LessonModel(
      id: id,
      subjectId: subjectId,
      userEmail: _currentUserEmail!,
      title: title.trim(),
      notes: notes.trim(),
      isCompleted: false,
    );

    await _storage.saveLesson(newLesson);
    _lessons.add(newLesson);
    notifyListeners();
    return id;
  }

  Future<void> updateLesson(LessonModel updatedLesson) async {
    await _storage.saveLesson(updatedLesson);
    final index = _lessons.indexWhere((l) => l.id == updatedLesson.id);
    if (index != -1) {
      _lessons[index] = updatedLesson;
      notifyListeners();
    }
  }

  Future<void> deleteLesson(String lessonId) async {
    await _storage.deleteLesson(lessonId);
    _lessons.removeWhere((l) => l.id == lessonId);
    notifyListeners();
  }

  Future<void> toggleLessonCompletion(String lessonId) async {
    final index = _lessons.indexWhere((l) => l.id == lessonId);
    if (index != -1) {
      final updated = _lessons[index].copyWith(
        isCompleted: !_lessons[index].isCompleted,
      );
      await updateLesson(updated);
    }
  }

  // --- PDF Management ---
  Future<void> uploadPdf(String lessonId, Uint8List pdfBytes) async {
    await _storage.savePdf(lessonId, pdfBytes);
    notifyListeners(); // Notify because "has PDF" state changes
  }

  Uint8List? getPdfBytes(String lessonId) {
    return _storage.getPdf(lessonId);
  }

  Future<void> deletePdf(String lessonId) async {
    await _storage.deletePdf(lessonId);
    notifyListeners();
  }

  bool hasPdf(String lessonId) {
    return _storage.hasPdf(lessonId);
  }

  // --- Search ---
  List<SubjectModel> searchSubjects(String query) {
    if (query.trim().isEmpty) return _subjects;
    final q = query.toLowerCase();
    return _subjects.where((s) => 
      s.name.toLowerCase().contains(q) || 
      s.description.toLowerCase().contains(q)
    ).toList();
  }

  List<LessonModel> searchLessons(String query) {
    if (query.trim().isEmpty) return _lessons;
    final q = query.toLowerCase();
    return _lessons.where((l) => 
      l.title.toLowerCase().contains(q) || 
      l.notes.toLowerCase().contains(q)
    ).toList();
  }

  // --- Analytics & Progress calculations ---
  double getOverallProgress() {
    if (_lessons.isEmpty) return 0.0;
    final completed = _lessons.where((l) => l.isCompleted).length;
    return completed / _lessons.length;
  }

  double getSubjectProgress(String subjectId) {
    final subjectLessons = _lessons.where((l) => l.subjectId == subjectId).toList();
    if (subjectLessons.isEmpty) return 0.0;
    final completed = subjectLessons.where((l) => l.isCompleted).length;
    return completed / subjectLessons.length;
  }

  int getLessonsCountForSubject(String subjectId) {
    return _lessons.where((l) => l.subjectId == subjectId).length;
  }

  int getCompletedLessonsCountForSubject(String subjectId) {
    return _lessons.where((l) => l.subjectId == subjectId && l.isCompleted).length;
  }
}
