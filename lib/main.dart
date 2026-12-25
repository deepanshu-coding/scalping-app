import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:webview_flutter/webview_flutter.dart';

const bg = Color(0xFF161616);
const olive = Color(0xFF6B7F2A);
const grey = Color(0xFFC6C6C6);

class Site {
  const Site(this.name, this.url, this.icon);
  final String name, url, icon;
}

const delta = Site('Delta Scalp', 'https://scalper.enalisis.online', 'assets/delta.svg');
const shark = Site('Shark Scalp', 'https://shark-scalper.enalisis.online', 'assets/shark.svg');

void main() => runApp(MaterialApp(
      title: 'Enalisis Scalp',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(scaffoldBackgroundColor: bg),
      home: const Splash(),
    ));

const credit = Padding(
  padding: EdgeInsets.all(20),
  child: Text('Developed by Deepanshu Sharma', style: TextStyle(color: grey, fontSize: 13)),
);

Widget mark(String asset, double size) => ClipRRect(
      borderRadius: BorderRadius.circular(size / 4),
      child: SvgPicture.asset(asset, width: size, height: size),
    );

Widget logo() => SvgPicture.asset('assets/logo.svg', width: 260);

class Splash extends StatefulWidget {
  const Splash({super.key});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const Home()));
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(children: [
            Expanded(child: Center(child: logo())),
            credit,
          ]),
        ),
      );
}

class Home extends StatelessWidget {
  const Home({super.key});

  Widget pill(BuildContext context, String label, List<Site> sites) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: SizedBox(
          width: 280,
          height: 56,
          child: FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: olive,
                foregroundColor: Colors.white,
                shape: const StadiumBorder()),
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => Terminal(sites))),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (final s in sites) ...[
                mark(s.icon, 30),
                const SizedBox(width: 8),
              ],
              const SizedBox(width: 4),
              Text(label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    logo(),
                    const SizedBox(height: 48),
                    pill(context, delta.name, const [delta]),
                    pill(context, shark.name, const [shark]),
                    pill(context, 'Dual Scalp', const [delta, shark]),
                  ]),
                ),
              ),
            ),
            credit,
          ]),
        ),
      );
}

class Terminal extends StatefulWidget {
  const Terminal(this.sites, {super.key});
  final List<Site> sites;
  @override
  State<Terminal> createState() => _TerminalState();
}

class _TerminalState extends State<Terminal> {
  late final List<GlobalKey<_PaneState>> keys =
      List.generate(widget.sites.length, (_) => GlobalKey<_PaneState>());
  int active = 0;

  Future<void> back() async {
    final c = keys[active].currentState!.controller;
    if (await c.canGoBack()) {
      await c.goBack();
    } else if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).orientation == Orientation.landscape;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Flex(
            direction: wide ? Axis.horizontal : Axis.vertical,
            children: [
              for (var i = 0; i < widget.sites.length; i++) ...[
                if (i > 0) Container(width: wide ? 2 : null, height: wide ? null : 2, color: olive),
                Expanded(
                  child: Listener(
                    onPointerDown: (_) => active = i,
                    child: Pane(widget.sites[i], key: keys[i]),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class Pane extends StatefulWidget {
  const Pane(this.site, {super.key});
  final Site site;
  @override
  State<Pane> createState() => _PaneState();
}

class _PaneState extends State<Pane> {
  late final WebViewController controller;
  bool loading = true, failed = false;

  @override
  void initState() {
    super.initState();
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(bg)
      ..setNavigationDelegate(NavigationDelegate(
        onHttpAuthRequest: askLogin,
        onPageStarted: (_) => update(true, false),
        onPageFinished: (_) => update(false, failed),
        onWebResourceError: (e) {
          if (e.isForMainFrame ?? false) update(false, true);
        },
      ))
      ..loadRequest(Uri.parse(widget.site.url));
  }

  void update(bool l, bool f) {
    if (mounted) setState(() { loading = l; failed = f; });
  }

  Future<void> askLogin(HttpAuthRequest request) async {
    if (!mounted) return request.onCancel();
    var user = '', password = '';
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('Sign in to ${request.host}',
            style: const TextStyle(fontSize: 16)),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'Username'),
              onChanged: (v) => user = v,
            ),
            TextField(
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
              onChanged: (v) => password = v,
            ),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Login')),
        ],
      ),
    );
    if (ok == true) {
      request.onProceed(WebViewCredential(user: user, password: password));
    } else {
      request.onCancel();
    }
  }

  void reload() => controller.loadRequest(Uri.parse(widget.site.url));

  @override
  Widget build(BuildContext context) => Column(children: [
        SizedBox(
          height: 30,
          child: Row(children: [
            const SizedBox(width: 10),
            mark(widget.site.icon, 18),
            const SizedBox(width: 8),
            Expanded(child: Text(widget.site.name, style: const TextStyle(color: grey, fontSize: 12))),
            IconButton(
                padding: EdgeInsets.zero,
                iconSize: 18,
                tooltip: 'Reload',
                onPressed: reload,
                icon: const Icon(Icons.refresh, color: grey)),
          ]),
        ),
        SizedBox(height: 2, child: loading ? const LinearProgressIndicator(color: olive) : null),
        Expanded(
          child: Stack(children: [
            WebViewWidget(controller: controller),
            if (failed)
              Container(
                color: bg,
                alignment: Alignment.center,
                child: FilledButton(onPressed: reload, child: const Text('Load failed. Retry')),
              ),
          ]),
        ),
      ]);
}
