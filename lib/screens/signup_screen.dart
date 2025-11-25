import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:unimatesapps/utils/constants.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController studentIdController = TextEditingController();
  final TextEditingController departmentController = TextEditingController();
  final TextEditingController intakeController = TextEditingController();
  final TextEditingController sectionController = TextEditingController();
  final TextEditingController sessionController = TextEditingController();
  late TextEditingController instituteController;

  String? selectedInstitute;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    instituteController = TextEditingController();
  }

  Future<void> signUp(BuildContext context) async {
    String email = emailController.text.trim();
    String password = passwordController.text.trim();
    String name = nameController.text.trim();
    String studentId = studentIdController.text.trim();
    String department = departmentController.text.trim();
    String intake = intakeController.text.trim();
    String section = sectionController.text.trim();
    String session = sessionController.text.trim();
    String institute = selectedInstitute ?? instituteController.text.trim();

    if (email.isEmpty ||
        password.isEmpty ||
        name.isEmpty ||
        studentId.isEmpty ||
        department.isEmpty ||
        intake.isEmpty ||
        section.isEmpty ||
        session.isEmpty ||
        institute.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please fill all fields')));
      return;
    }

    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Password must be at least 6 characters')));
      return;
    }

    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a valid email')));
      return;
    }

    try {
      UserCredential userCredential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      User? user = userCredential.user;

      if (user != null) {
        // Save name to Auth profile
        await user.updateDisplayName(name);

        // Save initial user data to Realtime Database
        DatabaseReference userRef =
            FirebaseDatabase.instance.ref('users/${user.uid}');
        await userRef.set({
          'uid': user.uid,
          'displayName': name,
          'email': email,
          'studentId': studentId,
          'photoUrl': null,
          'department': department,
          'intake': intake,
          'section': section,
          'session': session,
          'instituteName': institute,
        });
      }

      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/dashboard');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sign up failed: ${e.toString()}')));
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    studentIdController.dispose();
    departmentController.dispose();
    intakeController.dispose();
    sectionController.dispose();
    sessionController.dispose();
    instituteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.primaryContainer,
                theme.colorScheme.surface,
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.school, size: 80, color: theme.colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                'Create Your Account',
                style: theme.textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Join your academic community',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: 40),
              // Personal Information Section
              _buildSectionCard(
                context,
                icon: Icons.person,
                title: 'Personal Information',
                children: [
                  _buildTextField(
                    context,
                    nameController,
                    'Full Name',
                    Icons.person,
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    context,
                    emailController,
                    'Email',
                    Icons.email,
                  ),
                  const SizedBox(height: 16),
                  _buildPasswordField(context, passwordController),
                ],
              ),
              const SizedBox(height: 24),
              // Academic Details Section
              _buildSectionCard(
                context,
                icon: Icons.school,
                title: 'Academic Details',
                children: [
                  _buildTextField(
                    context,
                    studentIdController,
                    'Student ID',
                    Icons.badge,
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    context,
                    departmentController,
                    'Department',
                    Icons.business,
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    context,
                    intakeController,
                    'Intake',
                    Icons.calendar_today,
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    context,
                    sectionController,
                    'Section',
                    Icons.group,
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    context,
                    sessionController,
                    'Session',
                    Icons.schedule,
                  ),
                  const SizedBox(height: 16),
                  _buildInstituteAutocomplete(context),
                ],
              ),
              const SizedBox(height: 32),
              _buildSignUpButton(context),
              const SizedBox(height: 16),
              _buildLoginButton(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: theme.colorScheme.primary, size: 28),
              const SizedBox(width: 12),
              Text(
                title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }

  Widget _buildTextField(
    BuildContext context,
    TextEditingController controller,
    String label,
    IconData icon,
  ) {
    final theme = Theme.of(context);
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: theme.colorScheme.onSurfaceVariant),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: theme.colorScheme.primary,
            width: 2,
          ),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }

  Widget _buildPasswordField(
    BuildContext context,
    TextEditingController controller,
  ) {
    final theme = Theme.of(context);
    return TextField(
      controller: controller,
      obscureText: _obscurePassword,
      decoration: InputDecoration(
        labelText: 'Password',
        prefixIcon: Icon(Icons.lock, color: theme.colorScheme.onSurfaceVariant),
        suffixIcon: IconButton(
          icon: Icon(
            _obscurePassword ? Icons.visibility_off : Icons.visibility,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          onPressed: () {
            setState(() {
              _obscurePassword = !_obscurePassword;
            });
          },
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: theme.colorScheme.primary,
            width: 2,
          ),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }

  Widget _buildInstituteAutocomplete(BuildContext context) {
    final theme = Theme.of(context);
    return Autocomplete<String>(
      optionsBuilder: (TextEditingValue textEditingValue) {
        if (textEditingValue.text == '') {
          return const Iterable<String>.empty();
        }
        return bangladeshInstitutes.where((String option) {
          return option
              .toLowerCase()
              .contains(textEditingValue.text.toLowerCase());
        });
      },
      onSelected: (String selection) {
        setState(() {
          selectedInstitute = selection;
          instituteController.text = selection;
        });
      },
      fieldViewBuilder: (BuildContext context,
          TextEditingController textEditingController,
          FocusNode focusNode,
          VoidCallback onFieldSubmitted) {
        instituteController = textEditingController;
        return TextField(
          controller: textEditingController,
          focusNode: focusNode,
          decoration: InputDecoration(
            labelText: 'Institute Name',
            prefixIcon:
                Icon(Icons.school, color: theme.colorScheme.onSurfaceVariant),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: theme.colorScheme.primary,
                width: 2,
              ),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
        );
      },
    );
  }

  Widget _buildSignUpButton(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () => signUp(context),
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.colorScheme.primary,
          foregroundColor: theme.colorScheme.onPrimary,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: const Text(
          'Sign Up',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildLoginButton(BuildContext context) {
    final theme = Theme.of(context);
    return TextButton(
      onPressed: () => Navigator.pop(context),
      child: Text(
        'Already have an account? Login',
        style: TextStyle(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
