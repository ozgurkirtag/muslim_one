import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../calendar/reminders.dart';
import 'verses.dart';

typedef Reading = ({String title, String body, String source});
const install =
    'https://play.google.com/store/apps/details?id=com.kirtagapps.muslimone';
String wording(String lang, String tr, String en, String id) => switch (lang) {
  'tr' => tr,
  'id' => id,
  _ => en,
};
List<Reading> readings(DateTime day, String lang) {
  String t(String a, String b, String c) => wording(lang, a, b, c);
  final index = DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).difference(DateTime.utc(2000)).inDays;
  final verse = verses[index % verses.length];
  final q = t('Kur’an', 'Quran', 'Al-Qur’an');
  final meaning = t('anlam', 'meaning', 'makna');
  final prayer = [
    (
      t(
        'Rabbim, ilmimi artır.',
        'My Lord, increase my knowledge.',
        'Ya Tuhanku, tambahkanlah ilmu kepadaku.',
      ),
      '20:114',
    ),
    (
      t(
        'Rabbimiz, bize dünyada da ahirette de iyilik ver ve bizi ateşin azabından koru.',
        'Our Lord, grant us good in this life and the next, and protect us from the Fire.',
        'Ya Tuhan kami, berilah kami kebaikan di dunia dan akhirat serta lindungilah kami dari siksa neraka.',
      ),
      '2:201',
    ),
    (
      t(
        'Rabbimiz, hesap gününde beni, anne babamı ve müminleri bağışla.',
        'Our Lord, forgive me, my parents and the believers on the Day of Reckoning.',
        'Ya Tuhan kami, ampunilah aku, kedua orang tuaku, dan orang-orang beriman pada hari perhitungan.',
      ),
      '14:41',
    ),
  ][index % 3];
  final hadith = [
    (
      t(
        'Ameller niyetlere göredir.',
        'Actions are judged by intentions.',
        'Amal bergantung pada niat.',
      ),
      'Bukhari 1',
    ),
    (
      t(
        'Her iyilik sadakadır.',
        'Every good deed is charity.',
        'Setiap kebaikan adalah sedekah.',
      ),
      'Bukhari 6021',
    ),
    (
      t(
        'Allah’a ve ahiret gününe inanan ya hayır söylesin ya da sussun.',
        'Whoever believes in Allah and the Last Day should speak good or remain silent.',
        'Siapa yang beriman kepada Allah dan hari akhir hendaklah berkata baik atau diam.',
      ),
      'Bukhari 6018',
    ),
    (
      t('Din samimiyettir.', 'Religion is sincerity.', 'Agama adalah nasihat.'),
      'Muslim 55a',
    ),
  ][index % 4];
  final zikr = [
    'SubhanAllah',
    'Alhamdulillah',
    'Allahu Akbar',
    'La ilaha illallah',
    'SubhanAllahi wa bihamdihi',
    'SubhanAllahil Azim',
  ][index % 6];
  final msg = t('Tebrik mesajı', 'Greeting', 'Ucapan');
  final esma = t('Esmaül Hüsna', 'Names of Allah', 'Asmaul Husna');
  return [
    (
      title: t('Günün ayeti', 'Daily verse', 'Ayat hari ini'),
      body:
          '${verse.arabic}\n\n${lang == 'ar' ? '' : verse.translations[lang] ?? verse.translations['en']}',
      source: '$q ${verse.reference} · ${t("alıntı", "excerpt", "kutipan")}',
    ),
    (
      title: t('Günün duası', 'Daily prayer', 'Doa hari ini'),
      body: prayer.$1,
      source: '$q ${prayer.$2} · $meaning',
    ),
    (
      title: t('Günün zikri', 'Daily dhikr', 'Zikir hari ini'),
      body: zikr,
      source: index % 6 < 4 ? 'Muslim 2695' : 'Bukhari 6406',
    ),
    (
      title: t('Günün hadisi', 'Daily hadith', 'Hadis hari ini'),
      body: hadith.$1,
      source: '${hadith.$2} · $meaning',
    ),
    (
      title: t('Hayırlı cumalar', 'Blessed Friday', 'Jumat berkah'),
      body: t(
        'Cumanız hayırlı, gönlünüz huzurla dolu olsun.',
        'May this Friday fill your heart with peace.',
        'Semoga Jumat ini membawa kedamaian di hati.',
      ),
      source: msg,
    ),
    (
      title: t('Hayırlı kandiller', 'Blessed night', 'Malam penuh berkah'),
      body: t(
        'Kandiliniz mübarek olsun. Dualarımız iyilikte buluşsun.',
        'May this blessed night bring us together in prayer.',
        'Semoga malam penuh berkah ini menyatukan kita dalam doa.',
      ),
      source: msg,
    ),
    (
      title: t('İyi bayramlar', 'Eid Mubarak', 'Selamat hari raya'),
      body: t(
        'Sevdiklerinizle sağlık ve huzur içinde nice bayramlara.',
        'Wishing you and your loved ones health and peace this Eid.',
        'Semoga Anda dan keluarga selalu sehat dan damai di hari raya ini.',
      ),
      source: msg,
    ),
    for (final item in [
      ('الرَّحْمَٰن', 'Ar-Rahman', 22),
      ('الرَّحِيم', 'Ar-Rahim', 22),
      ('الْمَلِك', 'Al-Malik', 23),
      ('السَّلَام', 'As-Salam', 23),
      ('الْخَالِق', 'Al-Khaliq', 24),
      ('الْمُصَوِّر', 'Al-Musawwir', 24),
    ])
      (title: esma, body: '${item.$1}\n${item.$2}', source: '$q 59:${item.$3}'),
  ];
}

