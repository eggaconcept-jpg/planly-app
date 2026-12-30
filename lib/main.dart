import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/cupertino.dart';
import 'package:share_plus/share_plus.dart';

import 'l10n/app_strings.dart';
import 'models/planly_task.dart';
import 'services/task_database.dart';
import 'services/notification_service.dart';
import 'services/peer_service.dart';
import 'services/workspace_sync_service.dart';
import 'legal/legal_document_page.dart';
import 'pages/task_details_page.dart';
import 'widgets/multi_date_picker_dialog.dart';

final ValueNotifier<bool> _worklioAdsAllowed = ValueNotifier<bool>(false);
bool _privacyOptionsRequired = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PlanlyApp());
  if (Platform.isAndroid) unawaited(_initializeAdsWithConsent());
}

Future<void> _initializeAdsWithConsent() async {
  final consent = ConsentInformation.instance;
  try {
    final update = Completer<bool>();
    consent.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => update.complete(true),
      (FormError error) {
        debugPrint('UMP update failed: ${error.errorCode} ${error.message}');
        update.complete(false);
      },
    );
    if (await update.future) {
      await ConsentForm.loadAndShowConsentFormIfRequired((FormError? error) {
        if (error != null) {
          debugPrint('UMP form failed: ${error.errorCode} ${error.message}');
        }
      });
    }
    _privacyOptionsRequired =
        await consent.getPrivacyOptionsRequirementStatus() ==
        PrivacyOptionsRequirementStatus.required;
    final allowed = await consent.canRequestAds();
    if (allowed) await MobileAds.instance.initialize();
    _worklioAdsAllowed.value = allowed;
  } catch (error) {
    debugPrint('UMP setup failed; checking previous consent: $error');
    try {
      final allowed = await consent.canRequestAds();
      if (allowed) await MobileAds.instance.initialize();
      _worklioAdsAllowed.value = allowed;
      _privacyOptionsRequired =
          await consent.getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
    } catch (fallbackError) {
      debugPrint('Ads disabled: $fallbackError');
      _worklioAdsAllowed.value = false;
    }
  }
}

Future<void> _showWorklioPrivacyOptions() async {
  try {
    await ConsentForm.showPrivacyOptionsForm((FormError? error) {
      if (error != null) {
        debugPrint('UMP privacy options failed: ${error.errorCode} ${error.message}');
      }
    });
    final allowed = await ConsentInformation.instance.canRequestAds();
    if (allowed) await MobileAds.instance.initialize();
    _worklioAdsAllowed.value = allowed;
    _privacyOptionsRequired =
        await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
        PrivacyOptionsRequirementStatus.required;
  } catch (error) {
    debugPrint('Privacy options unavailable: $error');
  }
}


class WorklioLogoMark extends StatelessWidget {
  const WorklioLogoMark({super.key, this.size = 48});
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(size * 0.22),
    child: Image.asset(
      'assets/worklio_logo_original.jpg',
      width: size,
      height: size,
      fit: BoxFit.contain,
    ),
  );
}

const String defaultWorklioRelayUrl = 'https://planly-signaling.eggastores.workers.dev';

final GlobalKey<NavigatorState> planlyNavigatorKey = GlobalKey<NavigatorState>();
Future<void> _openPlanlyInvite(Uri uri) async {
  if (!['planly', 'worklio'].contains(uri.scheme) || uri.host != 'join' || uri.pathSegments.isEmpty) return;
  final shareId = uri.pathSegments.first;
  final valid = shareId.length >= 20 &&
      shareId.length <= 80 &&
      shareId.split('').every((ch) => RegExp(r'[A-Za-z0-9_-]').hasMatch(ch));
  if (!valid) return;
  final database = TaskDatabase.instance;
  final relay = uri.queryParameters['relay'];
  if (relay != null) {
    final relayUri = Uri.tryParse(relay);
    if (relayUri != null && relayUri.scheme == 'https' && relayUri.host.isNotEmpty) {
      await database.saveSetting('signaling_url', '${relayUri.scheme}://${relayUri.authority}');
    }
  }
  if (uri.queryParameters['kind'] == 'workspace') {
    await database.activateWorkspaceMembership(shareId);
    final endpoint = await database.getSetting('signaling_url') ?? defaultWorklioRelayUrl;
    try {
      await WorkspaceSyncService.instance.connect(
        database: database,
        signalingUrl: endpoint,
        workspaceId: shareId,
      );
    } catch (error) {
      debugPrint('Worklio workspace connection failed: $error');
    }
    return;
  }
  final projectName = uri.queryParameters['name'] ?? 'Shared project';
  final projectId = await database.getOrCreateSharedProject(shareId, name: projectName);
  final projects = await database.getSharedProjects();
  final project = projects.firstWhere((item) => item['id'] == projectId);
  planlyNavigatorKey.currentState?.push(MaterialPageRoute(
    builder: (_) => SharedProjectPage(
      database: database,
      projectId: projectId,
      projectName: project['name'] as String,
    ),
  ));
}


class PlanlyApp extends StatefulWidget {
  const PlanlyApp({super.key});

  @override
  State<PlanlyApp> createState() => _PlanlyAppState();
}

class _PlanlyAppState extends State<PlanlyApp> {
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    _linkSubscription = _appLinks.uriLinkStream.listen(_handleIncomingLink);
    unawaited(_loadInitialLink());
    unawaited(_loadSavedLanguage());
  }

  Future<void> _loadInitialLink() async {
    try {
      final initialLink = await _appLinks.getInitialLink();
      if (initialLink != null) await _handleIncomingLink(initialLink);
    } catch (error) {
      debugPrint('Could not read initial Worklio invitation link: $error');
    }
  }

  Future<void> _loadSavedLanguage() async {
    try {
      final saved = await TaskDatabase.instance.getSetting('app_language');
      final deviceLanguage = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
      final selected = saved != null && PlanlyLocale.supported.any((item) => item.languageCode == saved)
          ? saved
          : (PlanlyLocale.supported.any((item) => item.languageCode == deviceLanguage)
              ? deviceLanguage
              : 'en');
      PlanlyLocale.current.value = Locale(selected);
    } catch (error) {
      debugPrint('Could not load app language: $error');
    }
  }

  Future<void> _handleIncomingLink(Uri uri) async {
    if (!['planly', 'worklio'].contains(uri.scheme) || uri.host != 'join') return;
    final database = TaskDatabase.instance;
    final accepted = await database.getSetting('legal_acceptance_v4');
    if (accepted == null || accepted.isEmpty) {
      await database.saveSetting('pending_invite', uri.toString());
      return;
    }
    await _openPlanlyInvite(uri);
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: PlanlyLocale.current,
      builder: (context, locale, child) => MaterialApp(
        navigatorKey: planlyNavigatorKey,
        locale: locale,
        supportedLocales: PlanlyLocale.supported,
        localizationsDelegates: const [
          PlanlyStringsDelegate(),
          DefaultMaterialLocalizations.delegate,
          DefaultWidgetsLocalizations.delegate,
          DefaultCupertinoLocalizations.delegate,
        ],
        title: 'Worklio',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF5264F5),
            brightness: Brightness.light,
          ),
          scaffoldBackgroundColor: const Color(0xFFF5F6FF),
          appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF5F6FF), surfaceTintColor: Colors.transparent, elevation: 0),
          cardTheme: CardThemeData(color: Colors.white, elevation: 0, margin: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(20)))),
          inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: Color(0xFFF2F3FC), border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(14)), borderSide: BorderSide.none), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(14)), borderSide: BorderSide.none), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(14)), borderSide: BorderSide(color: Color(0xFF5264F5), width: 1.5))),
          navigationBarTheme: const NavigationBarThemeData(backgroundColor: Colors.white, indicatorColor: Color(0xFFE6E9FF), elevation: 2),
        ),
        home: const ConsentGate(),
      ),
    );
  }
}

class ConsentGate extends StatefulWidget {
  const ConsentGate({super.key});

  @override
  State<ConsentGate> createState() => _ConsentGateState();
}

class _ConsentGateState extends State<ConsentGate> {
  bool _loading = true;
  bool _accepted = false;
  bool _checked = false;

  @override
  void initState() {
    super.initState();
    _loadAcceptance();
  }

  Future<void> _loadAcceptance() async {
    final accepted = await TaskDatabase.instance.getSetting('legal_acceptance_v4');
    if (!mounted) return;
    setState(() {
      _accepted = accepted != null && accepted.isNotEmpty;
      _loading = false;
    });
  }

