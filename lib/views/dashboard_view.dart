import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers.dart';
import '../models.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final studyProvider = Provider.of<StudyProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final username = authProvider.currentUser?.username ?? 'Student';
    final subjects = studyProvider.subjects;
    final totalLessons = studyProvider.lessons.length;
    final completedLessons = studyProvider.lessons.where((l) => l.isCompleted).length;
    final overallProgress = studyProvider.getOverallProgress();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome back, $username! 👋',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "Let's make some progress on your learning goals today.",
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark ? Colors.blueGrey[400] : Colors.blueGrey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Overall Progress Summary Card
              _buildOverallProgressCard(context, overallProgress, completedLessons, totalLessons, subjects.length, isDark),
              const SizedBox(height: 32),

              // Subjects Grid Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Your Subjects',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  if (subjects.isNotEmpty)
                    TextButton(
                      onPressed: () => studyProvider.setTabIndex(1),
                      child: const Text('Manage Subjects'),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Subjects List/Grid
              if (subjects.isEmpty)
                _buildEmptyState(context, isDark)
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount = constraints.maxWidth >= 900
                        ? 3
                        : constraints.maxWidth >= 600
                            ? 2
                            : 1;

                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: subjects.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        mainAxisExtent: 150,
                      ),
                      itemBuilder: (context, index) {
                        final subject = subjects[index];
                        final progress = studyProvider.getSubjectProgress(subject.id);
                        final lessonCount = studyProvider.getLessonsCountForSubject(subject.id);
                        
                        return _SubjectDashboardCard(
                          subject: subject,
                          progress: progress,
                          lessonCount: lessonCount,
                          onTap: () => studyProvider.navigateToSubject(subject.id),
                        );
                      },
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverallProgressCard(
    BuildContext context,
    double progress,
    int completed,
    int total,
    int subjectCount,
    bool isDark,
  ) {
    final primary = Theme.of(context).colorScheme.primary;
    final progressPercentage = (progress * 100).toStringAsFixed(0);

    return Card(
      elevation: 0,
      color: isDark 
          ? const Color(0xFF1E293B) // Slate 800
          : primary.withOpacity(0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isDark 
              ? Colors.white.withOpacity(0.05) 
              : primary.withOpacity(0.1),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Row(
          children: [
            // Custom Progress Ring
            SizedBox(
              height: 100,
              width: 100,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size(100, 100),
                    painter: ProgressRingPainter(
                      progress: progress,
                      backgroundColor: isDark 
                          ? Colors.white.withOpacity(0.08) 
                          : primary.withOpacity(0.1),
                      progressColor: progress == 1.0 ? Colors.green : primary,
                      strokeWidth: 10,
                    ),
                  ),
                  Text(
                    '$progressPercentage%',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 24),

            // Text Statistics
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Overall Progress',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    total == 0
                        ? 'No lessons created yet'
                        : '$completed out of $total lessons completed',
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? Colors.blueGrey[300] : Colors.blueGrey[700],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Enrolled in $subjectCount subject${subjectCount == 1 ? '' : 's'}',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.blueGrey[400] : Colors.blueGrey[500],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isDark) {
    final studyProvider = Provider.of<StudyProvider>(context, listen: false);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          width: 1.5,
          color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.library_books_outlined,
              size: 48,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Your space is empty!',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create your first subject from scratch to get started mapping your study targets.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.blueGrey[400] : Colors.blueGrey[600],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => studyProvider.setTabIndex(1), // Go to subjects view
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add a Subject'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }
}

// --- SUB-WIDGET FOR DUAL-COLORED ROUNDED CORNER PROGRESS CIRCLE ---
class ProgressRingPainter extends CustomPainter {
  final double progress;
  final Color backgroundColor;
  final Color progressColor;
  final double strokeWidth;

  ProgressRingPainter({
    required this.progress,
    required this.backgroundColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Background track
    final bgPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, bgPaint);

    // Progress arc
    if (progress > 0) {
      final progressPaint = Paint()
        ..color = progressColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      // Bound progress between 0.0 and 1.0 just in case
      final clampedProgress = progress.clamp(0.0, 1.0);
      final sweepAngle = 2 * 3.1415926535 * clampedProgress;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -3.1415926535 / 2, // Start from the top
        sweepAngle,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant ProgressRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

// --- SUBJECT CARD FOR DASHBOARD ---
class _SubjectDashboardCard extends StatefulWidget {
  final SubjectModel subject;
  final double progress;
  final int lessonCount;
  final VoidCallback onTap;

  const _SubjectDashboardCard({
    required this.subject,
    required this.progress,
    required this.lessonCount,
    required this.onTap,
  });

  @override
  State<_SubjectDashboardCard> createState() => _SubjectDashboardCardState();
}

class _SubjectDashboardCardState extends State<_SubjectDashboardCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subjectColor = widget.subject.color;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          transform: _isHovered ? (Matrix4.identity()..translate(0, -4, 0)) : Matrix4.identity(),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: _isHovered
                ? [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 12,
                      offset: const Offset(0, 8),
                    )
                  ]
                : [],
            border: Border.all(
              color: _isHovered
                  ? subjectColor.withOpacity(0.5)
                  : (isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05)),
              width: 1.5,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              children: [
                // Top Color Indicator Line
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 6,
                  child: Container(color: subjectColor),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Header: Title & Info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.subject.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.subject.description.isNotEmpty
                                  ? widget.subject.description
                                  : 'No description',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? Colors.blueGrey[400] : Colors.blueGrey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                      // Progress Bar
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${widget.lessonCount} lesson${widget.lessonCount == 1 ? '' : 's'}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark ? Colors.blueGrey[400] : Colors.blueGrey[500],
                                ),
                              ),
                              Text(
                                '${(widget.progress * 100).toStringAsFixed(0)}%',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: subjectColor,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: widget.progress,
                              minHeight: 6,
                              backgroundColor: isDark 
                                  ? Colors.white.withOpacity(0.08) 
                                  : Colors.black.withOpacity(0.04),
                              valueColor: AlwaysStoppedAnimation(subjectColor),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
