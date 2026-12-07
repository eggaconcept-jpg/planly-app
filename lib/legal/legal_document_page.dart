import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';

class LegalDocumentPage extends StatelessWidget {
  final bool privacy;
  const LegalDocumentPage({super.key, required this.privacy});

  static const _email = 'adinatoma365@gmail.com';

  static const _privacyRo = '''
POLITICA DE CONFIDENȚIALITATE WORKLIO
Versiunea 0.3 – proiect de informare; verificați elementele marcate înainte de publicare.

1. Operator și contact
Operatorul este o persoană fizică. Numele legal complet și adresa geografică de contact trebuie completate înainte de distribuția publică. Contact confidențialitate: $_email. Data intrării în vigoare: de completat.

2. Aplicația și datele locale
Worklio este o aplicație gratuită de planificare și colaborare. Funcțiile de bază nu necesită cont sau adresă de e-mail. În baza de date locală pot fi păstrate proiecte, sarcini, descrieri, date, categorii, priorități, recurențe, numele afișate ale participanților și informații despre crearea/finalizarea sarcinilor, precum și setări.

3. Partajarea întregului spațiu de lucru și Cloudflare
La partajare, aplicația folosește un link/cod de invitație și o conexiune WebSocket securizată prin TLS (WSS) la infrastructura Cloudflare Workers/Durable Objects. La activarea partajării spațiului de lucru, aplicația transmite prin relay instantanee ale sarcinilor personale și ale tuturor proiectelor, inclusiv denumiri, date, categorii, priorități, recurențe și stări de finalizare. Modificările și ștergerile ulterioare se sincronizează între dispozitivele conectate. Oricine deține linkul poate vizualiza, adăuga, modifica și șterge întregul conținut partajat. Relay-ul procesează mesajele pentru a le retransmite participanților. Această versiune NU folosește transport WebRTC în codul verificat și nu trebuie descrisă ca fiind criptată end-to-end. TLS protejează transportul, dar nu garantează că furnizorul infrastructurii nu poate accesa mesajele în timpul procesării.
Cloudflare poate prelucra IP, identificatori/coduri de cameră, momente de conectare și metadate tehnice. Retenția și logurile exacte trebuie verificate în configurația Worker/Durable Objects și în contul Cloudflare înainte de publicare.

4. Publicitate
Codul include Google Mobile Ads SDK și un banner publicitar pe Android. Google și partenerii săi pot prelucra identificatori publicitari/de aplicație, IP, informații despre dispozitiv, date de diagnosticare și interacțiuni cu reclamele, în funcție de configurare și opțiunile de confidențialitate. Nu presupuneți că reclamele sunt nepersonalizate fără verificarea setărilor.
Înainte de distribuția în SEE/UE trebuie configurat și testat mesajul Google UMP pentru consimțământul publicitar în contul AdMob (integrarea UMP este inclusă în cod), inclusiv gestionarea preferințelor acolo unde este necesar. Acceptarea Termenilor nu este consimțământ pentru publicitate personalizată.

5. Notificări și plăți
Mementourile sunt programate local pe dispozitiv. Versiunea descrisă este gratuită, nu solicită cont și nu include abonamente sau procesare de plăți.

6. Scopuri și temeiuri
Datele locale sunt folosite pentru funcțiile solicitate. Actualizările proiectelor sunt transmise pentru funcția de colaborare. Datele tehnice pot fi prelucrate pentru securitate și prevenirea abuzului. Temeiurile GDPR exacte (executarea serviciului și, după caz, interesul legitim) trebuie validate pentru fiecare flux. Pentru publicitate, temeiul și consimțământul depind de SDK și de tipul reclamelor; nu activați personalizarea în SEE înainte de implementarea mecanismului legal.

7. Păstrare și ștergere
Datele locale rămân pe dispozitiv până când utilizatorul șterge proiectul/datele aplicației sau dezinstalează aplicația. Alți participanți pot avea copii proprii; ștergerea de pe un dispozitiv nu șterge automat copiile celorlalți. Nu există un cont central Worklio prin care operatorul să șteargă de la distanță toate copiile. Durata păstrării mesajelor și jurnalelor Cloudflare trebuie confirmată tehnic înainte de publicare.

8. Furnizori și transferuri
Furnizorii relevanți din codul verificat sunt Cloudflare (relay) și Google Mobile Ads (reclame Android). Trebuie verificate contractele, rolurile GDPR, subcontractanții, locațiile de prelucrare și garanțiile pentru eventuale transferuri în afara SEE. Actualizați această listă dacă se adaugă SDK-uri.

9. Drepturile persoanelor
În condițiile GDPR, puteți solicita acces, rectificare, ștergere, restricționare, portabilitate sau vă puteți opune prelucrărilor bazate pe interes legitim. Cereri: $_email. Pentru datele locale, ștergeți datele de pe propriul dispozitiv. Copiile altor participanți trebuie șterse de aceștia; operatorul nu le poate elimina automat. Puteți depune plângere la ANSPDCP (www.dataprotection.ro) sau la autoritatea competentă.

10. Linkuri și date sensibile
Linkul de invitație funcționează ca o cheie de acces. Distribuiți-l numai persoanelor autorizate. Nu introduceți parole, informații financiare sau categorii speciale de date (de exemplu date privind sănătatea, religia sau opiniile politice).

11. Elemente obligatorii înainte de publicare
Adăugați adresa geografică și data; verificați Worker-ul, logurile și retenția Cloudflare; configurați și testați mesajul Google UMP în AdMob; verificați declarațiile Google Play; stabiliți vârsta minimă și procedura de răspuns la cereri/incidente; obțineți revizuire juridică.
''';