  Future<void> _accept() async {
    if (!_checked) return;
    final database = TaskDatabase.instance;
    await database.saveSetting(
      'legal_acceptance_v4',
      jsonEncode({
        'acceptedAt': DateTime.now().toUtc().toIso8601String(),
        'termsVersion': '0.4',
        'privacyVersion': '0.4',
        'language': Localizations.localeOf(context).languageCode,
      }),
    );
    if (mounted) setState(() => _accepted = true);
    final pending = await database.getSetting('pending_invite');
    if (pending != null && pending.isNotEmpty) {
      await database.saveSetting('pending_invite', '');
      await Future<void>.delayed(const Duration(milliseconds: 150));
      await _openPlanlyInvite(Uri.parse(pending));
    }
  }

  void _openLegal(bool privacy) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => LegalDocumentPage(privacy: privacy),
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_accepted) return const WorkspaceLandingPage();
    final ro = Localizations.localeOf(context).languageCode == 'ro';
    const languageNames = <String, String>{
      'ro': 'Română',
      'en': 'English',
      'es': 'Español',
      'de': 'Deutsch',
      'fr': 'Français',
      'it': 'Italiano',
      'tr': 'Türkçe',
      'pt': 'Português',
    };
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(24),
              shrinkWrap: true,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: PopupMenuButton<String>(
                    tooltip: ro ? 'Alege limba' : 'Choose language',
                    onSelected: (value) {
                      PlanlyLocale.current.value = Locale(value);
                      unawaited(TaskDatabase.instance.saveSetting('app_language', value));
                    },
                    itemBuilder: (_) => PlanlyLocale.supported.map((locale) {
                      final code = locale.languageCode;
                      return PopupMenuItem<String>(
                        value: code,
                        child: Text(languageNames[code] ?? code),
                      );
                    }).toList(),
                    child: Chip(
                      avatar: const Icon(Icons.language, size: 18),
                      label: Text(languageNames[Localizations.localeOf(context).languageCode] ?? 'English'),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Image.asset('assets/worklio_logo_original.jpg', width: 220, height: 220, fit: BoxFit.contain),
                const SizedBox(height: 20),
                Text(
                  'Worklio',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                Text(
                  ro
                      ? 'Organizează-ți sarcinile și colaborează prin link. Proiectele sunt păstrate local pe dispozitive.'
                      : 'Organize your tasks and collaborate by link. Projects are stored locally on devices.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                OutlinedButton.icon(
                  onPressed: () => _openLegal(false),
                  icon: const Icon(Icons.description_outlined),
                  label: Text(ro ? 'Termeni și condiții' : 'Terms and conditions'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _openLegal(true),
                  icon: const Icon(Icons.privacy_tip_outlined),
                  label: Text(ro ? 'Politica de confidențialitate' : 'Privacy policy'),
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  value: _checked,
                  onChanged: (value) => setState(() => _checked = value ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    ro
                        ? 'Am citit și accept Termenii și condițiile și confirm că am citit Politica de confidențialitate.'
                        : 'I have read and accept the Terms and Conditions and confirm that I have read the Privacy Policy.',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _checked ? _accept : null,
                  child: Text(ro ? 'Continuă' : 'Continue'),
                ),
                const SizedBox(height: 20),
                Text(
                  ro
                      ? 'Nu este necesar un cont. Numele de participant este păstrat pe dispozitiv.'
                      : 'No account is required. Your participant name is stored on your device.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


class WorkspaceLandingPage extends StatefulWidget {
  const WorkspaceLandingPage({super.key});
  @override
  State<WorkspaceLandingPage> createState() => _WorkspaceLandingPageState();
}

class _WorkspaceLandingPageState extends State<WorkspaceLandingPage> {
  final _db = TaskDatabase.instance;
  final _team = TextEditingController();
  final _slug = TextEditingController();
  final _person = TextEditingController();
  final _join = TextEditingController();
  bool _loading = true, _busy = false;
  String? _workspaceName, _workspaceId;
  static const _names = {'ro':'Română','en':'English','es':'Español','de':'Deutsch','fr':'Français','it':'Italiano','tr':'Türkçe','pt':'Português'};
  bool get _ro => Localizations.localeOf(context).languageCode == 'ro';

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final active = await _db.getSetting('workspace_share_active') == '1';
    final name = await _db.getSetting('workspace_name');
    final id = await _db.getSetting('workspace_share_id');
    _person.text = await _db.getParticipantName() ?? '';
    if (!mounted) return;
    setState(() { _workspaceName = active ? (name ?? 'Worklio') : null; _workspaceId = active ? id : null; _loading = false; });
  }

  Future<void> _language(String code) async {
    PlanlyLocale.current.value = Locale(code);
    await _db.saveSetting('app_language', code);
    if (mounted) setState(() {});
  }

  Future<void> _open() async {
    if (mounted) Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const PlannerHomePage()));
  }

  Future<void> _create() async {
    final team = _team.text.trim(), person = _person.text.trim();
    if (team.isEmpty || person.isEmpty || _busy) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_ro ? 'Completează numele echipei și numele tău.' : 'Enter a team name and your name.')));
      return;
    }
    setState(() => _busy = true);
    try {
      await _db.saveParticipantName(person);
      await _db.saveSetting('workspace_name', team);
      await _db.saveSetting('workspace_slug', _slug.text.trim());
      final id = await _db.getOrCreateWorkspaceShareId();
      await _db.prepareWorkspaceOwnerShare();
      final relay = await _db.getSetting('signaling_url') ?? defaultWorklioRelayUrl;
      await _db.saveSetting('signaling_url', relay);
      await WorkspaceSyncService.instance.connect(database: _db, signalingUrl: relay, workspaceId: id);
      if (mounted) await _open();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text((_ro ? 'Eroare la creare: ' : 'Creation error: ') + e.toString())));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _joinWorkspace() async {
    final raw = _join.text.trim();
    if (raw.isEmpty || _busy) return;
    Uri? invite;
    try {
      final parsed = Uri.parse(raw);
      invite = (parsed.scheme == 'worklio' || parsed.scheme == 'planly' || (parsed.hasScheme && parsed.host.isNotEmpty))
        ? parsed
        : Uri(scheme:'worklio', host:'join', pathSegments:[raw.replaceFirst(RegExp(r'^#'), '')], queryParameters:{'kind':'workspace'});
    } catch (_) {}
    if (invite == null || invite.pathSegments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_ro ? 'Link sau cod invalid.' : 'Invalid link or code.')));
      return;
    }
    final id = invite.pathSegments.last;
    if (id.length < 20 || id.length > 80 || !id.split('').every((ch) => RegExp(r'[A-Za-z0-9_-]').hasMatch(ch))) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_ro ? 'Cod invalid.' : 'Invalid workspace code.')));
      return;
    }
    setState(() => _busy = true);
    try {
      if (_person.text.trim().isNotEmpty) await _db.saveParticipantName(_person.text.trim());
      final relay = invite.queryParameters['relay'];
      if (relay != null) {
        final u = Uri.tryParse(relay);
        if (u != null && u.scheme == 'https' && u.host.isNotEmpty) await _db.saveSetting('signaling_url', u.scheme + '://' + u.authority);
      }
      await _db.activateWorkspaceMembership(id);
      await _db.saveSetting('workspace_name', _ro ? 'Spațiu partajat' : 'Shared workspace');
      final endpoint = await _db.getSetting('signaling_url') ?? defaultWorklioRelayUrl;
      await WorkspaceSyncService.instance.connect(database: _db, signalingUrl: endpoint, workspaceId: id);
      if (mounted) await _open();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text((_ro ? 'Eroare la conectare: ' : 'Connection error: ') + e.toString())));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Widget _card(Widget child) => Card(
    color: Colors.white, elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: Color(0xFFE2E4EB))),
    child: Padding(padding: const EdgeInsets.all(18), child: child),
  );

  InputDecoration _field(String hint) => InputDecoration(
    hintText: hint, filled: true, fillColor: const Color(0xFFF5F6FA),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE1E3EA))),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE1E3EA))),
  );

  Widget _action(String label, VoidCallback? callback) => DecoratedBox(
    decoration: BoxDecoration(gradient: const LinearGradient(colors:[Color(0xFF5850ED),Color(0xFF09B7B0)]), borderRadius: BorderRadius.circular(15)),
    child: ElevatedButton(onPressed: callback, style: ElevatedButton.styleFrom(backgroundColor:Colors.transparent,foregroundColor:Colors.white,shadowColor:Colors.transparent,padding:const EdgeInsets.symmetric(horizontal:18,vertical:17),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15))), child:Text(label,style:const TextStyle(fontWeight:FontWeight.w700))),
  );

  @override
  void dispose() { _team.dispose(); _slug.dispose(); _person.dispose(); _join.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final strings = AppStrings.of(context);
    return Scaffold(body: SafeArea(child: _loading ? const Center(child:CircularProgressIndicator()) : LayoutBuilder(builder:(context,box) {
      final wide = box.maxWidth > 620;
      return Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:760),child:ListView(
        padding:EdgeInsets.fromLTRB(wide?28:20,24,wide?28:20,32),
        children:[
          Row(children:[
            const WorklioLogoMark(size:62), const SizedBox(width:14),
            const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text('Worklio',style:TextStyle(fontSize:28,fontWeight:FontWeight.w800,color:Color(0xFF20212B))),
              SizedBox(height:3),Text('Work together, no account needed',style:TextStyle(fontSize:14,color:Color(0xFF777B88))),
            ])),
            PopupMenuButton<String>(tooltip:_ro?'Alege limba':'Choose language',onSelected:_language,
              itemBuilder:(_)=>PlanlyLocale.supported.map((l)=>PopupMenuItem(value:l.languageCode,child:Text(_names[l.languageCode]??l.languageCode))).toList(),
              child:Container(padding:const EdgeInsets.symmetric(horizontal:14,vertical:13),decoration:BoxDecoration(color:const Color(0xFFF7F7FA),border:Border.all(color:const Color(0xFFE2E4EB)),borderRadius:BorderRadius.circular(15)),child:Row(mainAxisSize:MainAxisSize.min,children:[Text(_names[lang]??'English'),const Icon(Icons.keyboard_arrow_down,size:18)]))),
          ]),
          const SizedBox(height:24),
          _card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(_ro?'Spațiu de lucru nou':'New workspace',style:const TextStyle(fontSize:22,fontWeight:FontWeight.w800)),
            const SizedBox(height:18),
            TextField(controller:_team,decoration:_field(_ro?'Numele echipei':'Team name')),
            const SizedBox(height:12),
            Row(children:[Expanded(child:TextField(controller:_slug,decoration:_field(_ro?'Link personalizat (opțional)':'Custom link (optional)'))),const SizedBox(width:10),_action(_ro?'Creează':'Create',_busy?null:_create)]),
            const SizedBox(height:12),
            TextField(controller:_person,decoration:_field(_ro?'Numele tău':'Your name')),
          ])),
          const SizedBox(height:18),
          _card(Row(children:[Expanded(child:TextField(controller:_join,decoration:_field(_ro?'Introdu linkul sau codul primit':'Paste the link or code you received'),onSubmitted:(_)=>_joinWorkspace())),const SizedBox(width:10),_action(_ro?'Intră':'Join',_busy?null:_joinWorkspace)])),
          const SizedBox(height:18),
          _card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(_ro?'Spațiile tale de lucru':'Your workspaces',style:const TextStyle(fontSize:22,fontWeight:FontWeight.w800)),
            const SizedBox(height:14),
            if(_workspaceId==null) Padding(padding:const EdgeInsets.symmetric(vertical:12),child:Text(_ro?'Spațiile de lucru create sau accesate vor apărea aici.':'Workspaces you create or join will appear here.',style:const TextStyle(color:Color(0xFF777B88))))
            else Row(children:[
              Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text(_workspaceName??'Worklio',style:const TextStyle(fontSize:18,fontWeight:FontWeight.w800)),
                Text('#'+_workspaceId!.substring(0,_workspaceId!.length>8?8:_workspaceId!.length),style:const TextStyle(color:Color(0xFF777B88))),
              ])),
              OutlinedButton(onPressed:_open,style:OutlinedButton.styleFrom(padding:const EdgeInsets.symmetric(horizontal:20,vertical:16),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15))),child:Text(_ro?'Deschide':'Open')),
            ]),
          ])),
          const SizedBox(height:22),
          Wrap(alignment:WrapAlignment.center,spacing:8,children:[
            TextButton(onPressed:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>const LegalDocumentPage(privacy:false))),child:Text(strings.t('terms'))),
            const Text('·'),
            TextButton(onPressed:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>const LegalDocumentPage(privacy:true))),child:Text(strings.t('privacy'))),
          ]),
          if(_busy) const Padding(padding:EdgeInsets.only(top:12),child:Center(child:CircularProgressIndicator())),
        ],
      )));
    })));
  }
}

