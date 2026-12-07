# Worklio — procedură internă pentru cereri GDPR și ștergerea datelor
**Versiune 0.3 — procedură de lucru; trebuie testată și revizuită juridic înainte de lansare.**

## 1. Domeniu
Worklio nu solicită cont și nu are un profil central de utilizator. Datele de proiect sunt păstrate local pe dispozitive, iar actualizările proiectelor partajate sunt transmise prin relay-ul Cloudflare. Prin urmare, procedura nu trebuie să promită ștergerea centralizată a unui cont sau eliminarea automată a tuturor copiilor.

## 2. Primirea cererilor
Cereri de acces, rectificare, ștergere, restricționare, portabilitate sau opoziție se primesc la **adinatoma365@gmail.com**. Înregistrați data primirii, tipul solicitării, datele/fluxurile vizate, pașii efectuați și data răspunsului. Nu solicitați copii de acte de identitate decât dacă sunt strict necesare și proporționale pentru verificarea identității.

## 3. Identificarea datelor
Pentru fiecare cerere, clarificați dacă datele sunt:
- pe dispozitivul solicitantului (baza SQLite locală);
- pe dispozitivele altor participanți la proiect;
- transmise temporar prin relay-ul Cloudflare;
- în jurnalele tehnice ale furnizorilor;
- în datele prelucrate de Google Mobile Ads.

Nu presupuneți că operatorul poate identifica o anumită persoană în datele locale sau în copiile altor participanți, deoarece nu există conturi centrale.

## 4. Ștergerea datelor locale
Utilizatorul poate șterge proiectele din aplicație (dacă funcția este disponibilă) sau poate șterge datele aplicației/dezinstala aplicația din setările dispozitivului. Înainte de publicare, testați și documentați o cale clară, accesibilă în aplicație, pentru ștergerea proiectelor locale. Nu descrieți dezinstalarea ca ștergere sigură a tuturor copiilor sau a backup-urilor sistemului de operare.

## 5. Copii deținute de alți participanți
Fiecare participant poate avea o copie locală a proiectului. Ștergerea de pe dispozitivul solicitantului nu șterge automat copiile celorlalți participanți. Explicați această limitare și, dacă este cazul, îndrumați solicitantul să contacteze participanții care dețin copii. Nu pretindeți că operatorul a șters date de pe dispozitive pe care nu le controlează.

## 6. Relay Cloudflare și jurnale
Verificați implementarea Worker/Durable Objects și setările contului pentru a stabili dacă mesajele sunt doar retransmise, dacă există persistență, ce loguri sunt generate, cine are acces și cât timp sunt păstrate. Pentru date aflate sub controlul operatorului, executați ștergerea posibilă și păstrați evidența. Pentru datele păstrate de furnizor, urmați mecanismele contractuale și documentate ale furnizorului. Nu promiteți ștergerea până când aceasta nu este confirmată.

## 7. Date publicitare
Pentru solicitările referitoare la datele Google Mobile Ads, furnizați linkul către setările și informațiile Google relevante și explicați rolurile părților conform documentației/contractelor aplicabile. Nu afirmați că operatorul poate șterge direct datele păstrate de Google. Permiteți utilizatorilor să își modifice opțiunile de consimțământ prin intrarea UMP „Opțiuni de confidențialitate” atunci când este cerută de SDK.

## 8. Termene și răspuns
Răspundeți fără întârzieri nejustificate și, în principiu, în termenul de o lună prevăzut de GDPR; dacă solicitarea este complexă sau numeroasă, orice prelungire și motivare trebuie comunicate în condițiile GDPR. Dacă nu dați curs cererii, comunicați motivele și dreptul de a depune plângere și de a introduce o acțiune în instanță. Confirmați identitatea numai în măsura necesară.

## 9. Evidența solicitărilor și securitate
Păstrați un registru minim al solicitărilor, fără a colecta date excesive. Limitați accesul la e-mailul de contact, protejați conturile și documentați orice incident de securitate. Evaluați dacă este necesară notificarea autorității sau a persoanelor vizate conform GDPR.

## 10. Verificări înainte de lansare
- testați efectiv ștergerea proiectelor și a bazei locale pe Android și iOS;
- stabiliți dacă există export de date și cum se oferă;
- verificați Worker/Durable Objects, logurile, persistența și ștergerea;
- verificați contractele și mecanismele de solicitare ale Cloudflare și Google;
- confirmați că UMP are mesajul EEA publicat și opțiunile de confidențialitate accesibile;
- publicați doar promisiuni pe care aplicația și operatorul le pot îndeplini.
