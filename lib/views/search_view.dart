import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers.dart';
import '../models.dart';

class SearchView extends StatefulWidget {
  const SearchView({super.key});

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final studyProvider = Provider.of<StudyProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final matchedSubjects = studyProvider.searchSubjects(_query);
    final matchedLessons = studyProvider.searchLessons(_query);
    final totalResults = matchedSubjects.length + matchedLessons.length;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Text(
                'Search Workspace',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Quickly query subjects, descriptions, lesson titles, or notes.',
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? Colors.blueGrey[400] : Colors.blueGrey[600],
                ),
              ),
              const SizedBox(height: 24),

              // Search Bar input
              TextField(
                controller: _searchController,
                onChanged: (val) {
                  setState(() {
                    _query = val;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Search for "Algebra", "Biology note", "Chapter 1"...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _query = '';
                            });
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.primary,
                      width: 2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Results area
              Expanded(
                child: _query.isEmpty
                    ? _buildSearchInstruction(isDark)
                    : totalResults == 0
                        ? _buildNoResultsState(isDark)
                        : ListView(
                            children: [
                              // 1. Subjects Results
                              if (matchedSubjects.isNotEmpty) ...[
                                Row(
                                  children: [
                                    const Icon(Icons.collections_bookmark_outlined, size: 18),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Subjects (${matchedSubjects.length})',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                ...matchedSubjects.map((subject) {
                                  final lessonCount = studyProvider.getLessonsCountForSubject(subject.id);
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12.0),
                                    child: _SearchSubjectResultCard(
                                      subject: subject,
                                      lessonCount: lessonCount,
                                      onTap: () => studyProvider.navigateToSubject(subject.id),
                                    ),
                                  );
                                }).toList(),
                                const SizedBox(height: 24),
                              ],

                              // 2. Lessons Results
                              if (matchedLessons.isNotEmpty) ...[
                                Row(
                                  children: [
                                    const Icon(Icons.checklist_rounded, size: 18),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Lessons (${matchedLessons.length})',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                ...matchedLessons.map((lesson) {
                                  // Find parent subject color
                                  final parentSubject = studyProvider.subjects.firstWhere(
                                    (s) => s.id == lesson.subjectId,
                                    orElse: () => SubjectModel(
                                      id: '',
                                      userEmail: '',
                                      name: 'Subject',
                                      description: '',
                                      colorValue: Colors.grey.value,
                                    ),
                                  );

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12.0),
                                    child: _SearchLessonResultCard(
                                      lesson: lesson,
                                      subjectName: parentSubject.name,
                                      subjectColor: parentSubject.color,
                                      onTap: () => studyProvider.navigateToLesson(lesson.subjectId, lesson.id),
                                    ),
                                  );
                                }).toList(),
                              ],
                            ],
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchInstruction(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_rounded,
            size: 64,
            color: isDark ? Colors.blueGrey[700] : Colors.blueGrey[300],
          ),
          const SizedBox(height: 16),
          Text(
            'Type above to query your space',
            style: TextStyle(
              fontSize: 16,
              color: isDark ? Colors.blueGrey[400] : Colors.blueGrey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResultsState(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 64,
            color: Colors.redAccent.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          const Text(
            'No matches found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try checking spelling or typing less specific query words.',
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.blueGrey[400] : Colors.blueGrey[600],
            ),
          ),
        ],
      ),
    );
  }
}

// --- SUB-WIDGET FOR SEARCH SUBJECT CARD ---
class _SearchSubjectResultCard extends StatelessWidget {
  final SubjectModel subject;
  final int lessonCount;
  final VoidCallback onTap;

  const _SearchSubjectResultCard({
    required this.subject,
    required this.lessonCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark ? Colors.white.withOpacity(0.06) : Colors.black.withOpacity(0.04),
        ),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Container(
          width: 12,
          height: 36,
          decoration: BoxDecoration(
            color: subject.color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        title: Text(
          subject.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          subject.description.isNotEmpty ? subject.description : 'No description',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$lessonCount lesson${lessonCount == 1 ? '' : 's'}',
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.blueGrey[400] : Colors.blueGrey[600],
              ),
            ),
            const SizedBox(width: 12),
            const Icon(Icons.arrow_forward_ios_rounded, size: 14),
          ],
        ),
      ),
    );
  }
}

// --- SUB-WIDGET FOR SEARCH LESSON CARD ---
class _SearchLessonResultCard extends StatelessWidget {
  final LessonModel lesson;
  final String subjectName;
  final Color subjectColor;
  final VoidCallback onTap;

  const _SearchLessonResultCard({
    required this.lesson,
    required this.subjectName,
    required this.subjectColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark ? Colors.white.withOpacity(0.06) : Colors.black.withOpacity(0.04),
        ),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Checkbox(
          value: lesson.isCompleted,
          activeColor: subjectColor,
          onChanged: null, // Static indicator in search results
        ),
        title: Text(
          lesson.title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            decoration: lesson.isCompleted ? TextDecoration.lineThrough : null,
            color: lesson.isCompleted 
                ? (isDark ? Colors.blueGrey[400] : Colors.blueGrey[500]) 
                : null,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (lesson.notes.isNotEmpty) ...[
              Text(
                lesson.notes,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 4),
            ],
            // Inline pill badge mapping parent subject
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: subjectColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                subjectName,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: subjectColor,
                ),
              ),
            ),
          ],
        ),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
      ),
    );
  }
}
