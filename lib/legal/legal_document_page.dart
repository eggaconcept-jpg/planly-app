import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';

class LegalDocumentPage extends StatelessWidget {
  final bool privacy;
  const LegalDocumentPage({super.key, required this.privacy});

  static const _email = 'adinatoma365@gmail.com';

  static const _privacyRo = '''
POLITICA DE CONFIDENȚIALITATE PLANLY
Versiunea 0.2 – informații pentru versiunea local-first a aplicației.

1. Operator
Operator: Toma Adina, persoană fizică, România.
Contact pentru protecția datelor: adinatoma365@gmail.com
Date de contact poștal: București, România, cod poștal 042046. Adresa poștală completă trebuie completată înainte de distribuția comercială.

2. Cum funcționează Planly și ce date prelucrează
Planly este o aplicație de planificare. Nu solicită crearea unui cont și nu colectează o adresă de e-mail pentru utilizarea funcțiilor de bază.
Proiectele, sarcinile, numele afișat al participantului și informațiile despre cine a creat sau a finalizat o sarcină sunt păstrate în baza de date locală a dispozitivului.
Dacă utilizatorul invită alte persoane, aplicația folosește un identificator secret al proiectului și transmite mesaje tehnice de semnalizare (de exemplu, informații necesare inițierii conexiunii WebRTC). Conținutul proiectului este transmis între dispozitive prin canale de date WebRTC criptate, fără a fi salvat de aplicație într-o bază de date centrală.
Furnizorul serviciului de semnalizare poate prelucra date tehnice de conexiune, cum ar fi adresa IP, momentul conectării, identificatorul temporar al camerei de colaborare și mesajele tehnice de negociere. Codul Planly nu scrie proiecte sau sarcini în stocarea serviciului de semnalizare.

3. Scopuri și temeiuri
Datele locale sunt folosite pentru furnizarea funcțiilor de planificare și colaborare solicitate de utilizator. Datele tehnice de conexiune sunt folosite pentru stabilirea, menținerea și securizarea conexiunilor între participanți.
Temeiurile propuse sunt executarea serviciului solicitat (art. 6 alin. (1) lit. b GDPR) și interesul legitim privind securitatea și funcționarea tehnică (art. 6 alin. (1) lit. f GDPR), după evaluarea necesară. Temeiurile trebuie validate înainte de lansarea comercială.

4. Stocare, destinatari și transferuri
Datele proiectelor sunt păstrate local pe dispozitivele participanților. Fiecare participant poate avea o copie locală; ștergerea aplicației sau a unui proiect de pe un dispozitiv nu șterge automat copiile de pe celelalte dispozitive.
Pentru semnalizare poate fi folosit Cloudflare Workers și Durable Objects. Furnizorul poate prelucra date tehnice de trafic și conexiune potrivit propriilor documente și setări. În cazul în care se activează un serviciu TURN, acesta poate retransmite pachete WebRTC criptate atunci când o conexiune directă nu este posibilă.
Înainte de distribuția comercială trebuie verificate contractele cu furnizorii, rolurile GDPR, locațiile de prelucrare, perioadele de logare și mecanismele pentru eventuale transferuri internaționale.

5. Perioade de păstrare
Conținutul proiectelor rămâne pe dispozitiv până când utilizatorul îl șterge sau dezinstalează/șterge datele aplicației. Copiile altor participanți rămân pe dispozitivele lor.
Codul serviciului de semnalizare nu salvează conținutul proiectelor sau istoricul sarcinilor. Furnizorul infrastructurii poate păstra jurnale tehnice conform politicilor sale; aceste perioade trebuie verificate și comunicate înainte de lansarea publică.

6. Drepturile persoanelor vizate
În condițiile GDPR, puteți solicita acces, rectificare, ștergere, restricționare, portabilitate sau vă puteți opune prelucrărilor bazate pe interes legitim. Pentru datele păstrate local, puteți folosi funcțiile dispozitivului și ale aplicației; pentru copii aflate pe dispozitivele altor participanți, trebuie contactați acei participanți.
Solicitări: adinatoma365@gmail.com. Aveți dreptul să depuneți o plângere la ANSPDCP sau la autoritatea competentă din statul dumneavoastră.

7. Securitate
Conexiunile WebRTC folosesc criptarea de transport oferită de protocol. Protejați linkurile de invitație: oricine deține linkul poate încerca să intre în proiect cât timp camera este activă. Nu introduceți parole, date financiare sau categorii speciale de date personale în proiecte.

8. Notificări și alte funcții
Notificările de planificare sunt programate local pe dispozitiv. Versiunea descrisă aici nu include conturi, publicitate, profilare, procesare de plăți sau analiză comportamentală.

9. Actualizări și elemente de completat
Această informare trebuie actualizată dacă se adaugă conturi, analytics, publicitate, plăți, backup în cloud sau alți furnizori. Înainte de lansarea comercială trebuie completată adresa poștală a operatorului, verificate documentele furnizorilor, perioadele de logare, vârsta minimă și toate funcțiile efectiv publicate. Se recomandă revizuire juridică înainte de distribuție.
''';

