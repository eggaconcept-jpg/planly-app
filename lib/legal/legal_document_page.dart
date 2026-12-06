import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';

class LegalDocumentPage extends StatelessWidget {
  final bool privacy;
  const LegalDocumentPage({super.key, required this.privacy});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.t(privacy ? 'privacy' : 'terms'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(s.t('legal_draft'), style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 20),
          Text(privacy ? 'Privacy and personal data' : 'Using Planly',
            style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(privacy
            ? 'The final Privacy Policy must identify the data controller, contact details, data categories, purposes, legal bases, recipients and processors, international transfers, retention periods, data subject rights, complaint route, and any profiling or automated decision-making. These details must match the actual app, Supabase configuration, analytics, crash reporting, notifications and payment services.'
            : 'The final Terms and Conditions must identify the contracting business, eligibility and account rules, permitted use, subscription and payment terms (if enabled), cancellation and refunds, intellectual property, service availability, liability limits, suspension, termination, governing law and dispute process.'),
          const SizedBox(height: 20),
          Text('Required before public release',
            style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text('Controller legal name: [TO BE PROVIDED]\nRegistered address: [TO BE PROVIDED]\nRegistration / VAT details: [TO BE PROVIDED]\nPrivacy contact e-mail: [TO BE PROVIDED]\nEffective date and document version: [TO BE SET]'),
        ],
      ),
    );
  }
}
