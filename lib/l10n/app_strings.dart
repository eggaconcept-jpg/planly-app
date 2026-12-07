import 'package:flutter/material.dart';

class PlanlyLocale {
  static final ValueNotifier<Locale> current = ValueNotifier(const Locale('en'));
  static const supported = [
    Locale('ro'), Locale('en'), Locale('es'), Locale('de'),
    Locale('fr'), Locale('it'), Locale('tr'), Locale('pt'),
  ];
}

class AppStrings {
  final Locale locale;
  AppStrings(this.locale);
  static AppStrings of(BuildContext context) =>
      Localizations.of<AppStrings>(context, AppStrings)!;

  static const _values = <String, Map<String, String>>{
    'en': {
      'language':'Language','sign_in':'Sign in','sign_up':'Create account',
      'welcome':'Welcome back','create_account':'Create your account',
      'email':'Email','password':'Password','forgot':'Forgot password?',
      'new_user':'New to Planly? Create an account',
      'existing_user':'Already have an account? Sign in',
      'terms_required':'I have read and agree to the Terms and Conditions.',
      'privacy_info':'I have read the Privacy Policy.',
      'terms':'Terms and Conditions','privacy':'Privacy Policy',
      'legal_title':'Before you continue','legal_body':'Please review the legal information. You must accept the Terms and Conditions to create an account. The Privacy Policy explains how personal data is handled.',
      'accept_terms_error':'Please accept the Terms and Conditions to continue.',
      'legal_draft':'This document is a draft and is not yet the final legal policy. The app owner must complete and verify the company details, purposes, legal bases, recipients, retention periods and contact information before public launch.',
      'reset_sent':'Password reset instructions sent to your email.',
      'confirm_email':'Account created. Check your email to confirm your address.',
      'account_ready':'Your account is ready.','error':'Something went wrong. Please try again.',
      'valid_email':'Enter a valid email address.','password_length':'Use at least 8 characters.',
    },
    'ro': {
      'language':'Limba','sign_in':'Autentificare','sign_up':'Creează cont',
      'welcome':'Bine ai revenit','create_account':'Creează-ți contul',
      'email':'E-mail','password':'Parolă','forgot':'Ai uitat parola?',
      'new_user':'Nu ai cont? Creează unul','existing_user':'Ai deja cont? Autentifică-te',
      'terms_required':'Am citit și accept Termenii și condițiile.',
      'privacy_info':'Am citit Politica de confidențialitate.',
      'terms':'Termeni și condiții','privacy':'Politica de confidențialitate',
      'legal_title':'Înainte de a continua','legal_body':'Te rugăm să consulți informațiile juridice. Pentru a crea un cont trebuie să accepți Termenii și condițiile. Politica de confidențialitate explică modul în care sunt prelucrate datele personale.',
      'accept_terms_error':'Trebuie să accepți Termenii și condițiile pentru a continua.',
      'legal_draft':'Acest document este un proiect, nu politica juridică finală. Înainte de lansarea publică, proprietarul aplicației trebuie să completeze și să verifice datele firmei, scopurile, temeiurile legale, destinatarii, perioadele de păstrare și datele de contact.',
      'reset_sent':'Instrucțiunile pentru resetarea parolei au fost trimise pe e-mail.',
      'confirm_email':'Cont creat. Verifică e-mailul pentru confirmarea adresei.',
      'account_ready':'Contul tău este pregătit.','error':'A apărut o eroare. Încearcă din nou.',
      'valid_email':'Introdu o adresă de e-mail validă.','password_length':'Parola trebuie să aibă cel puțin 8 caractere.',
    },
    'es': {
      'language':'Idioma','sign_in':'Iniciar sesión','sign_up':'Crear cuenta','welcome':'Bienvenido de nuevo','create_account':'Crea tu cuenta','email':'Correo electrónico','password':'Contraseña','forgot':'¿Olvidaste tu contraseña?','new_user':'¿Nuevo en Planly? Crear una cuenta','existing_user':'¿Ya tienes una cuenta? Iniciar sesión','terms_required':'He leído y acepto los Términos y condiciones.','privacy_info':'He leído la Política de privacidad.','terms':'Términos y condiciones','privacy':'Política de privacidad','legal_title':'Antes de continuar','legal_body':'Revisa la información legal. Debes aceptar los Términos y condiciones para crear una cuenta.','accept_terms_error':'Debes aceptar los Términos y condiciones.','legal_draft':'Este documento es un borrador, no la política legal definitiva. El propietario debe completar y verificar los datos de la empresa y del tratamiento antes del lanzamiento.','reset_sent':'Se enviaron instrucciones para restablecer la contraseña.','confirm_email':'Cuenta creada. Confirma tu correo electrónico.','account_ready':'Tu cuenta está lista.','error':'Se produjo un error. Inténtalo de nuevo.','valid_email':'Introduce un correo válido.','password_length':'Usa al menos 8 caracteres.'
    },
    'de': {
      'language':'Sprache','sign_in':'Anmelden','sign_up':'Konto erstellen','welcome':'Willkommen zurück','create_account':'Erstelle dein Konto','email':'E-Mail','password':'Passwort','forgot':'Passwort vergessen?','new_user':'Neu bei Planly? Konto erstellen','existing_user':'Du hast bereits ein Konto? Anmelden','terms_required':'Ich habe die Nutzungsbedingungen gelesen und akzeptiere sie.','privacy_info':'Ich habe die Datenschutzerklärung gelesen.','terms':'Nutzungsbedingungen','privacy':'Datenschutzerklärung','legal_title':'Bevor du fortfährst','legal_body':'Bitte lies die rechtlichen Informationen. Für die Kontoerstellung musst du die Nutzungsbedingungen akzeptieren.','accept_terms_error':'Bitte akzeptiere die Nutzungsbedingungen.','legal_draft':'Dieses Dokument ist ein Entwurf und noch keine endgültige Rechtserklärung. Unternehmens- und Verarbeitungsangaben müssen vor dem Start ergänzt und geprüft werden.','reset_sent':'Anweisungen zum Zurücksetzen wurden per E-Mail gesendet.','confirm_email':'Konto erstellt. Bitte bestätige deine E-Mail-Adresse.','account_ready':'Dein Konto ist bereit.','error':'Ein Fehler ist aufgetreten. Bitte erneut versuchen.','valid_email':'Bitte gib eine gültige E-Mail-Adresse ein.','password_length':'Mindestens 8 Zeichen verwenden.'
    },
    'fr': {
      'language':'Langue','sign_in':'Se connecter','sign_up':'Créer un compte','welcome':'Bon retour','create_account':'Créez votre compte','email':'E-mail','password':'Mot de passe','forgot':'Mot de passe oublié ?','new_user':'Nouveau sur Planly ? Créer un compte','existing_user':'Vous avez déjà un compte ? Connexion','terms_required':'J’ai lu et j’accepte les Conditions générales.','privacy_info':'J’ai lu la Politique de confidentialité.','terms':'Conditions générales','privacy':'Politique de confidentialité','legal_title':'Avant de continuer','legal_body':'Veuillez consulter les informations juridiques. Vous devez accepter les Conditions générales pour créer un compte.','accept_terms_error':'Veuillez accepter les Conditions générales.','legal_draft':'Ce document est un brouillon et non la politique juridique définitive. Les informations sur l’entreprise et les traitements doivent être complétées et vérifiées avant le lancement.','reset_sent':'Les instructions de réinitialisation ont été envoyées par e-mail.','confirm_email':'Compte créé. Confirmez votre adresse e-mail.','account_ready':'Votre compte est prêt.','error':'Une erreur est survenue. Veuillez réessayer.','valid_email':'Saisissez une adresse e-mail valide.','password_length':'Utilisez au moins 8 caractères.'
    },
    'it': {
      'language':'Lingua','sign_in':'Accedi','sign_up':'Crea account','welcome':'Bentornato','create_account':'Crea il tuo account','email':'E-mail','password':'Password','forgot':'Password dimenticata?','new_user':'Nuovo su Planly? Crea un account','existing_user':'Hai già un account? Accedi','terms_required':'Ho letto e accetto i Termini e condizioni.','privacy_info':'Ho letto l’Informativa sulla privacy.','terms':'Termini e condizioni','privacy':'Informativa sulla privacy','legal_title':'Prima di continuare','legal_body':'Consulta le informazioni legali. Per creare un account devi accettare i Termini e condizioni.','accept_terms_error':'Accetta i Termini e condizioni per continuare.','legal_draft':'Questo documento è una bozza e non la versione legale definitiva. I dati aziendali e sul trattamento devono essere completati e verificati prima del lancio.','reset_sent':'Le istruzioni per reimpostare la password sono state inviate via e-mail.','confirm_email':'Account creato. Conferma il tuo indirizzo e-mail.','account_ready':'Il tuo account è pronto.','error':'Si è verificato un errore. Riprova.','valid_email':'Inserisci un indirizzo e-mail valido.','password_length':'Usa almeno 8 caratteri.'
    },
    'tr': {
      'language':'Dil','sign_in':'Giriş yap','sign_up':'Hesap oluştur','welcome':'Tekrar hoş geldiniz','create_account':'Hesabınızı oluşturun','email':'E-posta','password':'Şifre','forgot':'Şifrenizi mi unuttunuz?','new_user':'Planly’de yeni misiniz? Hesap oluşturun','existing_user':'Zaten hesabınız var mı? Giriş yapın','terms_required':'Şartlar ve Koşulları okudum ve kabul ediyorum.','privacy_info':'Gizlilik Politikasını okudum.','terms':'Şartlar ve Koşullar','privacy':'Gizlilik Politikası','legal_title':'Devam etmeden önce','legal_body':'Lütfen yasal bilgileri inceleyin. Hesap oluşturmak için Şartlar ve Koşulları kabul etmelisiniz.','accept_terms_error':'Devam etmek için Şartlar ve Koşulları kabul edin.','legal_draft':'Bu belge taslaktır, nihai yasal politika değildir. Şirket ve veri işleme bilgileri yayından önce tamamlanıp doğrulanmalıdır.','reset_sent':'Şifre sıfırlama talimatları e-posta adresinize gönderildi.','confirm_email':'Hesap oluşturuldu. E-posta adresinizi doğrulayın.','account_ready':'Hesabınız hazır.','error':'Bir hata oluştu. Lütfen tekrar deneyin.','valid_email':'Geçerli bir e-posta adresi girin.','password_length':'En az 8 karakter kullanın.'
    },
    'pt': {
      'language':'Idioma','sign_in':'Entrar','sign_up':'Criar conta','welcome':'Bem-vindo de volta','create_account':'Crie a sua conta','email':'E-mail','password':'Palavra-passe','forgot':'Esqueceu-se da palavra-passe?','new_user':'Novo no Planly? Criar conta','existing_user':'Já tem uma conta? Entrar','terms_required':'Li e aceito os Termos e Condições.','privacy_info':'Li a Política de Privacidade.','terms':'Termos e Condições','privacy':'Política de Privacidade','legal_title':'Antes de continuar','legal_body':'Consulte as informações legais. Tem de aceitar os Termos e Condições para criar uma conta.','accept_terms_error':'Aceite os Termos e Condições para continuar.','legal_draft':'Este documento é um rascunho, não a política jurídica final. Os dados da empresa e do tratamento devem ser completados e verificados antes do lançamento.','reset_sent':'As instruções de reposição foram enviadas por e-mail.','confirm_email':'Conta criada. Confirme o seu endereço de e-mail.','account_ready':'A sua conta está pronta.','error':'Ocorreu um erro. Tente novamente.','valid_email':'Introduza um endereço de e-mail válido.','password_length':'Utilize pelo menos 8 caracteres.'
    },
  };