  static const _privacyEn = '''
PLANLY PRIVACY POLICY
Version 0.2 – information for the local-first app version.

1. Controller
Controller: Toma Adina, individual, Romania.
Privacy contact: adinatoma365@gmail.com
Postal contact: Bucharest, Romania, postal code 042046. The full postal address must be completed before commercial distribution.

2. How Planly works and what data it processes
Planly is a planning app. It does not require an account or collect an email address for its core features.
Projects, tasks, participant display names, and task creator/completion attribution are stored in the local database on each device.
When a user invites others, the app uses a secret project identifier and transmits technical signaling messages needed to establish a WebRTC connection. Project content is sent between devices through encrypted WebRTC data channels; the app does not save project content in a central database.
The signaling provider may process technical connection data such as IP address, connection time, temporary room identifier, and connection-negotiation messages. Planly's signaling code does not write projects or tasks to the signaling service's storage.

3. Purposes and legal bases
Local data is used to provide the planning and collaboration features requested by the user. Technical connection data is used to establish, maintain, and secure connections between participants.
Proposed legal bases are performance of the requested service (GDPR Article 6(1)(b)) and legitimate interests in security and technical operation (Article 6(1)(f)), subject to the required assessment. These bases must be validated before commercial launch.

4. Storage, recipients and transfers
Project data is stored locally on participants' devices. Each participant may have a local copy; deleting a project or app data on one device does not automatically delete copies on other devices.
Cloudflare Workers and Durable Objects may be used for signaling. The provider may process technical traffic and connection data under its own terms and settings. If a TURN service is enabled, it may relay encrypted WebRTC packets when a direct connection cannot be established.
Before commercial distribution, provider contracts, GDPR roles, processing locations, logging periods, and safeguards for any international transfers must be reviewed.

5. Retention
Project content remains on a device until the user deletes it or removes the app/app data. Copies held by other participants remain on their devices.
Planly's signaling code does not save project content or task history. The infrastructure provider may retain technical logs under its own policies; those periods must be checked and disclosed before public launch.

6. Data subject rights
Subject to GDPR conditions, you may request access, rectification, erasure, restriction, portability, or object to processing based on legitimate interests. For data stored locally, use the app and device controls. For copies on other participants' devices, those participants must be contacted.
Requests: adinatoma365@gmail.com. You may complain to ANSPDCP or your competent supervisory authority.

7. Security
WebRTC connections use the transport encryption provided by the protocol. Protect invitation links: anyone holding a link may attempt to join the project while its room is active. Do not enter passwords, financial details, or special-category personal data in projects.

8. Notifications and other features
Planning reminders are scheduled locally on the device. The version described here does not include accounts, advertising, profiling, payment processing, or behavioral analytics.

9. Updates and items to complete
This notice must be updated if accounts, analytics, advertising, payments, cloud backups, or additional providers are introduced. Before commercial launch, complete the controller's postal address, review provider documents and logging periods, set the minimum age, and verify all released features. Legal review is recommended before distribution.
''';

