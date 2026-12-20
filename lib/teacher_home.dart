import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'auth_service.dart';
import 'course_service.dart';
import 'edit_teacher_profile_page.dart';
import 'login_page.dart';
import 'models/course.dart';
import 'create_course_page.dart';
import 'course_detail_page.dart';
import 'payout_service.dart';
import 'payout_settings_page.dart';
import 'teacher_verification_page.dart';
import 'verification_service.dart';

class TeacherHome extends StatefulWidget {
  const TeacherHome({super.key});

  @override
  State<TeacherHome> createState() => _TeacherHomeState();
}

class _TeacherHomeState extends State<TeacherHome> {
  final _courseService = CourseService();
  final _payoutService = PayoutService();
  final _verificationService = VerificationService();
  late Future<List<Course>> _coursesFuture;
  // Starts as true so the red dot doesn't flash before we know.
  bool _hasPayoutNumber = true;
  // Null while loading (or if loading failed). The database still blocks
  // unapproved teachers, so null never lets anyone publish by mistake.
  TeacherVerification? _verification;
  bool _checkingStatus = false;

  @override
  void initState() {
    super.initState();
    _coursesFuture = _courseService.fetchMyCourses();
    _loadPayoutStatus();
    _loadVerification();
  }

  Future<void> _loadPayoutStatus() async {
    try {
      final number = await _payoutService.fetchBkashNumber();
      if (!mounted) return;
      setState(() => _hasPayoutNumber = number != null);
    } catch (_) {
      // Ignore: the dot just stays hidden.
    }
  }

  Future<void> _loadVerification() async {
    if (mounted) setState(() => _checkingStatus = true);
    try {
      final verification = await _verificationService.fetchMine();
      if (!mounted) return;
      setState(() => _verification = verification);
    } catch (_) {
      // Ignore: no banner is shown if the status can't be loaded.
    } finally {
      if (mounted) setState(() => _checkingStatus = false);
    }
  }

  bool get _canCreateCourses => _verification == null || _verification!.isApproved;

  Future<void> _openVerification() async {
    final submitted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TeacherVerificationPage(existing: _verification),
      ),
    );
    if (submitted == true) {
      await _loadVerification();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Application submitted. We will review it soon.')),
      );
    }
  }

  Future<void> _openPayoutSettings() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PayoutSettingsPage()),
    );
    _loadPayoutStatus();
  }

  Future<void> _openEditProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EditTeacherProfilePage()),
    );
  }

  void _refresh() {
    setState(() {
      _coursesFuture = _courseService.fetchMyCourses();
    });
  }

  Future<void> _addCourse() async {
    if (!_canCreateCourses) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your account must be approved before you can create courses.'),
        ),
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreateCoursePage()),
    );
    _refresh();
  }

  Future<void> _deleteCourse(Course course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this course?'),
        content: Text('"${course.title}" and all its videos and materials will be permanently removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _courseService.deleteCourse(course.id);
      _refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to delete course.')),
      );
    }
  }

  Widget _buildVerificationBanner() {
    final verification = _verification;
    if (verification == null || verification.isApproved) {
      return const SizedBox.shrink();
    }

    final Color color;
    final IconData icon;
    final String title;
    final String message;
    final String actionLabel;

    if (verification.isRejected) {
      color = Colors.red;
      icon = Icons.error_outline;
      title = 'Application not approved';
      final reason = (verification.note ?? '').trim();
      message = reason.isEmpty
          ? 'Please update your details and submit again.'
          : 'Reason: $reason';
      actionLabel = 'Update and resubmit';
    } else if (verification.hasSubmitted) {
      color = AppColors.primary;
      icon = Icons.hourglass_top;
      title = 'Application under review';
      message = 'You can create courses as soon as an administrator approves your account.';
      actionLabel = 'Edit answers';
    } else {
      color = AppColors.accent;
      icon = Icons.verified_user_outlined;
      title = 'Verify your account to publish courses';
      message = 'Answer a few quick questions about your teaching background.';
      actionLabel = 'Start verification';
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(message, style: TextStyle(color: AppColors.textMuted, height: 1.35)),
          const SizedBox(height: 6),
          Row(
            children: [
              TextButton(onPressed: _openVerification, child: Text(actionLabel)),
              if (!verification.isRejected && verification.hasSubmitted)
                TextButton(
                  onPressed: _checkingStatus ? null : _loadVerification,
                  child: Text(_checkingStatus ? 'Checking...' : 'Check status'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            tooltip: 'Edit profile',
            icon: const Icon(Icons.badge_outlined),
            onPressed: _openEditProfile,
          ),
          IconButton(
            tooltip: 'Payout settings',
            icon: Badge(
              smallSize: 9,
              isLabelVisible: !_hasPayoutNumber,
              child: const Icon(Icons.account_balance_wallet_outlined),
            ),
            onPressed: _openPayoutSettings,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService().logout();
              if (!context.mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _buildVerificationBanner(),
          Expanded(
            child: FutureBuilder<List<Course>>(
              future: _coursesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Something went wrong: ${snapshot.error}'));
                }
                final courses = snapshot.data ?? [];
                if (courses.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.menu_book_outlined, size: 64, color: AppColors.textMuted),
                          const SizedBox(height: 16),
                          const Text(
                            'No courses yet',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _canCreateCourses
                                ? 'Tap the + button to create your first course'
                                : 'You can create courses once your account is approved',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: courses.length,
                  itemBuilder: (context, index) {
                    final course = courses[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 14),
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      child: InkWell(
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => CourseDetailPage(course: course)),
                          );
                          _refresh();
                        },
                        child: Row(
                          children: [
                            SizedBox(
                              width: 90,
                              height: 90,
                              child: course.thumbnailUrl != null
                                  ? Image.network(course.thumbnailUrl!, fit: BoxFit.cover)
                                  : Container(
                                      color: AppColors.border,
                                      child: const Icon(Icons.image_outlined),
                                    ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      course.title,
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      course.description,
                                      style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '৳${course.price.toStringAsFixed(0)}',
                                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () => _deleteCourse(course),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCourse,
        backgroundColor: _canCreateCourses ? null : AppColors.border,
        foregroundColor: _canCreateCourses ? null : AppColors.textMuted,
        icon: const Icon(Icons.add),
        label: const Text('Add Course'),
      ),
    );
  }
}