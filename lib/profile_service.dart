import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/teacher_profile.dart';

class ProfileService {
  final SupabaseClient _client = Supabase.instance.client;

  /// Public instructor info for [teacherId] — any logged-in user can see
  /// this (the "Anyone can read teacher profiles" RLS policy), since a
  /// student needs to see who's teaching before they buy a course.
  Future<TeacherProfile> fetchTeacherProfile(String teacherId) async {
    final data = await _client
        .from('profiles')
        .select('id, full_name, title, workplace, bio')
        .eq('id', teacherId)
        .single();
    return TeacherProfile.fromMap(data);
  }

  /// The logged-in teacher's own profile, for the edit screen.
  Future<TeacherProfile> fetchMyProfile() async {
    final userId = _client.auth.currentUser!.id;
    return fetchTeacherProfile(userId);
  }

  /// Goes through a security-definer database function rather than a
  /// direct table update, so a teacher can only ever change their own
  /// name/title/workplace/bio — never their role or approval status.
  Future<void> updateMyTeacherProfile({
    required String fullName,
    String? title,
    String? workplace,
    String? bio,
  }) async {
    await _client.rpc('update_my_teacher_profile', params: {
      'p_full_name': fullName,
      'p_title': title,
      'p_workplace': workplace,
      'p_bio': bio,
    });
  }
}