  static const _termsRo = '''
TERMENI ȘI CONDIȚII PLANLY
Versiunea 0.2 – pentru versiunea local-first a aplicației.

Furnizor: Toma Adina, persoană fizică, România.
Contact: adinatoma365@gmail.com
Date poștale: București, cod poștal 042046. Adresa completă trebuie completată înainte de distribuția comercială.

1. Acceptare
Prin bifarea căsuței de acceptare, utilizatorul confirmă că a citit acești Termeni și Politica de confidențialitate. Informarea privind confidențialitatea nu reprezintă un consimțământ general pentru prelucrări opționale.

2. Funcționarea aplicației
Planly oferă funcții de organizare personală și colaborare în proiecte. Pentru funcțiile de bază nu este necesar un cont. Numele afișat este introdus de utilizator și folosit pentru atribuirea sarcinilor.

3. Proiecte și invitații
Proiectele sunt păstrate local pe dispozitive. Pentru colaborare, participanții folosesc un link de invitație. Linkul funcționează ca o cheie de acces: nu îl publicați și transmiteți-l doar persoanelor autorizate. Oricine deține linkul poate încerca să intre în proiect.
Modificările se sincronizează numai când participanții sunt conectați și conexiunea peer-to-peer poate fi stabilită. Dacă toți participanții sunt offline, fiecare dispozitiv păstrează propria copie locală. Nu există un backup central al proiectelor. Ștergerea de pe un dispozitiv nu șterge automat copiile celorlalți participanți.

4. Utilizare permisă
Utilizatorul se obligă să respecte legea, drepturile celorlalți și securitatea aplicației. Nu este permisă folosirea Planly pentru conținut ilegal, acces neautorizat, hărțuire, distribuirea de malware sau perturbarea serviciului.

5. Conținutul utilizatorului
Utilizatorul păstrează drepturile asupra conținutului introdus și acordă doar permisiunea tehnică necesară transmiterii acestuia către participanții invitați. Utilizatorul trebuie să se asigure că are dreptul să partajeze informațiile introduse.

6. Disponibilitate și limitări
Colaborarea depinde de conexiunea la internet, setările rețelei și disponibilitatea serviciilor tehnice. Unele rețele pot bloca conexiunile directe. Aplicația poate fi temporar indisponibilă pentru mentenanță sau actualizări. Utilizatorul trebuie să păstreze copii proprii pentru informațiile importante.

7. Funcții plătite
Versiunea descrisă aici nu procesează plăți. Dacă vor fi introduse funcții plătite, prețurile, moneda, reînnoirea, anularea, rambursările și drepturile de retragere vor fi prezentate înainte de cumpărare, în condiții separate.

8. Proprietate intelectuală
Denumirea, designul, software-ul și materialele Planly sunt protejate de lege. Termenii nu transferă drepturile de proprietate intelectuală utilizatorului.

9. Suspendare și încetare
Furnizorul poate limita accesul în caz de utilizare ilegală, abuz sau risc de securitate, cu respectarea legii și a drepturilor consumatorilor.

10. Elemente de completat înainte de lansarea comercială
Adresa poștală completă și forma juridică aplicabilă; vârsta minimă; mecanismul de contact și reclamații; verificarea furnizorilor și a limitelor serviciilor gratuite; revizuire juridică finală.
''';

  static const _termsEn = '''
PLANLY TERMS AND CONDITIONS
Version 0.2 – for the local-first app version.

Provider: Toma Adina, individual, Romania.
Contact: adinatoma365@gmail.com
Postal details: Bucharest, postal code 042046. The full address must be completed before commercial distribution.

1. Acceptance
By ticking the acceptance box, users confirm that they have read these Terms and the Privacy Policy. The privacy notice is not blanket consent to optional processing.

2. App functionality
Planly provides personal organization and shared-project features. No account is required for core features. Users enter a display name used for task attribution.

3. Projects and invitations
Projects are stored locally on devices. Collaboration uses an invitation link. The link acts as an access key: do not publish it and share it only with authorized people. Anyone holding the link may attempt to join the project.
Changes synchronize only while participants are connected and a peer-to-peer connection can be established. If all participants are offline, each device keeps its own local copy. There is no central project backup. Deleting a project on one device does not automatically delete copies held by other participants.

4. Permitted use
Users must comply with law, others' rights, and app security. Illegal content, unauthorized access, harassment, malware distribution, or service disruption are prohibited.

5. User content
Users retain rights in their content and grant only the technical permission needed to transmit it to invited participants. Users must ensure they have the right to share the information they enter.

6. Availability and limitations
Collaboration depends on internet access, network settings, and technical service availability. Some networks may block direct connections. The app may be temporarily unavailable for maintenance or updates. Users should keep their own copies of important information.

7. Paid features
The version described here does not process payments. If paid features are introduced, prices, currency, renewal, cancellation, refunds, and withdrawal rights will be disclosed before purchase under separate terms.

8. Intellectual property
The Planly name, design, software, and materials are protected by law. These Terms do not transfer intellectual property ownership to users.

9. Suspension and termination
The provider may restrict access in cases of illegal use, abuse, or security risk, subject to law and consumer rights.

10. Required before commercial launch
Full postal address and applicable legal form; minimum age; contact and complaints process; review of providers and free-service limits; final legal review.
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
                ? 'NOTĂ: completați adresa poștală și verificați furnizorii/condițiile înainte de distribuția comercială.'
                : 'NOTE: complete the postal address and verify providers/terms before commercial distribution.'),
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
