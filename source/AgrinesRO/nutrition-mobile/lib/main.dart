import 'dart:async';
import 'package:flutter/services.dart';
import 'climate_journal_screen.dart';
import 'ui_language.dart';

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

const languagePreferences = MethodChannel('agrinesro/ui_language');

bool isSupportedLanguage(String? value) => value == 'fa' || value == 'en';

Future<String> loadUILanguage() async {
  try {
    final saved = await languagePreferences.invokeMethod<String>('get');
    return isSupportedLanguage(saved) ? saved! : 'fa';
  } on PlatformException {
    return 'fa';
  } on MissingPluginException {
    return 'fa';
  }
}

Future<void> saveUILanguage(String language) async {
  if (!isSupportedLanguage(language)) return;
  try {
    await languagePreferences.invokeMethod<void>('set', language);
  } on PlatformException {
    // The current selection remains usable if persistence is unavailable.
  } on MissingPluginException {
    // Unit tests and unsupported hosts may not provide native storage.
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final language = await loadUILanguage();
  runApp(NutritionApp(initialLanguage: language));
}

class NutritionApp extends StatelessWidget {
  const NutritionApp({super.key, this.initialLanguage = 'fa'});
  final String initialLanguage;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'AgrinesRO',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff14533f)),
      useMaterial3: true,
    ),
    home: NutritionScreen(initialLanguage: initialLanguage),
  );
}

Uri? nutritionAddress(String value) => serviceAddress(value, '/nutrition/');

Uri? soilAddress(String value) => serviceAddress(value, '/soil');

Uri? climateAddress(String value) => serviceAddress(value, '/climate');

Uri? serviceAddress(String value, String path) {
  final uri = Uri.tryParse(value.trim());
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      (uri.path.isNotEmpty && uri.path != '/' && uri.path != '/nutrition/' && uri.path != '/climate' && uri.path != '/soil')) {
    return null;
  }
  if (path != '/nutrition/' && path != '/climate' && path != '/soil') return null;
  return uri.replace(path: path);
}

bool isNutritionOrigin(Uri origin, String location) {
  final next = Uri.tryParse(location);
  return next != null &&
      next.scheme == 'https' &&
      next.userInfo.isEmpty &&
      next.host == origin.host &&
      next.port == origin.port;
}

class NutritionScreen extends StatefulWidget {
  const NutritionScreen({super.key, this.initialLanguage = 'fa'});
  final String initialLanguage;

