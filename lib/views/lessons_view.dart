import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../providers.dart';
import '../models.dart';

class LessonsView extends StatelessWidget {
  final String subjectId;
  const LessonsView({super.key, required this.subjectId});

  void _showAddEditLessonDialog(BuildContext context, {LessonModel? lesson}) {
    final titleController = TextEditingController(text: lesson?.title ?? '');
    final notesController = TextEditingController(text: lesson?.notes ?? '');
    final isEdit = lesson != null;
    
    // PDF upload temp state
    Uint8List? selectedPdfBytes;
    String? selectedPdfName;
    bool isPdfRemoved = false;

    showDialog(
      context: context,
      builder: (context) {
        final studyProvider = Provider.of<StudyProvider>(context, listen: false);
        final hasExistingPdf = isEdit && studyProvider.hasPdf(lesson.id);

        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(isEdit ? 'Edit Lesson' : 'Add Lesson'),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 400,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: titleController,
                        autofocus: true,
                        decoration: InputDecoration(
                          labelText: 'Lesson Title',
                          hintText: 'e.g. Newton\'s First Law, Page 20-30',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: notesController,
                        maxLines: 4,
                        decoration: InputDecoration(
                          labelText: 'Initial Notes / Summary',
                          hintText: 'Write any important notes or learning targets...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      
                      // PDF Attachment Section
                      const Text(
                        'Offline PDF Document',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      
                      if (hasExistingPdf && !isPdfRemoved && selectedPdfBytes == null) ...[
                        // Show existing PDF badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.picture_as_pdf_rounded, color: Colors.redAccent, size: 20),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Linked PDF Document',
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 18),
                                onPressed: () {
                                  setState(() {
                                    isPdfRemoved = true;
                                  });
                                },
                                tooltip: 'Remove PDF',
                              ),
                            ],
                          ),
                        ),
                      ] else if (selectedPdfBytes != null) ...[
                        // Show newly selected PDF badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.green.withOpacity(0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.picture_as_pdf_rounded, color: Colors.green, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  selectedPdfName ?? 'selected.pdf',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  setState(() {
                                    selectedPdfBytes = null;
                                    selectedPdfName = null;
                                  });
                                },
                                tooltip: 'Cancel selection',
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        // No PDF attached button
                        OutlinedButton.icon(
                          onPressed: () async {
                            try {
                              final result = await FilePicker.platform.pickFiles(
                                type: FileType.custom,
                                allowedExtensions: ['pdf'],
                                withData: true,
                              );
                              if (result != null && result.files.single.bytes != null) {
                                setState(() {
                                  selectedPdfBytes = result.files.single.bytes;
                                  selectedPdfName = result.files.single.name;
                                  isPdfRemoved = false;
                                });
                              }
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error picking PDF: $e')),
                              );
                            }
                          },
                          icon: const Icon(Icons.upload_file_rounded, size: 18, color: Colors.redAccent),
                          label: const Text('Upload PDF', style: TextStyle(color: Colors.redAccent)),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: BorderSide(color: Colors.redAccent.withOpacity(0.5)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final title = titleController.text.trim();
                    if (title.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Lesson title cannot be empty')),
                      );
                      return;
                    }

                    if (isEdit) {
                      final updated = lesson.copyWith(
                        title: title,
                        notes: notesController.text.trim(),
                      );
                      await studyProvider.updateLesson(updated);
                      
                      // Handle PDF changes when editing
                      if (isPdfRemoved) {
                        await studyProvider.deletePdf(lesson.id);
                      }
                      if (selectedPdfBytes != null) {
                        await studyProvider.uploadPdf(lesson.id, selectedPdfBytes!);
                      }
                    } else {
                      // Handle creating new lesson
                      final newLessonId = await studyProvider.addLesson(
                        subjectId,
                        title,
                        notesController.text.trim(),
                      );
                      
                      // Save PDF under newly generated lesson ID
                      if (selectedPdfBytes != null && newLessonId.isNotEmpty) {
                        await studyProvider.uploadPdf(newLessonId, selectedPdfBytes!);
                      }
                    }
                    if (context.mounted) {
                      Navigator.of(context).pop();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(isEdit ? 'Save Changes' : 'Create Lesson'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showDeleteConfirmation(BuildContext context, LessonModel lesson) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Delete Lesson?'),
          content: Text(
            'Are you sure you want to delete "${lesson.title}"? '
            'This will permanently delete the lesson and its uploaded PDF. '
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Provider.of<StudyProvider>(context, listen: false).deleteLesson(lesson.id);
                Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final studyProvider = Provider.of<StudyProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Retrieve subject details
    final subject = studyProvider.subjects.firstWhere(
      (s) => s.id == subjectId,
      orElse: () => SubjectModel(
        id: '',
        userEmail: '',
        name: 'Unknown Subject',
        description: '',
        colorValue: Colors.grey.value,
      ),
    );

    final subjectColor = subject.color;
    final lessons = studyProvider.lessons.where((l) => l.subjectId == subjectId).toList();
    final progress = studyProvider.getSubjectProgress(subjectId);
    final completedCount = studyProvider.getCompletedLessonsCountForSubject(subjectId);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top Back Header (Only visible on wide layouts, since MobileLayout has its own AppBar)
            if (MediaQuery.of(context).size.width >= 600)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                      onPressed: () => studyProvider.goBack(),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Back to Subjects',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: isDark ? Colors.blueGrey[400] : Colors.blueGrey[600],
                      ),
                    ),
                  ],
                ),
              ),

            // Subject Workspace Details Header Card
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isDark ? Colors.white.withOpacity(0.06) : Colors.black.withOpacity(0.04),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Subject Color Indicator Block
                        Container(
                          width: 16,
                          height: 48,
                          decoration: BoxDecoration(
                            color: subjectColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                subject.name,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                subject.description.isNotEmpty
                                    ? subject.description
                                    : 'No description provided.',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isDark ? Colors.blueGrey[400] : Colors.blueGrey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => _showAddEditLessonDialog(context),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add Lesson'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: subjectColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    
                    // Subject Progress details
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$completedCount of ${lessons.length} lessons completed',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.blueGrey[300] : Colors.blueGrey[700],
                          ),
                        ),
                        Text(
                          '${(progress * 100).toStringAsFixed(0)}% Done',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: subjectColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        backgroundColor: isDark 
                            ? Colors.white.withOpacity(0.08) 
                            : Colors.black.withOpacity(0.04),
                        valueColor: AlwaysStoppedAnimation(subjectColor),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Lessons List
            Expanded(
              child: lessons.isEmpty
                  ? _buildEmptyState(context, isDark, subjectColor)
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                      itemCount: lessons.length,
                      itemBuilder: (context, index) {
                        final lesson = lessons[index];
                        final hasPdf = studyProvider.hasPdf(lesson.id);

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: _LessonRowCard(
                            lesson: lesson,
                            hasPdf: hasPdf,
                            subjectColor: subjectColor,
                            onToggleComplete: () => studyProvider.toggleLessonCompletion(lesson.id),
                            onEdit: () => _showAddEditLessonDialog(context, lesson: lesson),
                            onDelete: () => _showDeleteConfirmation(context, lesson),
                            onTap: () => studyProvider.navigateToLesson(subjectId, lesson.id),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isDark, Color themeColor) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: themeColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.checklist_rounded,
              size: 56,
              color: themeColor,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'No lessons in this subject yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Map out individual lectures, chapters, or homework topics for this course.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.blueGrey[400] : Colors.blueGrey[600],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => _showAddEditLessonDialog(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add your first Lesson'),
            style: ElevatedButton.styleFrom(
              backgroundColor: themeColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }
}

// --- SUB-WIDGET FOR LESSON ROW CARD ---
class _LessonRowCard extends StatefulWidget {
  final LessonModel lesson;
  final bool hasPdf;
  final Color subjectColor;
  final VoidCallback onToggleComplete;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onTap;

  const _LessonRowCard({
    required this.lesson,
    required this.hasPdf,
    required this.subjectColor,
    required this.onToggleComplete,
    required this.onEdit,
    required this.onDelete,
    required this.onTap,
  });

  @override
  State<_LessonRowCard> createState() => _LessonRowCardState();
}

class _LessonRowCardState extends State<_LessonRowCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCompleted = widget.lesson.isCompleted;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          decoration: BoxDecoration(
            color: isDark 
                ? (isCompleted ? const Color(0xFF131D31) : const Color(0xFF1E293B))
                : (isCompleted ? const Color(0xFFF1F5F9) : Colors.white),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isCompleted
                  ? widget.subjectColor.withOpacity(0.3)
                  : _isHovered
                      ? widget.subjectColor.withOpacity(0.5)
                      : (isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.03)),
              width: 1.5,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              // Large Checkbox for quick completion toggle
              IconButton(
                icon: Icon(
                  isCompleted ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                  color: isCompleted ? widget.subjectColor : (isDark ? Colors.blueGrey[500] : Colors.blueGrey[400]),
                  size: 28,
                ),
                onPressed: widget.onToggleComplete,
                tooltip: isCompleted ? 'Mark incomplete' : 'Mark complete',
              ),
              const SizedBox(width: 12),

              // Title and Description Snippet
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.lesson.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        decoration: isCompleted ? TextDecoration.lineThrough : null,
                        color: isCompleted
                            ? (isDark ? Colors.blueGrey[400] : Colors.blueGrey[500])
                            : (isDark ? Colors.white : const Color(0xFF0F172A)),
                      ),
                    ),
                    if (widget.lesson.notes.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        widget.lesson.notes,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.blueGrey[400] : Colors.blueGrey[500],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Status badges & Actions
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Local PDF Status indicator badge
                  if (widget.hasPdf)
                    Tooltip(
                      message: 'Offline PDF attached',
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.picture_as_pdf_rounded,
                          color: Colors.redAccent,
                          size: 16,
                        ),
                      ),
                    ),

                  // Actions
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: widget.onEdit,
                    tooltip: 'Edit lesson',
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                    onPressed: widget.onDelete,
                    tooltip: 'Delete lesson',
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: isDark ? Colors.blueGrey[500] : Colors.blueGrey[400],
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
