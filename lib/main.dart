import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const gold = Color(0xFFF2C14E);

// Heure de Niamey (UTC+1)
DateTime niamey() => DateTime.now().toUtc().add(const Duration(hours: 1));
String dayOf(DateTime d) => d.toIso8601String().substring(0, 10);
String two(int n) => '$n'.padLeft(2, '0');
String fr(String day) => day.split('-').reversed.join('/');

List<int> generate() {
  final r = Random.secure(), s = <int>{};
  while (s.length < 5) {
    s.add(r.nextInt(90) + 1);
  }
  return s.toList()..sort();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(MaterialApp(
      title: 'TIRAGE 5/90',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: gold, brightness: Brightness.dark),
          scaffoldBackgroundColor: const Color(0xFF141233)),
      home: Home(prefs)));
}

class Home extends StatefulWidget {
  const Home(this.prefs, {super.key});
  final SharedPreferences prefs;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  late List history = jsonDecode(widget.prefs.getString('history') ?? '[]');
  late final Timer timer;
  bool saving = false;
  int tab = 0;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  // Autorisé seulement pour une date postérieure au dernier tirage (bloque le retour en arrière)
  bool get canDraw => history.isEmpty || dayOf(niamey()).compareTo(history.first['day']) > 0;

  Future<void> draw() async {
    if (saving || !canDraw) return;
    saving = true;
    final now = niamey();
    final next = [
      {'day': dayOf(now), 'time': '${two(now.hour)}:${two(now.minute)}', 'n': generate()},
      ...history
    ];
    if (await widget.prefs.setString('history', jsonEncode(next))) history = next;
    saving = false;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('TIRAGE 5/90')),
        body: [today, past, stats][tab](),
        bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.casino), label: 'Tirage'),
              NavigationDestination(icon: Icon(Icons.history), label: 'Historique'),
              NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Statistiques'),
            ]),
      );

  Widget today() {
    final done = !canDraw;
    final List? n = done ? history.first['n'] : null;
    final now = niamey();
    final left = DateTime.utc(now.year, now.month, now.day + 1).difference(now);
    final text = 'Mon TIRAGE 5/90 : ${n?.join(' - ')}';
    return Center(
        child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              Text('${fr(dayOf(now))}  ${two(now.hour)}:${two(now.minute)}'),
              const SizedBox(height: 32),
              Wrap(spacing: 8, children: [for (var i = 0; i < 5; i++) Ball(n?[i], i)]),
              const SizedBox(height: 32),
              FilledButton(onPressed: done ? null : draw, child: const Text('Lancer le tirage')),
              if (done) ...[
                const SizedBox(height: 20),
                const Text(
                    'Vous avez déjà effectué votre tirage du jour. Revenez demain pour découvrir votre nouvelle combinaison.',
                    textAlign: TextAlign.center),
                if (history.first['day'] == dayOf(now))
                  Text('Prochain tirage à 00:00, dans ${two(left.inHours)}:${two(left.inMinutes % 60)}:${two(left.inSeconds % 60)}')
                else
                  Text('La date du téléphone est antérieure au dernier tirage (${fr(history.first['day'])}).',
                      textAlign: TextAlign.center),
                TextButton.icon(
                    icon: const Icon(Icons.copy),
                    label: const Text('Copier'),
                    onPressed: () => Clipboard.setData(ClipboardData(text: n!.join(' - ')))),
                TextButton.icon(
                    icon: const Icon(Icons.share),
                    label: const Text('Partager sur WhatsApp'),
                    onPressed: () => launchUrl(Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}'),
                        mode: LaunchMode.externalApplication)),
              ],
            ])));
  }

  Widget past() => history.isEmpty
      ? const Center(child: Text('Aucun tirage. Lancez le premier.'))
      : ListView(children: [
          for (final d in history.take(20))
            ListTile(title: Text(d['n'].join('  -  ')), subtitle: Text('${fr(d['day'])} à ${d['time']}')),
        ]);

  Widget stats() {
    final count = List.filled(91, 0);
    for (final d in history) {
      for (final int x in d['n']) {
        count[x]++;
      }
    }
    final order = List.generate(90, (i) => i + 1)..sort((a, b) => count[b] - count[a]);
    final top = max(1, count.reduce(max));
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('Tirages effectués : ${history.length}'),
      const Text('Du plus fréquent au moins fréquent'),
      for (final x in order)
        Row(children: [
          SizedBox(width: 32, child: Text('$x')),
          Expanded(child: LinearProgressIndicator(value: count[x] / top, minHeight: 10)),
          SizedBox(width: 36, child: Text('${count[x]}', textAlign: TextAlign.end)),
        ]),
    ]);
  }
}

class Ball extends StatelessWidget {
  const Ball(this.n, this.i, {super.key});
  final int? n;
  final int i;
  @override
  Widget build(BuildContext context) {
    final color = [Colors.red, Colors.blue, Colors.green, Colors.orange, Colors.purple][i];
    return TweenAnimationBuilder<double>(
        key: ValueKey(n),
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 600 + i * 300),
        curve: Curves.bounceOut,
        builder: (_, v, child) => Transform.translate(
            offset: Offset(0, -120 * (1 - v)), child: Transform.rotate(angle: 6.28 * v, child: child)),
        child: Container(
            width: 58,
            height: 58,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                    center: const Alignment(-.35, -.45),
                    colors: [Colors.white, color, Color.lerp(color, Colors.black, .6)!],
                    stops: const [0, .4, 1]),
                boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 6))]),
            child: Text('${n ?? '?'}',
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    shadows: [Shadow(blurRadius: 4)]))));
  }
}
