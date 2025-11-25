import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import '../models/user_model.dart';

class EditProfileScreen extends StatefulWidget {
  final UserModel user;

  const EditProfileScreen({super.key, required this.user});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _studentIdController;
  late final TextEditingController _departmentController;
  late final TextEditingController _semesterController;
  late final TextEditingController _intakeController;
  late final TextEditingController _sectionController;
  late final TextEditingController _sessionController;
  late final TextEditingController _instituteNameController;

  File? _image;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _studentIdController =
        TextEditingController(text: widget.user.studentId ?? '');
    _departmentController =
        TextEditingController(text: widget.user.department ?? '');
    _semesterController =
        TextEditingController(text: widget.user.semester ?? '');
    _intakeController = TextEditingController(text: widget.user.intake ?? '');
    _sectionController =
        TextEditingController(text: widget.user.section ?? '');
    _sessionController =
        TextEditingController(text: widget.user.session ?? '');
    _instituteNameController =
        TextEditingController(text: widget.user.instituteName ?? '');
  }

  Future<void> _pickImage() async {
    final pickedFile =
        await ImagePicker().pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
      });
    }
  }

  Future<void> _saveProfile() async {
    setState(() {
      _isSaving = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      String? photoUrl = widget.user.photoUrl;

      // Upload new image if one was selected
      if (_image != null) {
        final storageRef = FirebaseStorage.instance
            .ref()
            .child('user_photos')
            .child('${user.uid}.jpg');
        await storageRef.putFile(_image!);
        photoUrl = await storageRef.getDownloadURL();
      }

      // Update Auth display name
      await user.updateDisplayName(_nameController.text.trim());

      // Prepare data for database
      final updatedData = {
        'uid': user.uid,
        'name': _nameController.text.trim(),
        'email': user.email,
        'studentId': _studentIdController.text.trim(),
        'photoUrl': photoUrl,
        'department': _departmentController.text.trim(),
        'semester': _semesterController.text.trim(),
        'intake': _intakeController.text.trim(),
        'section': _sectionController.text.trim(),
        'session': _sessionController.text.trim(),
        'instituteName': _instituteNameController.text.trim(),
      };

      // Update database
      await FirebaseDatabase.instance
          .ref('users/${user.uid}')
          .update(updatedData);

      if (mounted) {
        final updatedUser =
            UserModel.fromJson(updatedData.cast<String, dynamic>());
        Navigator.pop(context, updatedUser);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update profile: ${e.toString()}')),
        );
      }
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _isSaving ? null : _saveProfile,
          ),
        ],
      ),
      body: _isSaving
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _pickImage,
                    child: CircleAvatar(
                      radius: 60,
                      backgroundImage: _image != null
                          ? FileImage(_image!)
                          : (widget.user.photoUrl != null
                              ? NetworkImage(widget.user.photoUrl!)
                              : null) as ImageProvider<Object>?,
                      child: _image == null && widget.user.photoUrl == null
                          ? const Icon(Icons.camera_alt, size: 50)
                          : null,
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Name',
                      border: OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _studentIdController,
                    decoration: const InputDecoration(
                      labelText: 'Student ID',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _departmentController,
                    decoration: const InputDecoration(
                      labelText: 'Department',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _instituteNameController,
                    decoration: const InputDecoration(
                      labelText: 'University/Institute',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _semesterController,
                          decoration: const InputDecoration(
                            labelText: 'Semester',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextField(
                          controller: _intakeController,
                          decoration: const InputDecoration(
                            labelText: 'Intake',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _sectionController,
                          decoration: const InputDecoration(
                            labelText: 'Section',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextField(
                          controller: _sessionController,
                          decoration: const InputDecoration(
                            labelText: 'Session',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}
