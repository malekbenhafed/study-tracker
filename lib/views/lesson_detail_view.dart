import 'dart:html' as html;
import 'dart:ui_web' as ui_web;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../providers.dart';
import '../models.dart';

class LessonDetailView extends StatefulWidget {
  final String lessonId;
  const LessonDetailView({super.key, required this.lessonId});

  @override
  State<LessonDetailView> createState() => _LessonDetailViewState();
}

class _LessonDetailViewState extends State<LessonDetailView> with SingleTickerProviderStateMixin {
  late TextEditingController _notesController;
  late TextEditingController _titleController;
  
  bool _isEditingTitle = false;
  bool _hasUnsavedNotes = false;
  TabController? _tabController; // Used only on Mobile layout

  @override
  void initState() {
    super.initState();
    final studyProvider = Provider.of<StudyProvider>(context, listen: false);
    final lesson = studyProvider.lessons.firstWhere((l) => l.id == widget.lessonId);
    
    _notesController = TextEditingController(text: lesson.notes);
    _titleController = TextEditingController(text: lesson.title);
  }

  @override
  void dispose() {
    _notesController.dispose();
    _titleController.dispose();
    _tabController?.dispose();
    super.dispose();
  }

  Future<void> _saveNotes() async {
    final studyProvider = Provider.of<StudyProvider>(context, listen: false);
    final lesson = studyProvider.lessons.firstWhere((l) => l.id == widget.lessonId);
    final updated = lesson.copyWith(
      notes: _notesController.text,
    );
    await studyProvider.updateLesson(updated);
    if (mounted) {
      setState(() {
        _hasUnsavedNotes = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notes saved successfully'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  Future<void> _saveTitle() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    final studyProvider = Provider.of<StudyProvider>(context, listen: false);
    final lesson = studyProvider.lessons.firstWhere((l) => l.id == widget.lessonId);
    final updated = lesson.copyWith(title: title);
    
    await studyProvider.updateLesson(updated);
    setState(() {
      _isEditingTitle = false;
    });
  }

  Future<void> _pickAndUploadPdf() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true, // Necessary on Web to retrieve file bytes
      );

      if (result != null && result.files.single.bytes != null) {
        final bytes = result.files.single.bytes!;
        final studyProvider = Provider.of<StudyProvider>(context, listen: false);
        
        await studyProvider.uploadPdf(widget.lessonId, bytes);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('PDF uploaded successfully')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error selecting PDF: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final studyProvider = Provider.of<StudyProvider>(context);
    
    // Safety check in case lesson got deleted
    final lessonIndex = studyProvider.lessons.indexWhere((l) => l.id == widget.lessonId);
    if (lessonIndex == -1) {
      return const Scaffold(
        body: Center(child: Text('Lesson not found or deleted.')),
      );
    }
    
    final lesson = studyProvider.lessons[lessonIndex];
    final hasPdf = studyProvider.hasPdf(widget.lessonId);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Retrieve subject color
    final subject = studyProvider.subjects.firstWhere(
      (s) => s.id == lesson.subjectId,
      orElse: () => SubjectModel(
        id: '',
        userEmail: '',
        name: '',
        description: '',
        colorValue: Colors.grey.value,
      ),
    );
    final themeColor = subject.color;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 750;
            
            if (isMobile) {
              // Initialize TabController for mobile split screens
              _tabController ??= TabController(length: 2, vsync: this);
              return _buildMobileLayout(lesson, hasPdf, themeColor, isDark);
            } else {
              _tabController = null; // Reset if switching layout sizes
              return _buildDesktopLayout(lesson, hasPdf, themeColor, isDark);
            }
          },
        ),
      ),
    );
  }

  // --- DESKTOP SPLIT VIEW (Notes on Left, PDF on Right) ---
  Widget _buildDesktopLayout(LessonModel lesson, bool hasPdf, Color themeColor, bool isDark) {
    final studyProvider = Provider.of<StudyProvider>(context, listen: false);
    
    return Column(
      children: [
        // Wide Screen Custom Back Toolbar
        if (MediaQuery.of(context).size.width >= 600)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                  onPressed: () {
                    // Auto-save on exit if modifications made
                    if (_hasUnsavedNotes) {
                      _saveNotes();
                    }
                    studyProvider.goBack();
                  },
                ),
                const SizedBox(width: 8),
                Text(
                  'Back to Lessons',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.blueGrey[400] : Colors.blueGrey[600],
                  ),
                ),
              ],
            ),
          ),

        // Lesson Title & Completion Header Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
          child: Row(
            children: [
              // Checkbox status
              IconButton(
                icon: Icon(
                  lesson.isCompleted ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                  color: lesson.isCompleted ? themeColor : (isDark ? Colors.blueGrey[500] : Colors.blueGrey[400]),
                  size: 32,
                ),
                onPressed: () => studyProvider.toggleLessonCompletion(lesson.id),
              ),
              const SizedBox(width: 12),
              
              // Title text/editing
              Expanded(
                child: _isEditingTitle
                    ? Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _titleController,
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                              decoration: const InputDecoration(
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(vertical: 8),
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.check_circle_outline_rounded, color: Colors.green),
                            onPressed: _saveTitle,
                          ),
                          IconButton(
                            icon: const Icon(Icons.cancel_outlined, color: Colors.redAccent),
                            onPressed: () {
                              setState(() {
                                _titleController.text = lesson.title;
                                _isEditingTitle = false;
                              });
                            },
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Text(
                            lesson.title,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            visualDensity: VisualDensity.compact,
                            onPressed: () => setState(() => _isEditingTitle = true),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),

        const Divider(indent: 24, endIndent: 24),

        // Split Content Pane
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // LEFT SIDE: Note Workspace
                Expanded(
                  flex: 5,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.notes_rounded, size: 20),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Lesson Notes',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              if (_hasUnsavedNotes)
                                Text(
                                  'Unsaved changes',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.amber[700],
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ElevatedButton.icon(
                                onPressed: _saveNotes,
                                icon: const Icon(Icons.save_rounded, size: 16),
                                label: const Text('Save'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: themeColor,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Expanded(
                            child: TextField(
                              controller: _notesController,
                              maxLines: null,
                              expands: true,
                              textAlignVertical: TextAlignVertical.top,
                              style: const TextStyle(fontSize: 15, height: 1.5),
                              onChanged: (value) {
                                if (!_hasUnsavedNotes) {
                                  setState(() {
                                    _hasUnsavedNotes = true;
                                  });
                                }
                              },
                              decoration: InputDecoration(
                                hintText: 'Start writing your notes here... support copy-paste, drafts.',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: themeColor, width: 1.5),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 24),

                // RIGHT SIDE: PDF Workspace
                Expanded(
                  flex: 6,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // PDF Title/Toolbar
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.picture_as_pdf_rounded, color: Colors.redAccent, size: 20),
                                  SizedBox(width: 10),
                                  Text(
                                    'Reference PDF',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              if (hasPdf)
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.upload_file_rounded, size: 20),
                                      onPressed: _pickAndUploadPdf,
                                      tooltip: 'Re-upload PDF',
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                                      onPressed: () {
                                        studyProvider.deletePdf(widget.lessonId);
                                      },
                                      tooltip: 'Remove PDF',
                                    ),
                                  ],
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // PDF Viewer Content
                          Expanded(
                            child: hasPdf
                                ? _PdfViewerFrame(lessonId: widget.lessonId, pdfBytes: studyProvider.getPdfBytes(widget.lessonId)!)
                                : _buildPdfUploadPlaceholder(themeColor, isDark),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- MOBILE TABBED VIEW (Notes Tab + PDF Tab) ---
  Widget _buildMobileLayout(LessonModel lesson, bool hasPdf, Color themeColor, bool isDark) {
    final studyProvider = Provider.of<StudyProvider>(context, listen: false);

    return Column(
      children: [
        // Tab Headers
        TabBar(
          controller: _tabController,
          labelColor: themeColor,
          unselectedLabelColor: isDark ? Colors.blueGrey[400] : Colors.blueGrey[600],
          indicatorColor: themeColor,
          tabs: const [
            Tab(icon: Icon(Icons.notes_rounded), text: 'Notes'),
            Tab(icon: Icon(Icons.picture_as_pdf_rounded), text: 'PDF'),
          ],
        ),

        // Tab Views
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              // Tab 1: Notes
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            lesson.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ),
                        if (_hasUnsavedNotes)
                          Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: Icon(Icons.warning_amber_rounded, color: Colors.amber[700], size: 18),
                          ),
                        ElevatedButton.icon(
                          onPressed: _saveNotes,
                          icon: const Icon(Icons.save_rounded, size: 14),
                          label: const Text('Save'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: themeColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: TextField(
                        controller: _notesController,
                        maxLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        style: const TextStyle(fontSize: 14, height: 1.4),
                        onChanged: (value) {
                          if (!_hasUnsavedNotes) {
                            setState(() {
                              _hasUnsavedNotes = true;
                            });
                          }
                        },
                        decoration: InputDecoration(
                          hintText: 'Start writing notes...',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Tab 2: PDF
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Document Viewer',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        if (hasPdf)
                          Row(
                            children: [
                              TextButton.icon(
                                onPressed: _pickAndUploadPdf,
                                icon: const Icon(Icons.upload_file_rounded, size: 16),
                                label: const Text('Replace'),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                                onPressed: () {
                                  studyProvider.deletePdf(widget.lessonId);
                                },
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: hasPdf
                          ? _PdfViewerFrame(lessonId: widget.lessonId, pdfBytes: studyProvider.getPdfBytes(widget.lessonId)!)
                          : _buildPdfUploadPlaceholder(themeColor, isDark),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --- PDF UPLOAD CARD PLACEHOLDER ---
  Widget _buildPdfUploadPlaceholder(Color themeColor, bool isDark) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131D31).withOpacity(0.3) : themeColor.withOpacity(0.02),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: themeColor.withOpacity(0.2),
          style: BorderStyle.solid,
          width: 1.5,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.redAccent.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.upload_file_rounded,
              size: 40,
              color: Colors.redAccent,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No PDF Document Linked',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Text(
              'Upload reference slide decks, research papers, or study PDFs to view them offline alongside your notes.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.blueGrey[400] : Colors.blueGrey[600],
              ),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _pickAndUploadPdf,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Upload PDF'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }
}

// --- PDF WEB VIEW COMPONENT (IFrame Native Viewer) ---
class _PdfViewerFrame extends StatefulWidget {
  final String lessonId;
  final Uint8List pdfBytes;

  const _PdfViewerFrame({
    required this.lessonId,
    required this.pdfBytes,
  });

  @override
  State<_PdfViewerFrame> createState() => _PdfViewerFrameState();
}

class _PdfViewerFrameState extends State<_PdfViewerFrame> {
  late String _viewType;
  html.Blob? _blob;
  String? _blobUrl;

  @override
  void initState() {
    super.initState();
    _registerFrame();
  }

  @override
  void didUpdateWidget(covariant _PdfViewerFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If PDF bytes changed, re-register blob URL
    if (oldWidget.pdfBytes != widget.pdfBytes) {
      _revokeBlobUrl();
      _registerFrame();
    }
  }

  @override
  void dispose() {
    _revokeBlobUrl();
    super.dispose();
  }

  void _revokeBlobUrl() {
    if (_blobUrl != null) {
      html.Url.revokeObjectUrl(_blobUrl!);
    }
  }

  void _registerFrame() {
    // Generate viewType keyed by lesson and unique byte values to prevent duplication
    _viewType = 'pdf-viewer-${widget.lessonId}-${widget.pdfBytes.length}-${widget.pdfBytes.hashCode}';

    // Create a local blob URL
    _blob = html.Blob([widget.pdfBytes], 'application/pdf');
    _blobUrl = html.Url.createObjectUrlFromBlob(_blob!);

    // Register factory to bind IFrame with local Blob URL
    try {
      ui_web.platformViewRegistry.registerViewFactory(
        _viewType,
        (int viewId) {
          final iframe = html.IFrameElement()
            ..src = _blobUrl
            ..style.border = 'none'
            ..style.width = '100%'
            ..style.height = '100%';
          return iframe;
        },
      );
    } catch (_) {
      // Ignore: platformViewRegistry throws if the view factory is already registered.
      // Since our viewType is unique, this is mostly a safety fallback.
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: HtmlElementView(viewType: _viewType),
    );
  }
}
