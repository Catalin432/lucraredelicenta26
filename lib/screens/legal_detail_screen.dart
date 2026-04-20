import 'package:flutter/material.dart';
import '../models/legal_section.dart';
import '../theme/app_theme.dart';
import '../widgets/mono_card.dart';

class LegalDetailScreen extends StatelessWidget {
  final String title;
  final List<LegalSection> sections;

  const LegalDetailScreen({
    super.key,
    required this.title,
    required this.sections,
  });

  @override
  Widget build(BuildContext context) {
    final content = _buildContinuousText(sections);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: SelectableText(
          content,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
            height: 1.7,
          ),
        ),
      ),
    );
  }
}

String _buildContinuousText(List<LegalSection> sections) {
  final buffer = StringBuffer();
  for (var i = 0; i < sections.length; i++) {
    final section = sections[i];
    buffer.write('${i + 1}. ${section.heading}\n\n');
    for (var j = 0; j < section.paragraphs.length; j++) {
      buffer.write(section.paragraphs[j]);
      if (j != section.paragraphs.length - 1) {
        buffer.write('\n\n');
      }
    }
    if (i != sections.length - 1) {
      buffer.write('\n\n');
    }
  }
  return buffer.toString();
}

class SupportEmailScreen extends StatelessWidget {
  const SupportEmailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const email = 'support@nutritrack.app';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Support Email',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Need help? Email us and we will reply quickly.',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 14),
            MonoCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: const [
                  Icon(Icons.mail_outline_rounded, color: AppColors.accentBlue),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      email,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Include your name and a short description of the issue.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DeleteAccountScreen extends StatefulWidget {
  final Future<void> Function() onDeleteAccount;

  const DeleteAccountScreen({
    super.key,
    required this.onDeleteAccount,
  });

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  bool _isBusy = false;

  Future<void> _deleteAccount() async {
    if (_isBusy) {
      return;
    }
    setState(() {
      _isBusy = true;
    });
    try {
      await widget.onDeleteAccount();
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Delete Account',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Deleting your account removes your data and history.',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'This action is permanent. You can export your data first.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.accentRose,
                  side: const BorderSide(color: AppColors.accentRose),
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _isBusy ? null : _deleteAccount,
                child: _isBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'Delete account',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
