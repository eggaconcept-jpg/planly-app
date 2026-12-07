# Politica de confidențialitate Worklio
**Versiune de lucru 0.4 — proiect pentru verificare tehnică și juridică; nu publicați ca document final până la completarea elementelor marcate.**  
**Operator:** Toma Adina, persoană fizică. Adresa geografică de contact trebuie completată înainte de distribuția publică.  
**Contact pentru confidențialitate:** adinatoma365@gmail.com  
**Data intrării în vigoare:** [de completat la publicare]

## 1. Cine este operatorul
Operatorul este Toma Adina, persoană fizică. Înainte de publicare trebuie introdusă o adresă geografică la care operatorul poate fi contactat. Adresa de e-mail nu înlocuiește automat informațiile de identificare și contact cerute de legislația aplicabilă. Nu publicați această versiune cât timp câmpurile sunt incomplete.

## 2. Despre Worklio
Worklio este o aplicație gratuită de planificare a sarcinilor și colaborare în proiecte. Versiunea descrisă nu solicită crearea unui cont și nu solicită o adresă de e-mail pentru funcțiile de bază. Nu sunt configurate abonamente sau plăți în aplicație.

## 3. Ce date sunt prelucrate
### Date păstrate pe dispozitiv
Aplicația păstrează în baza de date locală, în funcție de utilizarea funcțiilor: proiecte, denumiri, sarcini, descrieri, date, categorii, priorități, recurențe, numele afișat al participanților și informații despre crearea/finalizarea sarcinilor. Setările aplicației și preferințele pot fi de asemenea păstrate local.

### Date transmise la partajarea întregului spațiu de lucru
Pentru colaborare, aplicația folosește un cod/link de invitație și o conexiune WebSocket securizată prin TLS (WSS) la infrastructura Cloudflare Workers/Durable Objects. La activarea partajării spațiului de lucru, aplicația transmite prin relay instantanee ale sarcinilor personale și ale tuturor proiectelor, inclusiv denumiri, date, categorii, priorități, recurențe, stări de finalizare, atribuirile și identificatori tehnici. Modificările și ștergerile ulterioare sunt sincronizate între dispozitivele conectate. Oricine deține linkul poate vizualiza, adăuga, modifica și șterge conținutul întregului spațiu de lucru. Prin urmare, nu descriem această versiune ca fiind comunicare WebRTC sau criptare end-to-end: relay-ul procesează mesajele pentru a le retransmite, iar TLS protejează transportul între client și serviciu, nu demonstrează că furnizorul nu poate accesa conținutul în timpul procesării.

Furnizorul infrastructurii poate prelucra date tehnice precum adresa IP, informații despre conexiune, marcaje temporale, identificatorul/codul camerei și metadate de trafic. Configurația exactă a jurnalelor, retenției și accesului furnizorului trebuie verificată în setările și documentele Cloudflare înainte de publicare.

### Publicitate
Codul aplicației include Google Mobile Ads SDK și încarcă un banner publicitar pe Android. În funcție de configurarea SDK-ului, setările dispozitivului și opțiunile de consimțământ disponibile, Google și partenerii săi pot prelucra identificatori publicitari sau ai aplicației, adresa IP, informații despre dispozitiv, diagnosticare, interacțiuni cu reclamele și date necesare livrării/măsurării publicității. Detaliile și partenerii pot varia. Nu presupuneți că reclamele sunt nepersonalizate până când acest lucru nu este configurat și verificat.

**Important:** înainte de distribuția în SEE/UE trebuie configurat și testat mesajul Google UMP în contul AdMob (integrarea UMP este inclusă în cod), inclusiv posibilitatea de a modifica/retrage opțiunile acolo unde este necesar. O simplă bifă pentru Termeni nu reprezintă consimțământ pentru publicitate personalizată.

### Notificări
Mementourile sunt programate local pe dispozitiv. Verificați permisiunile sistemului de operare; nu presupuneți că există un serviciu de notificări push sau un furnizor cloud de notificări.

## 4. Scopuri și temeiuri juridice
- Furnizarea funcțiilor locale solicitate și păstrarea proiectelor/sarcinilor: executarea serviciului solicitat, art. 6 alin. (1) lit. b GDPR, în măsura în care este aplicabil.
- Transmiterea actualizărilor pentru proiectele partajate: furnizarea funcției de colaborare solicitate; temeiul exact trebuie validat și explicat utilizatorilor participanți.
- Securitatea, prevenirea abuzului și funcționarea tehnică: interes legitim, art. 6 alin. (1) lit. f GDPR, numai după documentarea testului de echilibru.
- Publicitate și identificatori publicitari: temeiul și consimțământul necesar depind de tipul de publicitate, SDK și jurisdicție; nu activați publicitatea personalizată în SEE înainte de implementarea mecanismului legal de consimțământ.
Aceste temeiuri sunt o propunere de lucru și trebuie confirmate pentru fiecare flux real.