  static const _privacyEn = '''
WORKLIO PRIVACY POLICY
Version 0.3 – transparency draft; verify the marked items before publication.

1. Controller and contact
Controller: Toma Adina, an individual. The geographic contact address must be completed before public distribution. Privacy contact: $_email. Effective date: to be completed.

2. App and local data
Worklio is a free planning and collaboration app. Core features do not require an account or email address. The local database may store projects, tasks, descriptions, dates, categories, priorities, recurrence settings, participant display names, task creator/completion attribution and settings.

3. Whole-workspace sharing and Cloudflare
When sharing, the app uses an invitation link/code and a TLS-protected WebSocket connection (WSS) to Cloudflare Workers/Durable Objects. When whole-workspace sharing is enabled, the app sends snapshots of personal tasks and all projects through the relay, including names, dates, categories, priorities, recurrence settings and completion states. Subsequent edits and deletions synchronize between connected devices. Anyone holding the invitation link can view, add, edit and delete all shared content. The relay processes messages to forward them to participants. The verified app code does NOT use WebRTC transport and must not be described as end-to-end encrypted. TLS protects transport but does not guarantee that the infrastructure provider cannot access messages while processing them.
Cloudflare may process IP addresses, room/invitation identifiers, connection timestamps and technical metadata. Exact retention and logs must be checked in the deployed Worker/Durable Objects and Cloudflare account before publication.

4. Advertising
The code includes Google Mobile Ads SDK and an Android banner ad. Depending on configuration and privacy choices, Google and its partners may process advertising/app identifiers, IP address, device information, diagnostics and ad interactions. Do not describe ads as non-personalized without verifying the settings.
Before distribution in the EEA/EU, implement and test Google UMP ad consent, including preference management where required. Accepting the Terms is not consent to personalized advertising.

5. Notifications and payments
Reminders are scheduled locally on the device. The described version is free, requires no account and has no subscriptions or payment processing.

6. Purposes and legal bases
Local data supports requested app features. Project updates are transmitted to provide collaboration. Technical data may be processed for security and abuse prevention. Exact GDPR legal bases (performance of the service and, where appropriate, legitimate interests) must be validated for each flow. For advertising, the legal basis and consent depend on the SDK and ad type; do not enable personalization in the EEA before the required mechanism is implemented.

7. Retention and deletion
Local data remains on the device until the user deletes the project/app data or uninstalls the app. Other participants may hold their own copies; deletion on one device does not automatically delete copies held by others. There is no central Worklio account through which the controller can remotely erase every copy. Cloudflare message and log retention must be technically confirmed before publication.

8. Providers and transfers
Providers visible in the reviewed code are Cloudflare (relay) and Google Mobile Ads (Android ads). Contracts, GDPR roles, subprocessors, processing locations and safeguards for transfers outside the EEA must be checked. Update this list if additional SDKs are introduced.

9. Data subject rights
Subject to GDPR conditions, you may request access, rectification, erasure, restriction, portability or object to processing based on legitimate interests. Requests: $_email. For local data, delete it from your own device. Other participants must delete their own copies; the controller cannot automatically erase them. You may complain to ANSPDCP (www.dataprotection.ro) or your competent authority.

10. Invitation links and sensitive data
An invitation link acts as an access key. Share it only with authorized people. Do not enter passwords, financial information or special-category data (such as health, religious or political information).

11. Required before publication
Add the geographic address and effective date; verify the Worker, Cloudflare logs and retention; configure and test the Google UMP message in AdMob; review Google Play disclosures; set a minimum age and request/incident procedures; obtain legal review.
''';