class PlannerHomePage extends StatefulWidget {
  const PlannerHomePage({super.key});

  @override
  State<PlannerHomePage> createState() => _PlannerHomePageState();
}

class _PlannerHomePageState extends State<PlannerHomePage> {
  final _database = TaskDatabase.instance;
  List<PlanlyTask> _tasks = [];
  bool _isLoading = true;
  List<Map<String, Object?>> _sharedProjects = [];
  int _selectedTab = 0;
  String _taskSearch = '';
  String _taskFilter = 'all';
  bool _showKanban = false;
  DateTime _visibleMonth = DateUtils.dateOnly(DateTime.now());
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());
  StreamSubscription<void>? _databaseChanges;
  StreamSubscription<void>? _remoteDatabaseChanges;

  @override
  void initState() {
    super.initState();
    _databaseChanges = _database.changes.listen((_) {
      unawaited(_loadTasks());
      unawaited(_loadSharedProjects());
    });
    _remoteDatabaseChanges = _database.remoteChanges.listen((_) {
      unawaited(_loadTasks());
      unawaited(_loadSharedProjects());
    });
    _initializeNotifications();
    unawaited(_restoreWorkspaceConnection());
    _loadTasks();
    _loadSharedProjects();
  }

  Future<void> _restoreWorkspaceConnection() async {
    if (await _database.getSetting('workspace_share_active') != '1') return;
    final workspaceId = await _database.getOrCreateWorkspaceShareId();
    final relay = await _database.getSetting('signaling_url') ?? defaultWorklioRelayUrl;
    if (relay.isEmpty) return;
    try {
      await WorkspaceSyncService.instance.connect(
        database: _database,
        signalingUrl: relay,
        workspaceId: workspaceId,
      );
    } catch (error) {
      debugPrint('Worklio workspace reconnect failed: $error');
    }
  }

  Future<void> _initializeNotifications() async {
    try {
      await NotificationService.instance.initialize();
      final tasks = await _database.getTasks();
      for (final task in tasks) {
        if (!task.isDone &&
            task.id != null &&
            task.reminderAt != null &&
            task.reminderAt!.isAfter(DateTime.now())) {
          await NotificationService.instance.scheduleReminder(
            id: task.id!,
            taskTitle: task.title,
            reminderAt: task.reminderAt!,
          );
        }
      }
    } catch (error) {
      // The planner remains usable if notification permission is unavailable.
    }
  }

  Future<void> _loadTasks() async {
    try {
      final tasks = await _database.getTasks();
      if (!mounted) return;
      setState(() {
        _tasks = tasks;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load tasks: $error')),
      );
    }
  }

  Future<void> _addTask() async {
    final isRo = Localizations.localeOf(context).languageCode == 'ro';
    final titleController = TextEditingController();
    final assigneeController = TextEditingController();
    final categoryController = TextEditingController();
    var selectedPriority = 'normal';
    var selectedRecurrence = 'none';
    final details = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isRo ? 'Sarcină nouă' : 'New task'),
        content: StatefulBuilder(
          builder: (context, updateDialog) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: isRo ? 'Sarcină' : 'Task', hintText: isRo ? 'Ce trebuie făcut?' : 'What needs to be done?'),
                  onChanged: (_) => updateDialog(() {}),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: assigneeController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(labelText: isRo ? 'Responsabil (opțional)' : 'Assigned to (optional)', hintText: isRo ? 'Persoana responsabilă' : 'Person responsible'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: categoryController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: isRo ? 'Categorie (opțional)' : 'Category (optional)', hintText: isRo ? 'Serviciu, Acasă, Personal...' : 'Work, Home, Personal...'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedPriority,
                  decoration: InputDecoration(labelText: isRo ? 'Prioritate' : 'Priority'),
                  items: [
                    DropdownMenuItem(value: 'low', child: Text(isRo ? 'Scăzută' : 'Low')),
                    DropdownMenuItem(value: 'normal', child: Text(isRo ? 'Normală' : 'Normal')),
                    DropdownMenuItem(value: 'high', child: Text(isRo ? 'Ridicată' : 'High')),
                    DropdownMenuItem(value: 'urgent', child: Text(isRo ? 'Urgentă' : 'Urgent')),
                  ],
                  onChanged: (value) => updateDialog(() => selectedPriority = value ?? 'normal'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedRecurrence,
                  decoration: InputDecoration(labelText: isRo ? 'Repetare' : 'Repeat'),
                  items: [
                    DropdownMenuItem(value: 'none', child: Text(isRo ? 'Nu se repetă' : 'Does not repeat')),
                    DropdownMenuItem(value: 'daily', child: Text(isRo ? 'Zilnic' : 'Every day')),
                    DropdownMenuItem(value: 'weekly', child: Text(isRo ? 'Săptămânal' : 'Every week')),
                    DropdownMenuItem(value: 'monthly', child: Text(isRo ? 'Lunar' : 'Every month')),
                  ],
                  onChanged: (value) => updateDialog(() => selectedRecurrence = value ?? 'none'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(AppStrings.of(context).t('cancel'))),
          FilledButton(
            onPressed: titleController.text.trim().isEmpty
                ? null
                : () => Navigator.pop(context, {
                    'title': titleController.text.trim(),
                    'assignedTo': assigneeController.text.trim(),
                    'category': categoryController.text.trim(),
                    'priority': selectedPriority,
                    'recurrence': selectedRecurrence,
                  }),
            child: Text(isRo ? 'Continuă' : 'Continue'),
          ),
        ],
      ),
    );
    titleController.dispose();
    assigneeController.dispose();
    categoryController.dispose();

    final title = details?['title'] ?? '';
    if (title.isEmpty || !mounted) return;
    final assignedTo = (details?['assignedTo'] ?? '').trim();
    final category = (details?['category'] ?? '').trim();
    final priority = details?['priority'] ?? 'normal';
    final recurrence = details?['recurrence'] ?? 'none';

    final shouldSchedule = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isRo ? 'Programezi sarcina?' : 'Schedule this task?'),
        content: Text(isRo
            ? 'Poți selecta simultan toate zilele în care trebuie realizată sarcina.'
            : 'Select all dates for this task in one calendar.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(isRo ? 'Fără dată' : 'No date'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(isRo ? 'Alege zilele' : 'Choose dates'),
          ),
        ],
      ),
    ) ?? false;

    final dueDates = shouldSchedule
        ? (await showWorklioMultiDatePicker(
              context: context,
              initialDate: _selectedDate,
              initiallySelected: <DateTime>[_selectedDate],
              isRomanian: isRo,
            ) ?? <DateTime>[])
        : <DateTime>[];

    DateTime? recurrenceEnd;
    if (recurrence != 'none' && dueDates.isNotEmpty) {
      final starts = List<DateTime>.from(dueDates);
      dueDates.clear();
      final latestStart = starts.reduce((a, b) => a.isAfter(b) ? a : b);
      final end = DateUtils.dateOnly(latestStart.add(const Duration(days: 90)));
      for (final start in starts) {
        var current = DateUtils.dateOnly(start);
        while (!current.isAfter(end)) {
          if (!dueDates.any((item) => DateUtils.isSameDay(item, current))) {
            dueDates.add(current);
          }
          if (recurrence == 'daily') {
            current = current.add(const Duration(days: 1));
          } else if (recurrence == 'weekly') {
            current = current.add(const Duration(days: 7));
          } else {
            final nextYear = current.month == 12 ? current.year + 1 : current.year;
            final nextMonthNumber = current.month == 12 ? 1 : current.month + 1;
            final lastDayOfNextMonth = DateUtils.getDaysInMonth(
              nextYear,
              nextMonthNumber,
            );
            current = DateTime(
              nextYear,
              nextMonthNumber,
              current.day.clamp(1, lastDayOfNextMonth).toInt(),
            );
          }
        }
      }
      dueDates.sort();
      recurrenceEnd = end;
    }

    DateTime? reminderAt;
    if (dueDates.isNotEmpty && mounted) {
      final wantsReminder = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(isRo ? 'Setezi un memento?' : 'Set a reminder?'),
          content: Text(isRo ? 'Alege ora pentru prima zi programată.' : 'Choose a time for the first scheduled day.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(isRo ? 'Fără memento' : 'No reminder')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(isRo ? 'Alege ora' : 'Choose time')),
          ],
        ),
      );
      if (wantsReminder == true && mounted) {
        final reminderTime = await showTimePicker(
          context: context,
          initialTime: const TimeOfDay(hour: 9, minute: 0),
        );
        if (reminderTime != null) {
          final firstDate = dueDates.first;
          final candidate = DateTime(firstDate.year, firstDate.month, firstDate.day,
              reminderTime.hour, reminderTime.minute);
          if (candidate.isAfter(DateTime.now())) {
            reminderAt = candidate;
          } else if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(isRo ? 'Alege o oră viitoare pentru memento.' : 'Choose a future reminder time.')),
            );
          }
        }
      }
    }

    final task = await _database.addTask(
      title,
      dueDates: dueDates,
      reminderAt: reminderAt,
      assignedTo: assignedTo.isEmpty ? null : assignedTo,
      category: category,
      priority: priority,
      recurrence: recurrence,
      recurrenceEnd: recurrenceEnd,
    );
    if (task.id != null && task.reminderAt != null) {
      final permissionGranted = await NotificationService.instance.requestPermission();
      if (permissionGranted) {
        await NotificationService.instance.scheduleReminder(
          id: task.id!,
          taskTitle: task.title,
          reminderAt: task.reminderAt!,
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(isRo ? 'Activează notificările în setările telefonului pentru a primi mementouri.' : 'Enable notifications in your device settings to receive reminders.')),
        );
      }
    }
    if (!mounted) return;
    setState(() {
      _tasks.insert(0, task);
      if (dueDates.isNotEmpty) {
        _selectedDate = dueDates.first;
        _visibleMonth = DateTime(dueDates.first.year, dueDates.first.month);
        _selectedTab = 1;
      }
    });
  }

  Future<void> _editTask(PlanlyTask task) async {
    final isRo = Localizations.localeOf(context).languageCode == 'ro';
    final titleController = TextEditingController(text: task.title);
    final assigneeController = TextEditingController(text: task.assignedTo ?? '');
    final categoryController = TextEditingController(text: task.category);
    var priority = task.priority;
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, updateDialog) => AlertDialog(
          title: Text(isRo ? 'Editează sarcina' : 'Edit task'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: isRo ? 'Denumire' : 'Task title'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: assigneeController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(labelText: isRo ? 'Responsabil' : 'Assigned to'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: categoryController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: isRo ? 'Categorie' : 'Category'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: priority,
                  decoration: InputDecoration(labelText: isRo ? 'Prioritate' : 'Priority'),
                  items: [
                    DropdownMenuItem(value: 'low', child: Text(isRo ? 'Scăzută' : 'Low')),
                    DropdownMenuItem(value: 'normal', child: Text(isRo ? 'Normală' : 'Normal')),
                    DropdownMenuItem(value: 'high', child: Text(isRo ? 'Ridicată' : 'High')),
                    DropdownMenuItem(value: 'urgent', child: Text(isRo ? 'Urgentă' : 'Urgent')),
                  ],
                  onChanged: (value) => updateDialog(() => priority = value ?? 'normal'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(isRo ? 'Anulează' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, {
                'title': titleController.text.trim(),
                'assignedTo': assigneeController.text.trim(),
                'category': categoryController.text.trim(),
                'priority': priority,
              }),
              child: Text(isRo ? 'Salvează' : 'Save'),
            ),
          ],
        ),
      ),
    );
    titleController.dispose();
    assigneeController.dispose();
    categoryController.dispose();
    if (result == null || !mounted) return;
    final title = result['title'] ?? '';
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isRo ? 'Denumirea nu poate fi goală.' : 'Task title cannot be empty.')),
      );
      return;
    }
    final updated = task.copyWith(
      title: title,
      assignedTo: result['assignedTo'],
      clearAssignedTo: (result['assignedTo'] ?? '').isEmpty,
      category: result['category'] ?? '',
      priority: result['priority'] ?? task.priority,
    );
    await _database.updateTask(updated);
    if (!mounted) return;
    setState(() {
      _tasks = _tasks.map((item) => item.id == task.id ? updated : item).toList();
    });
  }

  Future<void> _toggleTask(PlanlyTask task, bool isDone) async {
    final actor = await _database.getParticipantName() ?? 'You';
    await _database.setTaskDone(task, isDone, actor: actor);
    if (task.id != null) {
      if (isDone) {
        await NotificationService.instance.cancelReminder(task.id!);
      } else if (task.reminderAt != null) {
        await NotificationService.instance.scheduleReminder(
          id: task.id!,
          taskTitle: task.title,
          reminderAt: task.reminderAt!,
        );
      }
    }
    if (!mounted) return;
    await _loadTasks();
  }

  Future<void> _toggleTaskDate(PlanlyTask task, DateTime date, bool isDone) async {
    final actor = await _database.getParticipantName() ?? 'You';
    await _database.setTaskDateDone(task, date, isDone, actor: actor);
    if (!mounted) return;
    await _loadTasks();
  }

  Future<void> _deleteTask(PlanlyTask task) async {
    if (task.id == null) return;
    await _database.deleteTask(task.id!);
    await NotificationService.instance.cancelReminder(task.id!);
    if (!mounted) return;
    setState(() => _tasks.removeWhere((item) => item.id == task.id));
  }

  String _dateLabel(DateTime date) {
    final isRo = Localizations.localeOf(context).languageCode == 'ro';
    const monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const monthsRo = ['Ian', 'Feb', 'Mar', 'Apr', 'Mai', 'Iun', 'Iul', 'Aug', 'Sep', 'Oct', 'Noi', 'Dec'];
    final months = isRo ? monthsRo : monthsEn;
    return '${months[date.month - 1]} ${date.day}';
  }

  String _monthLabel(DateTime date) {
    final isRo = Localizations.localeOf(context).languageCode == 'ro';
    const monthsEn = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    const monthsRo = ['Ianuarie', 'Februarie', 'Martie', 'Aprilie', 'Mai', 'Iunie', 'Iulie', 'August', 'Septembrie', 'Octombrie', 'Noiembrie', 'Decembrie'];
    final months = isRo ? monthsRo : monthsEn;
    return '${months[date.month - 1]} ${date.year}';
  }

  Widget _buildTaskCard(PlanlyTask task) {
    final isRo = Localizations.localeOf(context).languageCode == 'ro';
    final dates = task.scheduledDates;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      color: task.isDone ? const Color(0xFFF4F5FA) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Column(
        children: [
          ListTile(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => TaskDetailsPage(task: task),
            )),
            title: Text(task.title, style: TextStyle(
              fontWeight: FontWeight.w700,
              decoration: task.isDone ? TextDecoration.lineThrough : null,
              color: task.isDone ? Colors.grey : null,
            )),
            subtitle: (task.assignedTo == null || task.assignedTo!.trim().isEmpty) &&
                    (task.createdBy == null || task.createdBy!.trim().isEmpty) &&
                    task.category.isEmpty && task.priority == 'normal' && task.recurrence == 'none'
                ? null
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (task.createdBy != null && task.createdBy!.trim().isNotEmpty)
                        Text('${isRo ? 'Adăugată de' : 'Added by'}: ${task.createdBy}'),
                      if (task.assignedTo != null && task.assignedTo!.trim().isNotEmpty)
                        Text('${isRo ? 'Responsabil' : 'Assigned to'}: ${task.assignedTo}'),
                      if (task.category.isNotEmpty) Text('${isRo ? 'Categorie' : 'Category'}: ${task.category}'),
                      Text('${isRo ? 'Prioritate' : 'Priority'}: ${task.priority[0].toUpperCase()}${task.priority.substring(1)}'),
                      if (task.recurrence != 'none')
                        Text('${isRo ? 'Repetare' : 'Repeats'}: ${task.recurrence} ${isRo ? 'până la' : 'until'} ${task.recurrenceEnd == null ? (isRo ? 'plan pe 90 de zile' : '90-day plan') : _dateLabel(task.recurrenceEnd!)}'),
                    ],
                  ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: Localizations.localeOf(context).languageCode == 'ro' ? 'Editează' : 'Edit task',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _editTask(task),
                ),
                IconButton(
                  tooltip: Localizations.localeOf(context).languageCode == 'ro' ? 'Șterge' : 'Delete task',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _deleteTask(task),
                ),
              ],
            ),
          ),
          if (dates.isEmpty)
            CheckboxListTile(
              dense: true,
              value: task.isDone,
              onChanged: (value) => _toggleTask(task, value ?? false),
              title: Text(isRo ? 'Finalizată' : 'Completed'),
              subtitle: task.isDone && task.completedByDates['__task__'] != null
                  ? Text('${isRo ? 'Finalizată de' : 'Completed by'}: ${task.completedByDates['__task__']}')
                  : null,
              controlAffinity: ListTileControlAffinity.leading,
            )
          else
            ...dates.map((date) => CheckboxListTile(
              dense: true,
              value: task.isScheduledDateDone(date),
              onChanged: (value) => _toggleTaskDate(task, date, value ?? false),
              title: Text(_dateLabel(date)),
              controlAffinity: ListTileControlAffinity.leading,
              subtitle: task.isScheduledDateDone(date)
                  ? Text('${isRo ? 'Finalizată de' : 'Completed by'}: ${task.completedByDates['${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}'] ?? 'You'}')
                  : Text(isRo ? 'Bifează separat această zi' : 'Mark this day separately'),
            )),
        ],
      ),
    );
  }

  Widget _kanbanColumn(String title, List<PlanlyTask> tasks, Color tint) {
    return SizedBox(
      width: 285,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
              child: Row(
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: Colors.white,
                    child: Text('${tasks.length}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            if (tasks.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Nothing here yet', style: TextStyle(color: Colors.black54)),
              )
            else
              ...tasks.map(_buildTaskCard),
          ],
        ),
      ),
    );
  }

  Widget _dashboardMetric(String label, String value, IconData icon, Color background, Color foreground) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: foreground, size: 19),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(color: foreground, fontSize: 22, fontWeight: FontWeight.w800)),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: foreground, fontSize: 11, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildTasksPage() {
    final isRo = Localizations.localeOf(context).languageCode == 'ro';
    final completed = _tasks.where((task) => task.isDone).length;
    final today = DateUtils.dateOnly(DateTime.now());
    final dueToday = _tasks.where((task) => !task.isDone && task.scheduledDates.any((date) => DateUtils.isSameDay(date, today))).length;
    final overdue = _tasks.where((task) => !task.isDone && task.scheduledDates.any((date) => DateUtils.dateOnly(date).isBefore(today))).length;
    final urgent = _tasks.where((task) => !task.isDone && (task.priority == 'urgent' || task.priority == 'high')).length;
    final visibleTasks = _tasks.where((task) {
      final query = _taskSearch.trim().toLowerCase();
      final matchesQuery = query.isEmpty || task.title.toLowerCase().contains(query) ||
          task.category.toLowerCase().contains(query) ||
          (task.assignedTo ?? '').toLowerCase().contains(query);
      final matchesFilter = _taskFilter == 'all' ||
          (_taskFilter == 'open' && !task.isDone) ||
          (_taskFilter == 'done' && task.isDone);
      return matchesQuery && matchesFilter;
    }).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
      children: [
        Text(
          AppStrings.of(context).t('your_day'),
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                letterSpacing: 1.4,
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          AppStrings.of(context).t('make_room'),
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.08,
              ),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF397BFF), Color(0xFF6555E8), Color(0xFFB04DDE)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.of(context).t('your_progress'),
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      AppStrings.of(context).t('tasks_completed').replaceAll('{done}', '$completed').replaceAll('{total}', '${_tasks.length}'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _tasks.isEmpty ? 0 : completed / _tasks.length,
                        minHeight: 7,
                        backgroundColor: Colors.white30,
                        valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 38),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: _dashboardMetric(isRo ? 'Astăzi' : 'Due today', dueToday.toString(), Icons.today_rounded, const Color(0xFFEAF1FF), const Color(0xFF3868D8))),
            const SizedBox(width: 9),
            Expanded(child: _dashboardMetric(isRo ? 'Întârziate' : 'Overdue', overdue.toString(), Icons.warning_amber_rounded, const Color(0xFFFFEEEE), const Color(0xFFD84B55))),
            const SizedBox(width: 9),
            Expanded(child: _dashboardMetric(isRo ? 'Prioritare' : 'Priority', urgent.toString(), Icons.bolt_rounded, const Color(0xFFFFF4E5), const Color(0xFFCA7A19))),
          ],
        ),
        const SizedBox(height: 22),
        TextField(
          onChanged: (value) => setState(() => _taskSearch = value),
          decoration: InputDecoration(
            hintText: isRo ? 'Caută sarcini, categorii sau persoane' : 'Search tasks, categories or people',
            prefixIcon: Icon(Icons.search_rounded),
            suffixIcon: Icon(Icons.tune_rounded),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(label: Text(isRo ? 'Toate' : 'All'), selected: _taskFilter == 'all', onSelected: (_) => setState(() => _taskFilter = 'all')),
            ChoiceChip(label: Text(isRo ? 'De făcut' : 'To do'), selected: _taskFilter == 'open', onSelected: (_) => setState(() => _taskFilter = 'open')),
            ChoiceChip(label: Text(isRo ? 'Finalizate' : 'Completed'), selected: _taskFilter == 'done', onSelected: (_) => setState(() => _taskFilter = 'done')),
          ],
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isRo ? 'Sarcinile mele' : 'My tasks',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            IconButton(
              tooltip: _showKanban ? 'List view' : 'Board view',
              onPressed: () => setState(() => _showKanban = !_showKanban),
              icon: Icon(_showKanban ? Icons.view_agenda_rounded : Icons.view_kanban_rounded),
            ),
            TextButton.icon(
              onPressed: _addTask,
              icon: const Icon(Icons.add, size: 18),
              label: Text(isRo ? 'Adaugă' : 'Add new'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_tasks.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: Text('No tasks yet. Add your first one!')),
          )
        else if (visibleTasks.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: Text('No tasks match your search or filter.')),
          )
        else if (_showKanban)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _kanbanColumn(isRo ? 'De făcut' : 'To do', visibleTasks.where((task) => !task.isDone).toList(), const Color(0xFFEAF1FF)),
                const SizedBox(width: 12),
                _kanbanColumn(isRo ? 'Finalizate' : 'Completed', visibleTasks.where((task) => task.isDone).toList(), const Color(0xFFE9F8F0)),
              ],
            ),
          )
        else
          ...visibleTasks.map(_buildTaskCard),
        const SizedBox(height: 18),
        Text(
          'Plan together',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 10),
        Card(
          elevation: 0,
          color: const Color(0xFFE9EDFF),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.group_outlined),
            ),
            title: const Text('Shared lists', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Plan with friends, family or your team'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => setState(() => _selectedTab = 2),
          ),
        ),
      ],
    );
  }

  Widget _buildCalendarPage() {
    final isRo = Localizations.localeOf(context).languageCode == 'ro';
    final firstDay = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth = DateUtils.getDaysInMonth(_visibleMonth.year, _visibleMonth.month);
    final mondayOffset = firstDay.weekday - 1;
    final cellCount = ((mondayOffset + daysInMonth + 6) ~/ 7) * 7;
    final selectedTasks = _tasks.where((task) {
      return task.scheduledDates.any((date) => DateUtils.isSameDay(date, _selectedDate));
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      children: [
        Text(
          isRo ? 'PROGRAMUL TĂU' : 'YOUR SCHEDULE',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                letterSpacing: 1.4,
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          AppStrings.of(context).t('calendar'),
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 20),
        Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => setState(() {
                        _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month - 1);
                      }),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text(
                      _monthLabel(_visibleMonth),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    IconButton(
                      onPressed: () => setState(() {
                        _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1);
                      }),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: (isRo ? ['L', 'M', 'M', 'J', 'V', 'S', 'D'] : ['M', 'T', 'W', 'T', 'F', 'S', 'S']).map((day) => Expanded(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(day, style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  )).toList(),
                ),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: cellCount,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 5,
                    crossAxisSpacing: 5,
                  ),
                  itemBuilder: (context, index) {
                    final dayNumber = index - mondayOffset + 1;
                    if (dayNumber < 1 || dayNumber > daysInMonth) {
                      return const SizedBox.shrink();
                    }
                    final date = DateTime(_visibleMonth.year, _visibleMonth.month, dayNumber);
                    final isSelected = DateUtils.isSameDay(date, _selectedDate);
                    final isToday = DateUtils.isSameDay(date, DateTime.now());
                    final hasTasks = _tasks.any((task) =>
                      task.scheduledDates.any((scheduled) => DateUtils.isSameDay(scheduled, date)));
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _selectedDate = date),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected ? Theme.of(context).colorScheme.primary : null,
                          borderRadius: BorderRadius.circular(12),
                          border: isToday && !isSelected
                              ? Border.all(color: Theme.of(context).colorScheme.primary)
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$dayNumber',
                              style: TextStyle(
                                fontWeight: isSelected || isToday ? FontWeight.w800 : FontWeight.w500,
                                color: isSelected ? Colors.white : null,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: hasTasks
                                    ? (isSelected ? Colors.white : Theme.of(context).colorScheme.primary)
                                    : Colors.transparent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _dateLabel(_selectedDate) + ' · ' + _monthLabel(_selectedDate),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            TextButton.icon(
              onPressed: _addTask,
              icon: const Icon(Icons.add, size: 18),
              label: Text(AppStrings.of(context).t('add_task')),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (selectedTasks.isEmpty)
          Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Center(child: Text(AppStrings.of(context).t('no_tasks_today'))),
            ),
          )
        else
          ...selectedTasks.map(_buildTaskCard),
      ],
    );
  }

  Future<void> _loadSharedProjects() async {
    try {
      final projects = await _database.getSharedProjects();
      if (!mounted) return;
      setState(() => _sharedProjects = projects);
    } catch (_) {
      // Personal planning remains available if project storage fails.
    }
  }

  Future<void> _createSharedProject() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.of(context).t('new_shared_project')),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: AppStrings.of(context).t('project_name')),
          textCapitalization: TextCapitalization.sentences,
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(AppStrings.of(context).t('cancel'))),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(AppStrings.of(context).t('create')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty) return;
    await _database.addSharedProject(name);
    await _loadSharedProjects();
  }

  Future<void> _shareCompletePlan() async {
    var relay = await _database.getSetting('signaling_url');
    if (relay == null || relay.isEmpty) {
      relay = defaultWorklioRelayUrl;
      await _database.saveSetting('signaling_url', relay);
    }
    final workspaceId = await _database.getOrCreateWorkspaceShareId();
    await _database.prepareWorkspaceOwnerShare();
    try {
      await WorkspaceSyncService.instance.connect(
        database: _database,
        signalingUrl: relay,
        workspaceId: workspaceId,
      );
      if (!mounted) return;
      final link = Uri(
        scheme: 'worklio',
        host: 'join',
        pathSegments: [workspaceId],
        queryParameters: {'kind': 'workspace', 'relay': relay},
      );
      await SharePlus.instance.share(
        ShareParams(text: 'Join my complete Worklio workspace: $link'),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Whole-workspace sharing is active. Keep an internet connection while collaborating.')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not start workspace sharing: $error')),
      );
    }
  }

  Future<void> _editParticipantName() async {
    final isRo = Localizations.localeOf(context).languageCode == 'ro';
    final controller = TextEditingController(
      text: await _database.getParticipantName() ?? '',
    );
    if (!mounted) {
      controller.dispose();
      return;
    }
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isRo ? 'Numele tău' : 'Your display name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: isRo ? 'Cum te vor vedea ceilalți?' : 'How should others see you?',
          ),
          onSubmitted: (value) => Navigator.pop(dialogContext, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(isRo ? 'Anulează' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: Text(isRo ? 'Salvează' : 'Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.trim().isEmpty) return;
    await _database.saveParticipantName(name.trim());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(isRo ? 'Numele a fost salvat.' : 'Your name has been saved.')),
    );
  }
  Future<void> _showLanguagePicker() async {
    const languageNames = <String, String>{
      'ro': 'Română',
      'en': 'English',
      'es': 'Español',
      'de': 'Deutsch',
      'fr': 'Français',
      'it': 'Italiano',
      'tr': 'Türkçe',
      'pt': 'Português',
    };
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppStrings.of(context).t('language')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: PlanlyLocale.supported.map((locale) {
            final code = locale.languageCode;
            final isSelected = PlanlyLocale.current.value.languageCode == code;
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(languageNames[code] ?? code),
              trailing: isSelected ? const Icon(Icons.check_circle, color: Color(0xFF5264F5)) : null,
              onTap: () => Navigator.pop(dialogContext, code),
            );
          }).toList(),
        ),
      ),
    );
    if (selected == null || !mounted) return;
    PlanlyLocale.current.value = Locale(selected);
    await _database.saveSetting('app_language', selected);
  }

  Future<void> _configureSignaling() async {
    final current = await _database.getSetting('signaling_url') ?? defaultWorklioRelayUrl;
    final controller = TextEditingController(text: current);
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Connection service'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Enter the HTTPS address of the Worklio connection service. It forwards connection setup only; project data stays on devices. If you do not have this address yet, deploy the “Deploy Planly signaling” workflow in GitHub Actions after adding CLOUDFLARE_API_TOKEN and CLOUDFLARE_ACCOUNT_ID in repository Actions secrets. Then copy the Worker URL from Cloudflare.'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(hintText: 'https://your-worker.workers.dev'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null) return;
    if (value.isEmpty) {
      await _database.saveSetting('signaling_url', '');
      return;
    }
    final uri = Uri.tryParse(value);
    if (uri == null || !['https', 'http'].contains(uri.scheme) || uri.host.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid HTTPS address.')),
      );
      return;
    }
    await _database.saveSetting('signaling_url', '${uri.scheme}://${uri.authority}');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connection service saved on this device.')),
      );
    }
  }

  Widget _buildSharedPage() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      children: [
        Text(AppStrings.of(context).t('together'),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              letterSpacing: 1.4,
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
            )),
        const SizedBox(height: 8),
        Text(AppStrings.of(context).t('shared_projects'),
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text(AppStrings.of(context).t('workspace_description')),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _configureSignaling,
          icon: const Icon(Icons.settings_ethernet),
          label: Text(AppStrings.of(context).t('connection_settings')),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _shareCompletePlan,
          icon: const Icon(Icons.ios_share),
          label: Text(AppStrings.of(context).t('share_workspace')),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _createSharedProject,
          icon: const Icon(Icons.add),
          label: Text(AppStrings.of(context).t('create_project')),
        ),
        const SizedBox(height: 16),
        if (_sharedProjects.isEmpty)
          Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                const Icon(Icons.folder_open_outlined, size: 44),
                const SizedBox(height: 12),
                Text(AppStrings.of(context).t('no_projects'), style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(AppStrings.of(context).t('create_first_project'),
                    textAlign: TextAlign.center),
              ]),
            ),
          )
        else
          ..._sharedProjects.map((project) {
            final id = project['id'] as int;
            return Card(
              elevation: 0,
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.folder_outlined)),
                title: Text(project['name'] as String,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(AppStrings.of(context).t('open_project')),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => SharedProjectPage(
                  database: _database,
                  projectId: id,
                  projectName: project['name'] as String,
                ),
              )),
              trailing: IconButton(
                  tooltip: AppStrings.of(context).t('delete_project'),
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    await _database.deleteSharedProject(id);
                    await _loadSharedProjects();
                  },
                ),
              ),
            );
          }),
      ],
    );
  }

  @override
  void dispose() {
    _databaseChanges?.cancel();
    _remoteDatabaseChanges?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [_buildTasksPage(), _buildCalendarPage(), _buildSharedPage()];
    return Scaffold(
      appBar: AppBar(
        title: Row(mainAxisSize: MainAxisSize.min, children: [const WorklioLogoMark(size: 30), const SizedBox(width: 9), const Text('Worklio', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.5))]),
        actions: [
          IconButton(
            tooltip: Localizations.localeOf(context).languageCode == 'ro' ? 'Schimbă limba' : 'Change language',
            onPressed: _showLanguagePicker,
            icon: const Icon(Icons.language_rounded),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'language') {
                unawaited(_showLanguagePicker());
                return;
              }
              if (value == 'privacy_options') {
                unawaited(_showWorklioPrivacyOptions());
                return;
              }
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => LegalDocumentPage(privacy: value == 'privacy'),
              ));
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'language',
                child: Row(
                  children: [
                    const Icon(Icons.language, size: 20),
                    const SizedBox(width: 10),
                    Text(AppStrings.of(context).t('language')),
                  ],
                ),
              ),
              PopupMenuItem(value: 'privacy', child: Text(AppStrings.of(context).t('privacy'))),
              PopupMenuItem(value: 'terms', child: Text(AppStrings.of(context).t('terms'))),
              if (_privacyOptionsRequired)
                PopupMenuItem(
                  value: 'privacy_options',
                  child: Text(Localizations.localeOf(context).languageCode == 'ro'
                      ? 'Opțiuni de confidențialitate'
                      : 'Privacy options'),
                ),
            ],
            icon: const Icon(Icons.more_vert),
          ),
          IconButton(
            tooltip: Localizations.localeOf(context).languageCode == 'ro' ? 'Numele participantului' : 'Participant name',
            onPressed: _editParticipantName,
            icon: const CircleAvatar(radius: 16, child: Icon(Icons.person_outline, size: 19)),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: _isLoading ? const Center(child: CircularProgressIndicator()) : pages[_selectedTab],
      ),
      floatingActionButton: _selectedTab == 2
          ? null
          : FloatingActionButton(onPressed: _addTask, child: const Icon(Icons.add)),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          NavigationBar(
            selectedIndex: _selectedTab,
            onDestinationSelected: (index) => setState(() => _selectedTab = index),
            destinations: [
              NavigationDestination(icon: const Icon(Icons.check_circle_outline), label: AppStrings.of(context).t('tasks')),
              NavigationDestination(icon: const Icon(Icons.calendar_month_outlined), label: AppStrings.of(context).t('calendar')),
              NavigationDestination(icon: const Icon(Icons.people_outline), label: AppStrings.of(context).t('shared')),
            ],
          ),
          const PlanlyBannerAd(),
        ],
      ),
    );
  }
}


