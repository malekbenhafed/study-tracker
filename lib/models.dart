import 'package:flutter/material.dart';

class UserModel {
  final String email;
  final String username;
  final String passwordHash;
  final DateTime createdAt;

  UserModel({
    required this.email,
    required this.username,
    required this.passwordHash,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'username': username,
      'passwordHash': passwordHash,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory UserModel.fromMap(Map<dynamic, dynamic> map) {
    return UserModel(
      email: map['email'] as String,
      username: map['username'] as String,
      passwordHash: map['passwordHash'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}

class SubjectModel {
  final String id;
  final String userEmail;
  final String name;
  final String description;
  final int colorValue; // ARGB Hex Value

  SubjectModel({
    required this.id,
    required this.userEmail,
    required this.name,
    required this.description,
    required this.colorValue,
  });

  Color get color => Color(colorValue);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userEmail': userEmail,
      'name': name,
      'description': description,
      'colorValue': colorValue,
    };
  }

  factory SubjectModel.fromMap(Map<dynamic, dynamic> map) {
    return SubjectModel(
      id: map['id'] as String,
      userEmail: map['userEmail'] as String,
      name: map['name'] as String,
      description: map['description'] as String? ?? '',
      colorValue: map['colorValue'] as int? ?? Colors.blue.value,
    );
  }

  SubjectModel copyWith({
    String? name,
    String? description,
    int? colorValue,
  }) {
    return SubjectModel(
      id: id,
      userEmail: userEmail,
      name: name ?? this.name,
      description: description ?? this.description,
      colorValue: colorValue ?? this.colorValue,
    );
  }
}

class LessonModel {
  final String id;
  final String subjectId;
  final String userEmail;
  final String title;
  final String notes;
  final bool isCompleted;

  LessonModel({
    required this.id,
    required this.subjectId,
    required this.userEmail,
    required this.title,
    required this.notes,
    required this.isCompleted,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'subjectId': subjectId,
      'userEmail': userEmail,
      'title': title,
      'notes': notes,
      'isCompleted': isCompleted,
    };
  }

  factory LessonModel.fromMap(Map<dynamic, dynamic> map) {
    return LessonModel(
      id: map['id'] as String,
      subjectId: map['subjectId'] as String,
      userEmail: map['userEmail'] as String,
      title: map['title'] as String,
      notes: map['notes'] as String? ?? '',
      isCompleted: map['isCompleted'] as bool? ?? false,
    );
  }

  LessonModel copyWith({
    String? title,
    String? notes,
    bool? isCompleted,
  }) {
    return LessonModel(
      id: id,
      subjectId: subjectId,
      userEmail: userEmail,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}
