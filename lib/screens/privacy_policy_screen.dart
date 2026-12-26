import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../utils/app_colors.dart';
import '../providers/theme_provider.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.lightGray,
      appBar: AppBar(
        title: const Text(
          'Privacy Policy',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: themeProvider.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('Information We Collect'),
            const SizedBox(height: 8),
            _buildSectionContent(
              'Monivo respects your privacy. Since the app operates completely offline, we do not collect, store, or transmit any of your personal or financial data to any external servers.\n\n'
              'All information you enter stays locally on your device:\n'
              '• Personal Information: Name, phone number, and optional profile details you choose to add\n'
              '• Financial Information: Transactions, budgets, savings goals, and account balances\n'
              '• No data is ever sent to the internet or any third-party servers',
            ),
            const SizedBox(height: 24),

            _buildSectionTitle('Automatic Transaction Alerts'),
            const SizedBox(height: 8),
            _buildSectionContent(
              'If you enable automatic import and grant Android notification access, Monivo examines alerts from your default SMS app, eSewa, and Khalti on your device. For SMS alerts, only supported bank senders and sender channels you add are accepted. OTP, PIN, and password alerts are discarded before transaction parsing. Monivo stores only parsed amount, direction, account, date, inferred category, generated remark, and a duplicate-check ID in private app storage until the transaction is recorded. Notification message text is not saved or uploaded. You can turn automatic import off in Settings; turning it off clears pending alerts.',
            ),
            const SizedBox(height: 24),

            _buildSectionTitle('How We Use Your Information'),
            const SizedBox(height: 8),
            _buildSectionContent(
              'Since all data stays on your device, we use your information only for:\n'
              '• Displaying your financial dashboard and insights\n'
              '• Generating spending reports and analytics\n'
              '• Tracking your budgets and savings goals\n'
              '• Creating PDF statements for your records\n'
              '• Nothing is ever uploaded, shared, or sold',
            ),
            const SizedBox(height: 24),

            _buildSectionTitle('Data Storage and Security'),
            const SizedBox(height: 8),
            _buildSectionContent(
              'Your data is stored locally in app-private storage. Monivo does not use an external transaction database or cloud storage for automatic alerts. Your password is hashed using SHA-256 before storage.',
            ),
            const SizedBox(height: 24),

            _buildSectionTitle('Monivo AI Assistant'),
            const SizedBox(height: 8),
            _buildSectionContent(
              'The AI Assistant feature provides personalized financial insights based on your transaction history.\n'
              '• The assistant analyzes your spending patterns locally\n'
              '• No conversation history is stored or saved\n'
              '• You can enable or disable this feature anytime in Settings\n'
              '• The assistant only provides educational suggestions, not financial advice',
            ),
            const SizedBox(height: 24),

            _buildSectionTitle('Third-Party Services'),
            const SizedBox(height: 8),
            _buildSectionContent(
              'Monivo does not share any of your data with third parties. The app may include links to external websites for informational purposes (e.g., financial tips), but these sites are opened separately and have their own privacy policies.',
            ),
            const SizedBox(height: 24),

            _buildSectionTitle('Your Rights and Choices'),
            const SizedBox(height: 8),
            _buildSectionContent(
              'You have complete control over your data:\n'
              '• Access all your data anytime within the app\n'
              '• Edit or update your information freely\n'
              '• Delete your account and all associated data permanently\n'
              '• Opt out of notifications in Settings\n'
              '• Clear local data while keeping your account',
            ),
            const SizedBox(height: 24),

            _buildSectionTitle('Children\'s Privacy'),
            const SizedBox(height: 8),
            _buildSectionContent(
              'Monivo is not intended for children under 13 years of age. We do not knowingly collect any personal information from children under 13.',
            ),
            const SizedBox(height: 24),

            _buildSectionTitle('Changes to This Policy'),
            const SizedBox(height: 8),
            _buildSectionContent(
              'We may update this Privacy Policy from time to time. Any changes will be reflected by updating the "Last Updated" date below.',
            ),
            const SizedBox(height: 24),

            _buildSectionTitle('Contact Us'),
            const SizedBox(height: 8),
            _buildSectionContent(
              'If you have any questions about this Privacy Policy, please contact us at:\n\n'
              'sanjaynewar007@gmail.com',
            ),
            const SizedBox(height: 30),

            // Last Updated at the bottom
            Center(
              child: Text(
                'Last Updated: April 12, 2026',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textLight,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _buildSectionContent(String content) {
    return Text(
      content,
      style: const TextStyle(
        fontSize: 14,
        color: AppColors.textSecondary,
        height: 1.6,
      ),
    );
  }
}