class PlanlyBannerAd extends StatefulWidget {
  const PlanlyBannerAd({super.key});

  @override
  State<PlanlyBannerAd> createState() => _PlanlyBannerAdState();
}

class _PlanlyBannerAdState extends State<PlanlyBannerAd> {
  static const String _productionAdUnitId =
      'ca-app-pub-3370953741753340/4963149611';
  static const String _testAdUnitId =
      'ca-app-pub-3940256099942544/9214589741';
  static const bool _forceTestAds =
      bool.fromEnvironment('ADMOB_TEST_ADS', defaultValue: false);

  BannerAd? _bannerAd;

  String get _adUnitId =>
      (kDebugMode || _forceTestAds) ? _testAdUnitId : _productionAdUnitId;

  @override
  void initState() {
    super.initState();
    _worklioAdsAllowed.addListener(_onAdsPermissionChanged);
    if (Platform.isAndroid && _worklioAdsAllowed.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadBanner());
    }
  }

  void _onAdsPermissionChanged() {
    if (!mounted) return;
    if (_worklioAdsAllowed.value) {
      _loadBanner();
    } else {
      _bannerAd?.dispose();
      setState(() => _bannerAd = null);
    }
  }

  Future<void> _loadBanner() async {
    if (!mounted || !Platform.isAndroid || !_worklioAdsAllowed.value || _bannerAd != null) return;

    const size = AdSize.banner;
    if (!mounted) return;

    final banner = BannerAd(
      adUnitId: _adUnitId,
      request: const AdRequest(),
      size: size,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() => _bannerAd = ad as BannerAd);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('Worklio banner failed to load: $error');
          ad.dispose();
        },
      ),
    );
    unawaited(banner.load());
  }

  @override
  void dispose() {
    _worklioAdsAllowed.removeListener(_onAdsPermissionChanged);
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banner = _bannerAd;
    if (!Platform.isAndroid || banner == null) {
      return const SizedBox.shrink();
    }

    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        color: Colors.white,
        alignment: Alignment.center,
        child: SizedBox(
          width: banner.size.width.toDouble(),
          height: banner.size.height.toDouble(),
          child: AdWidget(ad: banner),
        ),
      ),
    );
  }
}