  static const _termsRo = '''
TERMENI ȘI CONDIȚII WORKLIO
Versiunea 0.3 – proiect pentru verificare juridică.

Furnizor: Toma Adina, persoană fizică; adresa geografică trebuie completată înainte de distribuția publică.
Contact: $_email

1. Acceptare
Prin bifarea activă a căsuței, confirmați că ați citit și acceptați acești Termeni. Politica de confidențialitate este o informare separată. Acceptarea Termenilor nu reprezintă consimțământ pentru publicitate personalizată sau alte prelucrări opționale.

2. Serviciul
Worklio este o aplicație gratuită de planificare și colaborare. Nu este necesar cont sau e-mail pentru funcțiile de bază. Versiunea descrisă nu include abonamente sau plăți și poate afișa reclame banner pe Android.

3. Proiecte și colaborare
Proiectele și sarcinile sunt păstrate local. Pentru colaborare, aplicația transmite actualizări printr-o conexiune WebSocket securizată (WSS) către relay-ul Cloudflare, care le retransmite participanților. Nu promitem conexiune peer-to-peer sau criptare end-to-end. Funcția depinde de internet și de disponibilitatea relay-ului; pot apărea întârzieri sau întreruperi.
Linkul/codul de invitație este o cheie de acces. Distribuiți-l numai persoanelor autorizate. Fiecare dispozitiv poate păstra propria copie; ștergerea de pe un dispozitiv nu șterge automat copiile celorlalți. Nu există backup central Worklio în versiunea descrisă.

4. Utilizare permisă
Nu folosiți aplicația în scopuri ilegale, pentru hărțuire, acces neautorizat, malware sau perturbarea serviciului. Nu încărcați conținut pentru care nu aveți drepturi și evitați parolele, datele financiare sau datele sensibile.

5. Conținut
Utilizatorii păstrează drepturile asupra conținutului. Prin activarea partajării spațiului de lucru, autorizați transmiterea tehnică a sarcinilor și proiectelor către persoanele care dețin linkul și prin relay, în măsura necesară colaborării. Linkul acordă drepturi complete de vizualizare, adăugare, modificare și ștergere. Sunteți responsabili să aveți dreptul de a partaja datele introduse.

6. Publicitate
Versiunea Android poate afișa reclame prin Google Mobile Ads. Personalizarea reclamelor depinde de setările și opțiunile de confidențialitate aplicabile. Consimțământul necesar pentru publicitate personalizată este separat de acceptarea acestor Termeni.

7. Disponibilitate și copii de siguranță
Nu garantăm disponibilitate neîntreruptă sau păstrarea permanentă a datelor. Păstrați copii pentru informațiile importante. Nimic din acești Termeni nu limitează drepturile obligatorii ale consumatorilor.

8. Proprietate intelectuală
Denumirea Worklio, software-ul și materialele aplicației sunt protejate de lege. Utilizatorul primește un drept limitat de utilizare legitimă, fără transferul drepturilor de proprietate intelectuală.

9. Încetarea utilizării
Puteți înceta utilizarea prin ștergerea aplicației și a datelor locale. Copiile altor participanți pot rămâne pe dispozitivele lor. Furnizorul poate lua măsuri proporționale împotriva utilizării ilegale sau abuzive, cu respectarea drepturilor legale.

10. Contact și reclamații
Contact: $_email. Identitatea legală completă și adresa geografică ale furnizorului trebuie afișate înainte de distribuția publică. Drepturile obligatorii ale consumatorilor rămân neafectate.

11. Înainte de publicare
Completați numele legal complet, adresa geografică, data și vârsta minimă; verificați relay-ul și furnizorii; implementați consimțământul Google UMP; actualizați declarațiile Google Play; obțineți revizuire juridică.
''';

