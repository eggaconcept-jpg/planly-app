import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_strings.dart';

class LegalDocumentPage extends StatelessWidget {
  final bool privacy;
  const LegalDocumentPage({super.key, required this.privacy});

  static const _email = 'adinatoma365@gmail.com';

  static const _privacyRo = '''
POLITICA DE CONFIDENȚIALITATE PLANLY
Versiune de lucru 0.1 – proiect, nu document final.

Operator propus: Toma Adina, persoană fizică, România.
Contact: adinatoma365@gmail.com
Adresa poștală și data intrării în vigoare vor fi completate înainte de lansarea comercială.

1. Ce date pot fi prelucrate
În funcție de funcțiile activate: adresa de e-mail și identificatorul contului; sarcini, calendare, liste și conținutul spațiilor de colaborare; setări și preferințe; jurnale tehnice și de securitate; date despre plăți, dacă acestea vor fi activate; solicitări de suport.
Nu introduceți date sensibile, inclusiv date despre sănătate, decât dacă o funcție dedicată este introdusă și explicată separat.

2. Scopuri și temeiuri
Contul, autentificarea, sincronizarea și colaborarea sunt necesare pentru furnizarea serviciului solicitat (temei propus: executarea contractului, art. 6(1)(b) GDPR). Datele strict necesare securității pot fi prelucrate pe baza interesului legitim, după evaluare (art. 6(1)(f)). Datele financiar-contabile, dacă există plăți, pot fi păstrate pentru obligații legale (art. 6(1)(c)). Marketingul va necesita un temei separat și, unde este cazul, consimțământ opțional.
Temeiurile trebuie validate în raport cu fiecare funcție reală înainte de lansare.

3. Furnizori și transferuri
Aplicația este în curs de integrare cu Supabase. Furnizorii contractuali, rolurile, locațiile de stocare, subcontractanții și transferurile internaționale trebuie verificate și descrise înainte de lansare.

4. Păstrarea datelor
Datele se păstrează doar atât cât este necesar și potrivit obligațiilor legale. Perioadele concrete pentru conturi inactive, conținut, jurnale, suport și evidențe de acceptare trebuie stabilite înainte de lansare.

5. Drepturile utilizatorilor
În condițiile GDPR, puteți solicita acces, rectificare, ștergere, restricționare, portabilitate sau vă puteți opune prelucrărilor bazate pe interes legitim. Consimțământul poate fi retras dacă acesta este temeiul prelucrării. Cereri: adinatoma365@gmail.com. Puteți depune plângere la autoritatea de supraveghere competentă, în România ANSPDCP.

6. Securitate
Sunt necesare controale de acces, politici RLS verificate, protejarea secretelor, copii de siguranță, actualizări și proceduri pentru incidente. Acestea trebuie testate înainte de lansare.

7. Completări obligatorii înainte de publicare
Identitatea juridică și adresa completă a operatorului; inventarul exact al datelor și funcțiilor; furnizorii și transferurile; temeiurile validate; termenele de păstrare; mecanismele reale de export și ștergere; informațiile despre analytics, notificări, cookies/SDK-uri și plăți; revizuirea juridică finală.
''';

  static const _privacyEn = '''
PLANLY PRIVACY POLICY
Working draft 0.1 – not a final legal notice.

Proposed controller: Toma Adina, individual, Romania.
Contact: adinatoma365@gmail.com
Postal address and effective date must be completed before commercial launch.

1. Data that may be processed
Depending on enabled features: account email and identifier; tasks, calendars, lists and shared workspace content; settings and preferences; technical and security logs; payment data if payments are enabled; support requests.
Do not enter sensitive data, including health data, unless a dedicated feature is introduced and separately explained.

2. Purposes and legal bases
Account creation, authentication, synchronization and collaboration are needed to provide the requested service (proposed basis: contract, GDPR Article 6(1)(b)). Data strictly needed for security may rely on legitimate interests after an assessment (Article 6(1)(f)). Financial records, if payments exist, may be retained for legal obligations (Article 6(1)(c)). Marketing will require a separate legal basis and optional consent where required.
These bases must be validated against each live feature before launch.

3. Providers and transfers
The app is being integrated with Supabase. Contracting providers, roles, storage locations, subprocessors and international transfers must be verified and described before launch.

4. Retention
Data will be kept only as long as necessary and required by law. Concrete periods for inactive accounts, content, logs, support and acceptance records must be set before launch.

5. User rights
Subject to GDPR conditions, you may request access, rectification, erasure, restriction, portability or object to processing based on legitimate interests. Consent may be withdrawn where it is the legal basis. Requests: adinatoma365@gmail.com. You may complain to your competent supervisory authority; in Romania, ANSPDCP.

6. Security
Access controls, verified RLS policies, secret management, backups, updates and incident procedures are required and must be tested before launch.

7. Required before publication
Full controller identity and address; exact data and feature inventory; providers and transfers; validated legal bases; retention periods; working export and deletion mechanisms; analytics, notifications, cookies/SDKs and payment disclosures; final legal review.
''';