  @override
  State<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<NutritionScreen> {
  static const configuredUrl = String.fromEnvironment('AGRINESRO_URL');
  static const configuredClimateUrl = String.fromEnvironment('AGRINESRO_CLIMATE_URL');
  static const configuredSoilUrl = String.fromEnvironment('AGRINESRO_SOIL_URL');
  final addresses = [
    TextEditingController(text: configuredUrl),
    TextEditingController(text: configuredClimateUrl),
    TextEditingController(text: configuredSoilUrl),
  ];
  TextEditingController get address => addresses[selectedModule];
  WebViewController? web;
  String? problem;
  bool loading = false;
  int selectedModule = 0;
  Timer? pageDeadline;
  late String language;
  String tr(String label) => uiText(language, label);

  Future<void> switchLanguage() async {
    setState(() => language = language == 'fa' ? 'en' : 'fa');
    unawaited(saveUILanguage(language));
    final controller = web;
    if (controller != null && !loading) {
      await syncPageLanguage(controller);
    }
  }

  Future<void> syncPageLanguage(WebViewController controller) async {
    if (!mounted || web != controller) return;
    try {
        await controller.runJavaScript("window.dispatchEvent(new CustomEvent('agrinesro:language', {detail: '$language'}));");
    } catch (_) {
      // A failed bridge must not reload the page or discard entered data.
    }
  }

  void armPageDeadline(WebViewController controller) {
    pageDeadline?.cancel();
    pageDeadline = Timer(const Duration(seconds: 30), () {
      if (mounted && web == controller && loading) {
        setState(() {
          problem = 'مهلت باز کردن صفحه پایان یافت.';
          loading = false;
          web = null;
        });
      }
    });
  }

  @override
  void initState() {
    super.initState();
    language = isSupportedLanguage(widget.initialLanguage) ? widget.initialLanguage : 'fa';
    final url = nutritionAddress(configuredUrl);
    if (url != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) connect(url);
      });
    }
  }

  @override
  void dispose() {
    pageDeadline?.cancel();
    for (final controller in addresses) { controller.dispose(); }
    super.dispose();
  }

  void connect(Uri url) {
    final controller = WebViewController();
    setState(() {
      web = controller;
      loading = true;
      problem = null;
    });
    armPageDeadline(controller);
    openPage(controller, url);
  }

  Future<void> openPage(WebViewController controller, Uri url) async {
    try {
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            return isNutritionOrigin(url, request.url)
                ? NavigationDecision.navigate
                : NavigationDecision.prevent;
          },
          onPageStarted: (_) {
            if (mounted && web == controller) {
              setState(() => loading = true);
              armPageDeadline(controller);
            }
          },
          onPageFinished: (_) {
            if (mounted && web == controller) {
              pageDeadline?.cancel();
              setState(() => loading = false);
              unawaited(syncPageLanguage(controller));
            }
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame != false && mounted && web == controller) {
              pageDeadline?.cancel();
              setState(() {
                problem = 'ارتباط با سرویس AgrinesRO برقرار نشد.';
                loading = false;
              });
            }
          },
        ),
      );
      final page = url.path == '/nutrition/' || url.path == '/climate' || url.path == '/soil'
          ? url.replace(queryParameters: {...url.queryParameters, 'ui_lang': language})
          : url;
      await controller.loadRequest(page);
    } catch (_) {
      if (mounted && web == controller) {
        pageDeadline?.cancel();
        setState(() {
          problem = 'باز کردن صفحه ممکن نشد.';
          loading = false;
        });
      }
    }
  }

  void selectModule(int module) {
    if (selectedModule == module) return;
    pageDeadline?.cancel();
    setState(() {
      selectedModule = module;
      web = null;
      loading = false;
      problem = null;
    });
    if (address.text.trim().isNotEmpty) submit();
  }

  void submit() {
    final url = selectedModule == 1 ? climateAddress(address.text) : selectedModule == 2 ? soilAddress(address.text) : nutritionAddress(address.text);
    if (url == null) {
      setState(() => problem = 'نشانی HTTPS سرویس AgrinesRO را وارد کنید.');
    } else {
      connect(url);
    }
  }

  void openClimateJournal() {
    final url = climateAddress(addresses[1].text);
    if (url == null) {
      setState(() => problem = 'نشانی HTTPS سرویس مستقل اقلیم را وارد کنید.');
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Directionality(
        textDirection: language == 'fa' ? TextDirection.rtl : TextDirection.ltr,
        child: ClimateJournalScreen(origin: url, language: language),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final controller = web;
    return Directionality(
      textDirection: language == 'fa' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
      appBar: AppBar(
        title: Text(tr(['پرونده تغذیه', 'اقلیم هوشمند', 'آزمایش خاک'][selectedModule]), maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          TextButton(onPressed: switchLanguage, child: Text(language == 'fa' ? 'EN' : 'فارسی')),
          if (selectedModule == 1)
            IconButton(icon: const Icon(Icons.list_alt), tooltip: tr('دفتر ثبت اقلیم'), onPressed: openClimateJournal),
          if (controller != null)
            IconButton(
              icon: const Icon(Icons.settings),
              tooltip: tr('نشانی سرویس'),
              onPressed: () {
                pageDeadline?.cancel();
                setState(() {
                  web = null;
                  problem = null;
                  loading = false;
                });
              },
            ),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 4, children: [
              TextButton(onPressed: () => selectModule(0), child: Text(tr('تغذیه'))),
              TextButton(onPressed: () => selectModule(1), child: Text(tr('اقلیم'))),
              TextButton(onPressed: () => selectModule(2), child: Text(tr('آزمایش خاک'))),
            ]),
          ),
          Expanded(child: controller != null && problem == null
            ? Column(
                children: [
                  if (loading) const LinearProgressIndicator(),
                  Expanded(child: WebViewWidget(controller: controller)),
                ],
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Center(child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: address,
                      decoration: InputDecoration(
                        labelText: tr('نشانی HTTPS سرویس مستقل انتخاب‌شده'),
                      ),
                      keyboardType: TextInputType.url,
                      textDirection: TextDirection.ltr,
                      onSubmitted: (_) => submit(),
                    ),
                    if (problem != null) Text(tr(problem!)),
                    const SizedBox(height: 12),
                    if (selectedModule == 1)
                      FilledButton(onPressed: openClimateJournal, child: Text(tr('ثبت و تحلیل دستی اقلیم'))),
                    FilledButton(onPressed: submit, child: Text(tr(selectedModule == 1 ? 'داشبورد و موتورهای اقلیم' : 'اتصال'))),
                  ],
                    ),
                  )),
                ],
              )),
        ]),
      ),
    ));
  }
}
