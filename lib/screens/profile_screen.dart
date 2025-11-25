import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:image_picker/image_picker.dart';
import '../models/user_model.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _academicExpanded = false;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: const Text('Profile'),
            centerTitle: true,
            actions: [
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () async {
                  if (!mounted) return;

                  final userSnap = await FirebaseDatabase.instance
                      .ref()
                      .child('users')
                      .child(user?.uid ?? '')
                      .get();

                  if (!mounted) return;

                  if (userSnap.exists && user != null) {
                    final userData = UserModel.fromJson(
                      Map<String, dynamic>.from(userSnap.value as Map),
                    );

                    final result = await Navigator.push<UserModel>(
                      context,
                      MaterialPageRoute(
                        builder: (context) => EditProfileScreen(user: userData),
                      ),
                    );

                    if (!mounted) return;

                    if (result != null) {
                      setState(() {
                        // Profile updated, trigger rebuild
                      });
                    }
                  }
                },
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  StreamBuilder(
                    stream: FirebaseDatabase.instance
                        .ref()
                        .child('users')
                        .child(user?.uid ?? '')
                        .onValue,
                    builder: (context, snapshot) {
                      UserModel? userData;
                      if (snapshot.hasData &&
                          snapshot.data!.snapshot.value != null) {
                        userData = UserModel.fromJson(
                          Map<String, dynamic>.from(
                              snapshot.data!.snapshot.value as Map),
                        );
                      }

                      return Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          Hero(
                            tag: 'profile-avatar',
                            child: CircleAvatar(
                              radius: 50,
                              backgroundColor: theme.colorScheme.primary,
                              backgroundImage: userData?.photoUrl != null
                                  ? NetworkImage(userData!.photoUrl!)
                                  : null,
                              child: userData?.photoUrl == null
                                  ? Text(
                                      (userData?.name ?? '').isNotEmpty
                                          ? userData!.name[0].toUpperCase()
                                          : 'U',
                                      style: const TextStyle(
                                        fontSize: 40,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                          GestureDetector(
                            onTap: () async {
                              final ImagePicker picker = ImagePicker();
                              final XFile? image = await picker.pickImage(
                                source: ImageSource.gallery,
                                imageQuality: 80,
                              );

                              if (image != null && mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'Photo selected. Upload feature coming soon!'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: theme.cardColor,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.camera_alt,
                                size: 20,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      StreamBuilder(
                        stream: FirebaseDatabase.instance
                            .ref()
                            .child('users')
                            .child(user?.uid ?? '')
                            .onValue,
                        builder: (context, snapshot) {
                          if (snapshot.hasData &&
                              snapshot.data!.snapshot.value != null) {
                            final userData = UserModel.fromJson(
                              Map<String, dynamic>.from(
                                  snapshot.data!.snapshot.value as Map),
                            );
                            return Text(
                              userData.name,
                              style: theme.textTheme.headlineMedium,
                            );
                          }
                          return Text(
                            user?.displayName ?? 'Student',
                            style: theme.textTheme.headlineMedium,
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      Text(
                        user?.email ?? '',
                        style: theme.textTheme.bodyLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Academic Information - Expandable
                  StreamBuilder(
                    stream: FirebaseDatabase.instance
                        .ref()
                        .child('users')
                        .child(user?.uid ?? '')
                        .onValue,
                    builder: (context, snapshot) {
                      UserModel? userData;
                      if (snapshot.hasData &&
                          snapshot.data!.snapshot.value != null) {
                        userData = UserModel.fromJson(
                          Map<String, dynamic>.from(
                              snapshot.data!.snapshot.value as Map),
                        );
                      }

                      return _buildExpandableSection(
                        context: context,
                        title: 'Academic Information',
                        icon: Icons.school_outlined,
                        isExpanded: _academicExpanded,
                        onExpand: (value) {
                          setState(() => _academicExpanded = value);
                        },
                        children: [
                          _buildInfoRow(
                            context,
                            'Student ID',
                            userData?.studentId ?? 'N/A',
                            Icons.badge_outlined,
                          ),
                          const Divider(height: 16),
                          _buildInfoRow(
                            context,
                            'Department',
                            userData?.department ?? 'N/A',
                            Icons.business_outlined,
                          ),
                          const Divider(height: 16),
                          _buildInfoRow(
                            context,
                            'Intake',
                            userData?.intake ?? 'N/A',
                            Icons.calendar_today_outlined,
                          ),
                          const Divider(height: 16),
                          _buildInfoRow(
                            context,
                            'Section',
                            userData?.section ?? 'N/A',
                            Icons.group_outlined,
                          ),
                          const Divider(height: 16),
                          _buildInfoRow(
                            context,
                            'Session',
                            userData?.session ?? 'N/A',
                            Icons.schedule_outlined,
                          ),
                          const Divider(height: 16),
                          _buildInfoRow(
                            context,
                            'Institute',
                            userData?.instituteName ?? 'N/A',
                            Icons.school_outlined,
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                if (!mounted) return;

                                final userSnap = await FirebaseDatabase.instance
                                    .ref()
                                    .child('users')
                                    .child(user?.uid ?? '')
                                    .get();

                                if (!mounted) return;

                                if (userSnap.exists && user != null) {
                                  final userData = UserModel.fromJson(
                                    Map<String, dynamic>.from(
                                        userSnap.value as Map),
                                  );

                                  final result =
                                      await Navigator.push<UserModel>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          EditProfileScreen(user: userData),
                                    ),
                                  );

                                  if (!mounted) return;

                                  if (result != null) {
                                    setState(() {
                                      // Profile updated
                                    });
                                  }
                                }
                              },
                              icon: const Icon(Icons.edit),
                              label: const Text('Edit Information'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.colorScheme.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // Settings - Normal (Not Expandable)
                  Container(
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.email_outlined),
                          title: const Text('Email Support'),
                          subtitle: const Text('support@example.com'),
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Coming soon!'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                        ),
                        const Divider(),
                        ListTile(
                          leading: const Icon(Icons.chat_outlined),
                          title: const Text('Live Chat'),
                          subtitle: const Text('Chat with support team'),
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Coming soon!'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                        ),
                        const Divider(),
                        ListTile(
                          leading: const Icon(Icons.question_answer_outlined),
                          title: const Text('FAQs'),
                          subtitle: const Text('Frequently asked questions'),
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Coming soon!'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                        ),
                        const Divider(),
                        ListTile(
                          leading: const Icon(Icons.info_outline),
                          title: const Text('About'),
                          subtitle: const Text('App information and version'),
                          onTap: () {
                            Navigator.pushNamed(context, '/about');
                          },
                        ),
                        const Divider(),
                        ListTile(
                          leading:
                              const Icon(Icons.logout, color: Colors.redAccent),
                          title: const Text('Sign Out',
                              style: TextStyle(color: Colors.redAccent)),
                          onTap: () async {
                            await FirebaseAuth.instance.signOut();
                            if (mounted) {
                              Navigator.of(context).pushNamedAndRemoveUntil(
                                  '/login', (Route<dynamic> route) => false);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(
          icon,
          color: theme.colorScheme.primary,
          size: 20,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildExpandableSection({
    required BuildContext context,
    required String title,
    required IconData icon,
    required bool isExpanded,
    required Function(bool) onExpand,
    required List<Widget> children,
  }) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
              onTap: () => onExpand(!isExpanded),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      icon,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 300),
                      child: Icon(
                        Icons.expand_more,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            child: isExpanded
                ? Container(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      children: children,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