  static const _termsRo = '''
TERMENI ȘI CONDIȚII PLANLY
Versiune de lucru 0.1 – proiect, nu document final.

Furnizor propus: Toma Adina, persoană fizică, România.
Contact: adinatoma365@gmail.com

1. Acceptare
Prin bifarea expresă a căsuței, utilizatorul acceptă acești Termeni. Politica de confidențialitate este o informare separată, nu un consimțământ general pentru orice prelucrare.

2. Cont
Utilizatorul trebuie să furnizeze un e-mail valid, să păstreze confidențialitatea parolei și să raporteze utilizarea neautorizată.

3. Utilizare permisă
Planly este o aplicație de planificare și colaborare. Nu este permisă utilizarea ilegală, încălcarea drepturilor altora, accesarea neautorizată, perturbarea serviciului sau încărcarea de conținut ilegal ori malițios.

4. Conținut
Utilizatorul își păstrează drepturile asupra conținutului și acordă numai permisiunile tehnice necesare găzduirii, sincronizării și afișării acestuia în Planly.

5. Disponibilitate
Serviciul poate fi actualizat sau temporar indisponibil pentru mentenanță, securitate ori motive tehnice, fără a limita drepturile legale ale consumatorilor.

6. Funcții plătite
Dacă vor fi introduse plăți, prețul total, moneda, perioada, reînnoirea, anularea, rambursările și dreptul de retragere aplicabil vor fi afișate înainte de comandă și reglementate separat. Acest proiect nu stabilește prețuri.

7. Proprietate intelectuală
Denumirea, designul, software-ul și materialele Planly sunt protejate de lege. Termenii nu transferă drepturile de proprietate utilizatorului.

8. Suspendare și încetare
Accesul poate fi suspendat pentru încălcări grave, riscuri de securitate sau obligații legale, cu respectarea proporționalității și a drepturilor utilizatorului. Închiderea contului va fi disponibilă printr-un mecanism dedicat.

9. Răspundere și litigii
Nicio clauză nu limitează drepturile consumatorilor sau răspunderile care nu pot fi excluse prin lege. Legea aplicabilă și soluționarea litigiilor trebuie revizuite pentru distribuția internațională.

10. De completat înainte de lansare
Identitatea juridică și adresa furnizorului; vârsta minimă; reguli pentru colaborare; condiții comerciale, reclamații, anulare și retragere; revizuire juridică finală.
''';

  static const _termsEn = '''
PLANLY TERMS AND CONDITIONS
Working draft 0.1 – not a final legal document.

Proposed provider: Toma Adina, individual, Romania.
Contact: adinatoma365@gmail.com

1. Acceptance
By actively ticking the box, users accept these Terms. The Privacy Policy is a separate transparency notice, not blanket consent to all processing.

2. Account
Users must provide a valid email, keep their password confidential and report unauthorized access.

3. Permitted use
Planly is a planning and collaboration app. Illegal use, infringement of others' rights, unauthorized access, service disruption and illegal or malicious uploads are prohibited.

4. Content
Users retain rights in their content and grant only the technical permissions needed to host, synchronize and display it within Planly.

5. Availability
The service may be updated or temporarily unavailable for maintenance, security or technical reasons, without limiting statutory consumer rights.

6. Paid features
If payments are introduced, total price, currency, billing period, renewal, cancellation, refunds and any applicable withdrawal right will be shown before purchase and covered by separate terms. This draft sets no prices.

7. Intellectual property
The Planly name, design, software and materials are protected by law. These Terms do not transfer ownership to users.

8. Suspension and termination
Access may be suspended for serious breaches, security risks or legal requirements, subject to proportionality and user rights. A dedicated account-closure mechanism must be provided.

9. Liability and disputes
Nothing limits consumer rights or liabilities that cannot legally be excluded. Governing law and dispute terms require review for international distribution.

10. Required before launch
Provider's full legal identity and address; minimum age; collaboration rules; commercial, complaint, cancellation and withdrawal terms; final legal review.
''';

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final ro = locale == 'ro';
    final content = privacy
        ? (ro ? _privacyRo : _privacyEn)
        : (ro ? _termsRo : _termsEn);
    return Scaffold(
      appBar: AppBar(title: Text(s.t(privacy ? 'privacy' : 'terms'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(ro
                ? 'DOCUMENT ÎN LUCRU – NU ESTE VERSIUNEA FINALĂ. Planly nu trebuie lansată comercial pe baza acestui proiect.'
                : 'WORKING DRAFT – NOT THE FINAL VERSION. Planly must not be commercially launched based on this draft.'),
          ),
          const SizedBox(height: 18),
          SelectableText(content, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5)),
          const SizedBox(height: 18),
          TextButton.icon(
            onPressed: () => launchUrl(Uri(scheme: 'mailto', path: _email)),
            icon: const Icon(Icons.email_outlined),
            label: Text(_email),
          ),
        ],
      ),
    );
  }
}