class SharedProjectPage extends StatefulWidget {
  const SharedProjectPage({
    super.key,
    required this.database,
    required this.projectId,
    required this.projectName,
  });

  final TaskDatabase database;
  final int projectId;
  final String projectName;

  @override
  State<SharedProjectPage> createState() => _SharedProjectPageState();
}

class _SharedProjectPageState extends State<SharedProjectPage> {
  List<Map<String, Object?>> _tasks = [];
  String? _participantName;
  bool _loading = true;
  PlanlyPeerService? _peerService;
  StreamSubscription<Map<String, dynamic>>? _peerMessageSubscription;
  StreamSubscription<String>? _peerEventSubscription;
  StreamSubscription<void>? _workspaceRemoteChanges;
  String _connectionStatus = 'Connecting to project...';

  @override
  void initState() {
    super.initState();
    _workspaceRemoteChanges = widget.database.remoteChanges.listen((_) {
      unawaited(_loadTasks());
    });
    _initialize();
  }

  Future<void> _initialize() async {
    var name = await widget.database.getParticipantName();
    if (name == null || name.trim().isEmpty) {
      name = await _askForName();
      if (name == null || name.trim().isEmpty) {
        if (mounted) setState(() => _loading = false);
        return;
      }
      await widget.database.saveParticipantName(name.trim());
    }
    await _loadTasks();
    if (!mounted) return;
    setState(() {
      _participantName = name!.trim();
      _loading = false;
    });
    await _connectToProject();
  }