## 5. Destinatari și furnizori
- **Cloudflare:** infrastructura relay pentru proiecte partajate. Mesajele proiectelor sunt transmise prin serviciu pentru a fi retransmise participanților; verificați contractul, rolurile GDPR, regiunea, subprocessatorii, jurnalele și retenția.
- **Google Mobile Ads / Google:** furnizarea bannerelor publicitare pe Android și funcțiile aferente SDK-ului. Consultați documentația Google aplicabilă și configurați corect consimțământul și declarațiile din Google Play.
Nu declarăm că furnizorii nu primesc date despre conținut sau dispozitiv. Lista trebuie actualizată dacă se adaugă alți SDK-uri sau furnizori.

## 6. Stocare și păstrare
Datele proiectelor sunt păstrate local până la ștergerea lor de către utilizator sau ștergerea datelor/dezinstalarea aplicației. Participanții pot avea copii independente; ștergerea de pe un dispozitiv nu șterge copiile celorlalți.
În timpul colaborării, conținutul este transmis prin relay. Durata în care Cloudflare păstrează mesaje sau jurnale tehnice trebuie confirmată din implementarea Worker/Durable Objects și setările contului; nu publicăm o perioadă exactă până la verificare. Datele SDK-ului publicitar sunt supuse setărilor și politicilor furnizorului.
Nu există în versiunea descrisă un cont Worklio central care să permită ștergerea de la distanță a tuturor copiilor.

## 7. Transferuri internaționale
Furnizorii pot prelucra date în afara Spațiului Economic European. Înainte de lansare trebuie verificate locațiile efective, mecanismele de transfer aplicabile (de exemplu decizii de adecvare sau clauze contractuale standard) și informațiile actuale din documentele furnizorilor. Nu se presupune că toate datele rămân în România sau UE.

## 8. Drepturile persoanelor vizate
În condițiile și limitele GDPR, persoanele pot solicita acces, rectificare, ștergere, restricționare, portabilitate sau se pot opune prelucrărilor bazate pe interes legitim. Cererile se trimit la **adinatoma365@gmail.com**. Pentru a răspunde, operatorul poate solicita informații rezonabile pentru verificarea identității.
Pentru datele locale, utilizatorul poate șterge proiectele sau datele aplicației de pe propriul dispozitiv. Pentru copiile păstrate de alți participanți, aceștia trebuie contactați; operatorul nu poate șterge automat datele de pe dispozitivele lor. Drepturile pot fi exercitate și prin plângere la ANSPDCP (www.dataprotection.ro) sau la autoritatea competentă.

## 9. Linkuri de invitație și responsabilitatea utilizatorilor
Linkul/codul de invitație funcționează ca o cheie de acces. Oricine îl primește îl poate folosi pentru a încerca să intre în proiect cât timp acesta este disponibil. Distribuiți-l numai persoanelor autorizate și evitați includerea datelor sensibile, a parolelor, informațiilor financiare sau a datelor speciale (de exemplu date privind sănătatea, religia sau opiniile politice).

## 10. Minori
Vârsta minimă și condițiile de utilizare de către minori trebuie stabilite înainte de publicare, ținând cont de publicul vizat, legislația română și regulile magazinelor de aplicații. Nu colectați date ale copiilor prin publicitate sau alte SDK-uri fără evaluarea și măsurile necesare.

## 11. Securitate și incidente
Sunt folosite măsuri tehnice precum stocarea locală și conexiuni WSS. Acestea nu elimină toate riscurile. Operatorul trebuie să documenteze accesul la conturile furnizorilor, gestionarea secretelor, actualizările, răspunsul la incidente și notificările GDPR, după caz.

## 12. Modificări și contact
Politica va fi actualizată când se modifică funcțiile, SDK-urile, furnizorii sau scopurile. Contact: **adinatoma365@gmail.com**.

## 13. Verificări obligatorii înainte de publicare
- completați numele legal complet, adresa geografică și data intrării în vigoare;
- inspectați Worker/Durable Objects și confirmați exact ce mesaje sunt procesate, dacă există persistență, loguri și perioade de retenție;
- verificați contractele Cloudflare și Google, rolurile GDPR, subprocessatorii și transferurile;
- implementați și testați Google UMP/consimțământul publicitar pentru utilizatorii din SEE;
- confirmați setările de reclame personalizate/nepersonalizate și actualizați declarațiile Google Play Data safety;
- stabiliți vârsta minimă, retenția și procedura internă pentru cereri GDPR/incidente;
- verificați notificările, permisiunile Android/iOS și orice SDK suplimentar;
- obțineți o revizuire juridică înainte de distribuția publică.
