import 'dart:typed_data';
import 'package:hive_flutter/hive_flutter.dart';
import 'models.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  late Box _settingsBox;
  late Box _usersBox;
  late Box _subjectsBox;
  late Box _lessonsBox;
  late Box _pdfBox;

  Future<void> init() async {
    await Hive.initFlutter();
    
    // Open all boxes
    _settingsBox = await Hive.openBox('settings_box');
    _usersBox = await Hive.openBox('users_box');
    _subjectsBox = await Hive.openBox('subjects_box');
    _lessonsBox = await Hive.openBox('lessons_box');
    _pdfBox = await Hive.openBox('pdf_box');
  }

  // --- Theme & Session Settings ---
  String getThemeMode() {
    return _settingsBox.get('theme_mode', defaultValue: 'dark') as String;
  }

  Future<void> saveThemeMode(String mode) async {
    await _settingsBox.put('theme_mode', mode);
  }

  String? getLoggedInUserEmail() {
    return _settingsBox.get('logged_in_user_email') as String?;
  }

  Future<void> saveLoggedInUserEmail(String? email) async {
    if (email == null) {
      await _settingsBox.delete('logged_in_user_email');
    } else {
      await _settingsBox.put('logged_in_user_email', email);
    }
  }

  // --- Users ---
  Future<void> saveUser(UserModel user) async {
    await _usersBox.put(user.email.toLowerCase(), user.toMap());
  }

  UserModel? getUser(String email) {
    final data = _usersBox.get(email.toLowerCase());
    if (data == null) return null;
    return UserModel.fromMap(data as Map);
  }

  List<UserModel> getAllUsers() {
    return _usersBox.values.map((data) => UserModel.fromMap(data as Map)).toList();
  }

  // --- Subjects ---
  Future<void> saveSubject(SubjectModel subject) async {
    await _subjectsBox.put(subject.id, subject.toMap());
  }

  Future<void> deleteSubject(String subjectId) async {
    await _subjectsBox.delete(subjectId);
    
    // Cascade delete lessons and PDFs for this subject
    final lessons = getLessonsForSubject(subjectId);
    for (final lesson in lessons) {
      await deleteLesson(lesson.id);
    }
  }

  List<SubjectModel> getSubjectsForUser(String email) {
    final normalizedEmail = email.toLowerCase();
    return _subjectsBox.values
        .where((data) => (data as Map)['userEmail'].toString().toLowerCase() == normalizedEmail)
        .map((data) => SubjectModel.fromMap(data as Map))
        .toList();
  }

  // --- Lessons ---
  Future<void> saveLesson(LessonModel lesson) async {
    await _lessonsBox.put(lesson.id, lesson.toMap());
  }

  Future<void> deleteLesson(String lessonId) async {
    await _lessonsBox.delete(lessonId);
    await deletePdf(lessonId); // Cascade delete PDF associated with it
  }

  List<LessonModel> getLessonsForSubject(String subjectId) {
    return _lessonsBox.values
        .where((data) => (data as Map)['subjectId'] == subjectId)
        .map((data) => LessonModel.fromMap(data as Map))
        .toList();
  }

  List<LessonModel> getLessonsForUser(String email) {
    final normalizedEmail = email.toLowerCase();
    return _lessonsBox.values
        .where((data) => (data as Map)['userEmail'].toString().toLowerCase() == normalizedEmail)
        .map((data) => LessonModel.fromMap(data as Map))
        .toList();
  }

  // --- PDF Storage ---
  Future<void> savePdf(String lessonId, Uint8List pdfBytes) async {
    await _pdfBox.put(lessonId, pdfBytes);
  }

  Uint8List? getPdf(String lessonId) {
    final data = _pdfBox.get(lessonId);
    if (data == null) return null;
    return data as Uint8List;
  }

  Future<void> deletePdf(String lessonId) async {
    await _pdfBox.delete(lessonId);
  }

  bool hasPdf(String lessonId) {
    return _pdfBox.containsKey(lessonId);
  }
}