const gold = Color(0xfff4d690);

class Ornament extends CustomPainter {
  const Ornament();
  @override
  void paint(Canvas c, Size s) {
    final pen = Paint()
      ..color = gold.withValues(alpha: .42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    c.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & s).deflate(22),
        const Radius.circular(28),
      ),
      pen,
    );
    for (final x in [0.0, s.width]) {
      for (final y in [0.0, s.height]) {
        c.save();
        c.translate(x, y);
        for (int i = 0; i < 12; i++) {
          c.drawOval(
            Rect.fromCenter(
              center: const Offset(0, 60),
              width: 48,
              height: 170,
            ),
            pen,
          );
          c.rotate(math.pi / 6);
        }
        c.restore();
      }
    }
  }

  @override
  bool shouldRepaint(Ornament old) => false;
}

class ShareArt extends StatelessWidget {
  const ShareArt(this.item, {super.key});
  final Reading item;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xff215552), Color(0xff0b292e), Color(0xff101927)],
      ),
    ),
    child: CustomPaint(
      painter: const Ornament(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 64, vertical: 56),
        child: MediaQuery.withNoTextScaling(
          child: Column(
            children: [
              const Icon(Icons.nights_stay_outlined, color: gold, size: 49),
              const SizedBox(height: 12),
              Text(
                item.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: gold,
                  fontSize: 32,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: 592,
                      child: Column(
                        children: [
                          for (final line in item.body.trim().split('\n'))
                            Text(
                              line,
                              textDirection: RegExp('[ء-ي]').hasMatch(line)
                                  ? TextDirection.rtl
                                  : TextDirection.ltr,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: item.body.length > 70 ? 39 : 54,
                                height: 1.5,
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Text(
                item.source,
                style: const TextStyle(fontSize: 23, color: gold),
              ),
              const SizedBox(height: 26),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: Image.asset(
                      'assets/icon/app_icon.png',
                      width: 43,
                      height: 43,
                      cacheWidth: 100,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Muslim One',
                    style: TextStyle(fontSize: 26, color: Colors.white),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class Gallery extends StatefulWidget {
  const Gallery(this.items, this.lang, this.initial, {super.key});
  final List<Reading> items;
  final String lang;
  final int initial;
  @override
  State<Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<Gallery> {
  final key = GlobalKey();
  late int i = widget.initial;
  bool story = true, busy = false;
  String t(String a, String b, String c) => wording(widget.lang, a, b, c);
  Future<void> share() async {
    setState(() => busy = true);
    try {
      final item = widget.items[i];
      await precacheImage(
        ResizeImage(const AssetImage('assets/icon/app_icon.png'), width: 100),
        context,
      );
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.5);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (await bridge.invokeMethod<bool>('card', {
            'png': bytes!.buffer.asUint8List(),
            'text':
                '${item.title}\n${item.body}\n${item.source}\n\nMuslim One · $install',
          }) !=
          true) {
        throw StateError('share');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t('Paylaşım açılamadı', 'Cannot share', 'Tidak dapat berbagi'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    return Scaffold(
      appBar: AppBar(
        title: Text(t('Paylaşım kartları', 'Share cards', 'Kartu berbagi')),
      ),
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 58,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, j) => ChoiceChip(
                  label: Text(
                    j >= 7 ? items[j].body.split('\n').last : items[j].title,
                  ),
                  selected: i == j,
                  onSelected: busy ? null : (_) => setState(() => i = j),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FittedBox(
                  child: RepaintBoundary(
                    key: key,
                    child: SizedBox(
                      width: 720,
                      height: story ? 1280 : 720,
                      child: ShareArt(items[i]),
                    ),
                  ),
                ),
              ),
            ),
            Wrap(
              spacing: 10,
              alignment: WrapAlignment.center,
              children: [
                for (final b in [true, false])
                  ChoiceChip(
                    label: Text(
                      b
                          ? '${t('Hikâye', 'Story', 'Cerita')} 9:16'
                          : '${t('Kare', 'Square', 'Persegi')} 1:1',
                    ),
                    selected: story == b,
                    onSelected: busy ? null : (_) => setState(() => story = b),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: FilledButton.icon(
                onPressed: busy ? null : share,
                icon: const Icon(Icons.share_outlined),
                label: Text(
                  t('Görseli paylaş', 'Share image', 'Bagikan gambar'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