  Future<void> _connectToProject() async {
    final endpoint = await widget.database.getSetting('signaling_url') ?? defaultWorklioRelayUrl;
    if (await widget.database.getSetting('signaling_url') == null) {
      await widget.database.saveSetting('signaling_url', defaultWorklioRelayUrl);
    }
    final shareId = await widget.database.getProjectShareId(widget.projectId);
    if (endpoint.isEmpty || shareId == null) {
      if (mounted) setState(() => _connectionStatus = 'Set up the connection service to enable live sharing.');
      return;
    }
    final service = PlanlyPeerService(signalingBaseUrl: endpoint);
    _peerService = service;
    _peerMessageSubscription = service.messages.listen((packet) async {
      if (packet['type'] != 'snapshot' || packet['snapshot'] is! Map) return;
      final snapshot = Map<String, dynamic>.from(packet['snapshot'] as Map);
      final project = snapshot['project'];
      if (project is! Map || project['share_id'] != shareId) return;
      try {
        await widget.database.mergeProjectSnapshot(snapshot);
        await _loadTasks();
      } catch (_) {
        if (mounted) setState(() => _connectionStatus = 'Could not merge a project update.');
      }
    });
    _peerEventSubscription = service.peerEvents.listen((event) {
      if (event.startsWith('data-open:')) {
        unawaited(_broadcastSnapshot());
      } else if (mounted) {
        setState(() => _connectionStatus = event);
      }
    });
    try {
      await service.joinRoom(shareId);
      if (mounted) setState(() => _connectionStatus = 'Connected to invitation room; waiting for peers.');
    } catch (error) {
      if (mounted) setState(() => _connectionStatus = 'Connection unavailable: $error');
    }
  }