  static const _termsEn = '''
WORKLIO TERMS AND CONDITIONS
Version 0.3 – legal review draft.

Provider: Toma Adina, an individual; the geographic address must be completed before public distribution.
Contact: $_email

1. Acceptance
By actively ticking the box, you confirm that you have read and accept these Terms. The Privacy Policy is a separate transparency notice. Acceptance of these Terms is not consent to personalized advertising or other optional processing.

2. Service
Worklio is a free planning and collaboration app. No account or email is required for core features. The described version has no subscriptions or payments and may display banner ads on Android.

3. Projects and collaboration
Projects and tasks are stored locally. For collaboration, the app sends updates through a TLS-protected WebSocket connection (WSS) to Cloudflare relay infrastructure, which forwards them to participants. We do not promise peer-to-peer connections or end-to-end encryption. The feature depends on internet access and relay availability; delays or interruptions may occur.
The invitation link/code is an access key. Share it only with authorized people. Each device may keep its own copy; deleting data on one device does not automatically delete other participants' copies. The described version has no central Worklio backup.

4. Acceptable use
Do not use the app unlawfully, for harassment, unauthorized access, malware or service disruption. Do not upload content you have no right to share and avoid passwords, financial details or sensitive data.

5. User content
Users retain rights in their content. By enabling whole-workspace sharing, you authorize technical transmission of tasks and projects to people holding the invitation link and through the relay as needed for collaboration. The link grants full view, add, edit and delete permissions. You are responsible for having the right to share the information you enter.

6. Advertising
The Android version may display ads through Google Mobile Ads. Ad personalization depends on applicable settings and privacy choices. Any required consent to personalized advertising is separate from acceptance of these Terms.

7. Availability and backups
We do not guarantee uninterrupted availability or permanent data preservation. Keep your own copies of important information. Nothing in these Terms limits mandatory consumer rights.

8. Intellectual property
The Worklio name, software and app materials are protected by law. Users receive a limited right of legitimate use; no intellectual property ownership is transferred.

9. Ending use
You may stop using the app by uninstalling it and deleting local data. Other participants' copies may remain on their devices. The provider may take proportionate action against illegal or abusive use while respecting statutory rights.

10. Contact and complaints
Contact: $_email. The provider's full legal identity and geographic address must be displayed before public distribution. Mandatory consumer rights remain unaffected.

11. Before publication
Complete the full legal name, geographic address, effective date and minimum age; verify relay and providers; configure and test the Google UMP message in AdMob; update Google Play disclosures; obtain legal review.
''';

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final ro = Localizations.localeOf(context).languageCode == 'ro';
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
                ? 'DOCUMENT ÎN CURS DE COMPLETARE: adresa operatorului, mesajul Google UMP din AdMob și detaliile furnizorilor trebuie verificate înainte de publicare.'
                : 'DRAFT NOTICE: controller address, AdMob Google UMP message and provider details must be verified before publication.'),
          ),
          const SizedBox(height: 18),
          SelectableText(content, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5)),
          const SizedBox(height: 18),
          SelectableText('Contact: $_email'),
        ],
      ),
    );
  }
}