  static const _extraValues = <String, Map<String, String>>{
    'en': {
      'tasks':'Tasks','calendar':'Calendar','shared':'Shared','your_day':'YOUR DAY, IN CONTROL',
      'make_room':'Make room for\\nwhat matters.','your_progress':'YOUR PROGRESS',
      'tasks_completed':'{done} of {total} tasks completed','add_task':'Add task',
      'no_tasks_today':'No tasks scheduled for this day.','together':'TOGETHER IS BETTER',
      'shared_projects':'Shared workspace','workspace_description':'Share your tasks and projects with your team using one invitation link.',
      'connection_settings':'Connection settings','share_workspace':'Share entire workspace',
      'create_project':'Create separate project','no_projects':'No projects yet',
      'create_first_project':'Create your first project. It will be saved locally on this phone.',
      'open_project':'Open project · Invite participants','delete_project':'Delete project',
      'new_shared_project':'New shared project','project_name':'Project name',
      'create':'Create','cancel':'Cancel','save':'Save','language':'Language',
    },
    'ro': {
      'tasks':'Sarcini','calendar':'Calendar','shared':'Partajare','your_day':'ZIUA TA, SUB CONTROL',
      'make_room':'Fă loc pentru\\nceea ce contează.','your_progress':'PROGRESUL TĂU',
      'tasks_completed':'{done} din {total} sarcini finalizate','add_task':'Adaugă sarcină',
      'no_tasks_today':'Nu există sarcini programate pentru această zi.','together':'ÎMPREUNĂ REUȘIM',
      'shared_projects':'Spațiu de lucru partajat','workspace_description':'Partajează sarcinile și proiectele cu echipa printr-un singur link de invitație.',
      'connection_settings':'Setări conexiune','share_workspace':'Partajează întregul spațiu de lucru',
      'create_project':'Creează proiect separat','no_projects':'Nu există proiecte încă',
      'create_first_project':'Creează primul proiect. Acesta va fi salvat local pe telefon.',
      'open_project':'Deschide proiectul · Invită participanți','delete_project':'Șterge proiectul',
      'new_shared_project':'Proiect partajat nou','project_name':'Numele proiectului',
      'create':'Creează','cancel':'Anulează','save':'Salvează','language':'Limba',
    },
    'es': {
      'tasks':'Tareas','calendar':'Calendario','shared':'Compartido','your_day':'TU DÍA, BAJO CONTROL',
      'make_room':'Haz espacio para\\nlo que importa.','your_progress':'TU PROGRESO',
      'tasks_completed':'{done} de {total} tareas completadas','add_task':'Añadir tarea',
      'no_tasks_today':'No hay tareas programadas para este día.','together':'MEJOR JUNTOS',
      'shared_projects':'Espacio de trabajo compartido','workspace_description':'Comparte tareas y proyectos con tu equipo mediante un único enlace.',
      'connection_settings':'Ajustes de conexión','share_workspace':'Compartir todo el espacio de trabajo',
      'create_project':'Crear proyecto independiente','no_projects':'Todavía no hay proyectos',
      'create_first_project':'Crea tu primer proyecto. Se guardará localmente en este teléfono.',
      'open_project':'Abrir proyecto · Invitar participantes','delete_project':'Eliminar proyecto',
      'new_shared_project':'Nuevo proyecto compartido','project_name':'Nombre del proyecto',
      'create':'Crear','cancel':'Cancelar','save':'Guardar','language':'Idioma',
    },
    'de': {
      'tasks':'Aufgaben','calendar':'Kalender','shared':'Geteilt','your_day':'DEIN TAG, IM GRIFF',
      'make_room':'Schaffe Platz für\\nwas wichtig ist.','your_progress':'DEIN FORTSCHRITT',
      'tasks_completed':'{done} von {total} Aufgaben erledigt','add_task':'Aufgabe hinzufügen',
      'no_tasks_today':'Für diesen Tag sind keine Aufgaben geplant.','together':'GEMEINSAM BESSER',
      'shared_projects':'Geteilter Arbeitsbereich','workspace_description':'Teile Aufgaben und Projekte über einen einzigen Einladungslink mit deinem Team.',
      'connection_settings':'Verbindungseinstellungen','share_workspace':'Gesamten Arbeitsbereich teilen',
      'create_project':'Separates Projekt erstellen','no_projects':'Noch keine Projekte',
      'create_first_project':'Erstelle dein erstes Projekt. Es wird lokal auf diesem Telefon gespeichert.',
      'open_project':'Projekt öffnen · Teilnehmer einladen','delete_project':'Projekt löschen',
      'new_shared_project':'Neues gemeinsames Projekt','project_name':'Projektname',
      'create':'Erstellen','cancel':'Abbrechen','save':'Speichern','language':'Sprache',
    },
    'fr': {
      'tasks':'Tâches','calendar':'Calendrier','shared':'Partagé','your_day':'VOTRE JOURNÉE, EN MAIN',
      'make_room':'Faites de la place pour\\nce qui compte.','your_progress':'VOTRE PROGRESSION',
      'tasks_completed':'{done} tâches terminées sur {total}','add_task':'Ajouter une tâche',
      'no_tasks_today':'Aucune tâche prévue pour cette journée.','together':'ENSEMBLE, C’EST MIEUX',
      'shared_projects':'Espace de travail partagé','workspace_description':'Partagez les tâches et les projets avec votre équipe via un seul lien.',
      'connection_settings':'Paramètres de connexion','share_workspace':'Partager tout l’espace de travail',
      'create_project':'Créer un projet séparé','no_projects':'Aucun projet pour le moment',
      'create_first_project':'Créez votre premier projet. Il sera enregistré localement sur ce téléphone.',
      'open_project':'Ouvrir le projet · Inviter des participants','delete_project':'Supprimer le projet',
      'new_shared_project':'Nouveau projet partagé','project_name':'Nom du projet',
      'create':'Créer','cancel':'Annuler','save':'Enregistrer','language':'Langue',
    },
    'it': {
      'tasks':'Attività','calendar':'Calendario','shared':'Condiviso','your_day':'LA TUA GIORNATA, SOTTO CONTROLLO',
      'make_room':'Fai spazio a\\nciò che conta.','your_progress':'I TUOI PROGRESSI',
      'tasks_completed':'{done} attività completate su {total}','add_task':'Aggiungi attività',
      'no_tasks_today':'Nessuna attività programmata per questo giorno.','together':'INSIEME È MEGLIO',
      'shared_projects':'Spazio di lavoro condiviso','workspace_description':'Condividi attività e progetti con il team tramite un unico link.',
      'connection_settings':'Impostazioni connessione','share_workspace':'Condividi tutto lo spazio di lavoro',
      'create_project':'Crea progetto separato','no_projects':'Nessun progetto ancora',
      'create_first_project':'Crea il tuo primo progetto. Sarà salvato localmente su questo telefono.',
      'open_project':'Apri progetto · Invita partecipanti','delete_project':'Elimina progetto',
      'new_shared_project':'Nuovo progetto condiviso','project_name':'Nome del progetto',
      'create':'Crea','cancel':'Annulla','save':'Salva','language':'Lingua',
    },
    'tr': {
      'tasks':'Görevler','calendar':'Takvim','shared':'Paylaşılan','your_day':'GÜNÜNÜ KONTROL ET',
      'make_room':'Önemli olanlara\\nyer aç.','your_progress':'İLERLEMEN',
      'tasks_completed':'{total} görevden {done} tanesi tamamlandı','add_task':'Görev ekle',
      'no_tasks_today':'Bu gün için planlanmış görev yok.','together':'BİRLİKTE DAHA İYİ',
      'shared_projects':'Paylaşılan çalışma alanı','workspace_description':'Görevleri ve projeleri tek bir davet bağlantısıyla ekibinle paylaş.',
      'connection_settings':'Bağlantı ayarları','share_workspace':'Tüm çalışma alanını paylaş',
      'create_project':'Ayrı proje oluştur','no_projects':'Henüz proje yok',
      'create_first_project':'İlk projenizi oluşturun. Bu telefona yerel olarak kaydedilir.',
      'open_project':'Projeyi aç · Katılımcıları davet et','delete_project':'Projeyi sil',
      'new_shared_project':'Yeni paylaşılan proje','project_name':'Proje adı',
      'create':'Oluştur','cancel':'İptal','save':'Kaydet','language':'Dil',
    },
    'pt': {
      'tasks':'Tarefas','calendar':'Calendário','shared':'Partilhado','your_day':'O SEU DIA, SOB CONTROLO',
      'make_room':'Abra espaço para\\no que importa.','your_progress':'O SEU PROGRESSO',
      'tasks_completed':'{done} de {total} tarefas concluídas','add_task':'Adicionar tarefa',
      'no_tasks_today':'Não há tarefas agendadas para este dia.','together':'JUNTOS É MELHOR',
      'shared_projects':'Espaço de trabalho partilhado','workspace_description':'Partilhe tarefas e projetos com a equipa através de um único link.',
      'connection_settings':'Definições de ligação','share_workspace':'Partilhar todo o espaço de trabalho',
      'create_project':'Criar projeto separado','no_projects':'Ainda não há projetos',
      'create_first_project':'Crie o seu primeiro projeto. Será guardado localmente neste telemóvel.',
      'open_project':'Abrir projeto · Convidar participantes','delete_project':'Eliminar projeto',
      'new_shared_project':'Novo projeto partilhado','project_name':'Nome do projeto',
      'create':'Criar','cancel':'Cancelar','save':'Guardar','language':'Idioma',
    },
  };

  String t(String key) =>
      _values[locale.languageCode]?[key] ??
      _extraValues[locale.languageCode]?[key] ??
      _values['en']![key] ??
      _extraValues['en']?[key] ??
      key;
}

class PlanlyStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const PlanlyStringsDelegate();
  @override
  bool isSupported(Locale locale) => PlanlyLocale.supported.any((l) => l.languageCode == locale.languageCode);
  @override
  Future<AppStrings> load(Locale locale) async => AppStrings(locale);
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppStrings> old) => false;
}
