import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'models/teacher_profile.dart';
import 'profile_service.dart';
import 'validators.dart';
import 'widgets/loading_button.dart';

/// Lets a teacher update their name, title, workplace and bio any time
/// after registration — not just at signup.
class EditTeacherProfilePage extends StatefulWidget {
  const EditTeacherProfilePage({super.key});

  @override
  State<EditTeacherProfilePage> createState() => _EditTeacherProfilePageState();
}

class _EditTeacherProfilePageState extends State<EditTeacherProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _profileService = ProfileService();
  final _nameController = TextEditingController();
  final _titleController = TextEditingController();
  final _workplaceController = TextEditingController();
  final _bioController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _titleController.dispose();
    _workplaceController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final profile = await _profileService.fetchMyProfile();
      if (!mounted) return;
      setState(() {
        _nameController.text = profile.fullName;
        _titleController.text = profile.title ?? '';
        _workplaceController.text = profile.workplace ?? '';
        _bioController.text = profile.bio ?? '';
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Could not load your profile. Check your internet connection.';
      });
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await _profileService.updateMyTeacherProfile(
        fullName: _nameController.text.trim(),
        title: _titleController.text.trim(),
        workplace: _workplaceController.text.trim(),
        bio: _bioController.text.trim().isEmpty ? null : _bioController.text.trim(),
      );
      if (!mounted) return;
      _showMessage('Profile updated.');
      Navigator.pop(context);
    } catch (e) {
      _showMessage('Could not save your profile. Try again.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        TextButton(
                          onPressed: () {
                            setState(() => _isLoading = true);
                            _load();
                          },
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Full Name',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: Validators.name,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _titleController,
                          decoration: const InputDecoration(
                            labelText: 'Title / Designation',
                            hintText: 'e.g. Lecturer, Software Engineer',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                          validator: (v) => Validators.requiredField(v, 'title'),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _workplaceController,
                          decoration: const InputDecoration(
                            labelText: 'Workplace / Institution',
                            hintText: 'e.g. University of Dhaka',
                            prefixIcon: Icon(Icons.apartment_outlined),
                          ),
                          validator: (v) => Validators.requiredField(v, 'workplace'),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _bioController,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            labelText: 'Short bio (optional)',
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 24),
                        LoadingButton(label: 'Save Changes', isLoading: _isSaving, onPressed: _save),
                      ],
                    ),
                  ),
                ),
    );
  }
}