  Future<void> _broadcastSnapshot() async {
    final service = _peerService;
    if (service == null) return;
    final snapshot = await widget.database.getProjectSnapshot(widget.projectId);
    if (snapshot != null) {
      await service.sendProjectPacket({'type': 'snapshot', 'snapshot': snapshot});
    }
  }

  Future<bool> _isSignalingServiceAvailable(String relay) async {
    final client = HttpClient();
    try {
      final request = await client.getUrl(Uri.parse('$relay/health'))
          .timeout(const Duration(seconds: 8));
      final response = await request.close().timeout(const Duration(seconds: 8));
      final body = await utf8.decoder.bind(response).join();
      if (response.statusCode != HttpStatus.ok) return false;
      final decoded = jsonDecode(body);
      return decoded is Map && decoded['status'] == 'ok';
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _shareProject() async {
    final shareId = await widget.database.getProjectShareId(widget.projectId);
    if (shareId == null) return;
    var relay = await widget.database.getSetting('signaling_url');
    if (relay == null || relay.isEmpty) {
      relay = defaultWorklioRelayUrl;
      await widget.database.saveSetting('signaling_url', relay);
    }
    if (relay.isEmpty || !mounted) return;
    final serviceAvailable = await _isSignalingServiceAvailable(relay);
    if (!serviceAvailable) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('The connection service is not responding. Check the Worker URL and make sure it has been deployed in Cloudflare.')),
        );
      }
      return;
    }
    final link = Uri(
      scheme: 'worklio',
      host: 'join',
      pathSegments: [shareId],
      queryParameters: {'name': widget.projectName, 'relay': relay},
    );
    try {
      await SharePlus.instance.share(
        ShareParams(text: 'Join my Worklio project: $link'),
      );
    } catch (error) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Invitation link'),
            content: SelectableText(link.toString()),
            actions: [
              TextButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: link.toString()));
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('Copy link'),
              ),
              FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
            ],
          ),
        );
      }
    }
  }

  Future<String?> _askForName() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Your name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'How should others see you?'),
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _loadTasks() async {
    final tasks = await widget.database.getProjectTasks(widget.projectId);
    if (!mounted) return;
    setState(() => _tasks = tasks);
  }

  Future<void> _addTask() async {
    final name = _participantName;
    if (name == null) return;
    final titleController = TextEditingController();
    final assigneeController = TextEditingController();
    final details = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add project task'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Task description'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: assigneeController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Assigned to (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, {
              'title': titleController.text.trim(),
              'assignedTo': assigneeController.text.trim(),
            }),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    titleController.dispose();
    assigneeController.dispose();
    final title = details?['title'] ?? '';
    if (title.isEmpty) return;

    final dates = <DateTime>[];
    var addAnother = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Schedule this task?'),
        content: const Text('You can select more than one day.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No dates')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Choose days')),
        ],
      ),
    ) ?? false;
    while (addAnother && mounted) {
      final picked = await showDatePicker(
        context: context,
        initialDate: dates.isEmpty ? DateTime.now() : dates.last,
        firstDate: DateTime(2020),
        lastDate: DateTime(2100),
      );
      if (picked == null) break;
      final date = DateUtils.dateOnly(picked);
      if (!dates.any((item) => DateUtils.isSameDay(item, date))) dates.add(date);
      dates.sort();
      addAnother = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Add another day?'),
          content: Text('${dates.length} day(s) selected.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Done')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Add another day')),
          ],
        ),
      ) ?? false;
    }

    await widget.database.addProjectTask(
      widget.projectId,
      title,
      name,
      assignedTo: (details?['assignedTo'] ?? '').trim().isEmpty
          ? null
          : details!['assignedTo']!.trim(),
      dueDates: dates,
    );
    await _loadTasks();
    await _broadcastSnapshot();
  }

  Future<void> _toggleTask(Map<String, Object?> task, bool done) async {
    final name = _participantName;
    if (name == null) return;
    await widget.database.setProjectTaskDone(task['id'] as int, done, name);
    await _loadTasks();
    await _broadcastSnapshot();
  }

  Future<void> _toggleTaskDate(Map<String, Object?> task, DateTime date, bool done) async {
    final name = _participantName;
    if (name == null) return;
    await widget.database.setProjectTaskDateDone(task['id'] as int, date, done, name);
    await _loadTasks();
    await _broadcastSnapshot();
  }

  Future<void> _changeName() async {
    final controller = TextEditingController(text: _participantName ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change your display name'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty) return;
    await widget.database.saveParticipantName(name);
    if (!mounted) return;
    setState(() => _participantName = name);
  }

  @override
  void dispose() {
    _workspaceRemoteChanges?.cancel();
    _peerMessageSubscription?.cancel();
    _peerEventSubscription?.cancel();
    if (_peerService != null) unawaited(_peerService!.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.projectName),
        actions: [
          IconButton(
            tooltip: 'Share project invitation',
            onPressed: _shareProject,
            icon: const Icon(Icons.share_outlined),
          ),
          IconButton(
            tooltip: 'Change display name',
            onPressed: _changeName,
            icon: const Icon(Icons.person_outline),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _participantName == null ? null : _addTask,
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _participantName == null
              ? const Center(child: Text('Enter a name to continue.'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      elevation: 0,
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.badge_outlined),
                            title: Text('You are $_participantName'),
                            subtitle: const Text('Your name is shown when you add or complete a task.'),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.sync),
                            title: const Text('Project connection'),
                            subtitle: Text(_connectionStatus),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_tasks.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(28),
                        child: Center(child: Text('No tasks in this project yet.')),
                      )
                    else
                      ..._tasks.map((task) {
                        final done = (task['is_done'] as int? ?? 0) == 1;
                        final creator = task['created_by'] as String?;
                        final completer = task['completed_by'] as String?;
                        final assignee = task['assigned_to'] as String?;
                        final rawDates = task['due_dates'] as String?;
                        final scheduledDates = <DateTime>[];
                        if (rawDates != null && rawDates.isNotEmpty) {
                          try {
                            scheduledDates.addAll((jsonDecode(rawDates) as List)
                                .whereType<String>().map(DateTime.parse));
                          } catch (_) {}
                        }
                        final rawCompleted = task['completed_dates'] as String?;
                        final completedDates = <DateTime>[];
                        if (rawCompleted != null && rawCompleted.isNotEmpty) {
                          try {
                            completedDates.addAll((jsonDecode(rawCompleted) as List)
                                .whereType<String>().map(DateTime.parse));
                          } catch (_) {}
                        }
                        return Card(
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Column(
                            children: [
                              ListTile(
                                title: Text(
                                  task['title'] as String,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    decoration: done ? TextDecoration.lineThrough : null,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (creator != null && creator.isNotEmpty) Text('Added by $creator'),
                                    if (assignee != null && assignee.isNotEmpty) Text('Assigned to $assignee'),
                                    if (done && completer != null && completer.isNotEmpty)
                                      Text('All dates completed by $completer',
                                        style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700)),
                                  ],
                                ),
                                trailing: IconButton(
                                  tooltip: 'Delete task',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () async {
                                    await widget.database.deleteProjectTask(task['id'] as int);
                                    await _loadTasks();
                                    await _broadcastSnapshot();
                                  },
                                ),
                              ),
                              if (scheduledDates.isEmpty)
                                CheckboxListTile(
                                  dense: true,
                                  value: done,
                                  onChanged: (value) => _toggleTask(task, value ?? false),
                                  title: const Text('Completed'),
                                  controlAffinity: ListTileControlAffinity.leading,
                                )
                              else
                                ...scheduledDates.map((date) {
                                  final dateDone = completedDates.any((item) =>
                                    item.year == date.year && item.month == date.month && item.day == date.day);
                                  return CheckboxListTile(
                                    dense: true,
                                    value: dateDone,
                                    onChanged: (value) => _toggleTaskDate(task, date, value ?? false),
                                    title: Text('${date.day}/${date.month}/${date.year}'),
                                    subtitle: const Text('Mark this day separately'),
                                    controlAffinity: ListTileControlAffinity.leading,
                                  );
                                }),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
    );
  }
}
