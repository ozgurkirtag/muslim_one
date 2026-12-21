import 'package:flutter/material.dart';
import '../calendar/reminders.dart';

bool light(BuildContext c) => Theme.of(c).brightness == Brightness.light;
Color accent(BuildContext c) =>
    light(c) ? const Color(0xff865b07) : const Color(0xfff3d27b);
Color ink(BuildContext c) =>
    light(c) ? const Color(0xff152927) : const Color(0xfffaf8f2);
Color muted(BuildContext c) =>
    light(c) ? const Color(0xff53625e) : const Color(0xffbac4bf);

Widget section(BuildContext context, String label) => Padding(
  padding: const EdgeInsets.only(top: 26, bottom: 12),
  child: Text(
    label,
    style: TextStyle(
      color: ink(context),
      fontSize: 21,
      fontWeight: FontWeight.w700,
      letterSpacing: -.35,
    ),
  ),
);

class Panel extends StatelessWidget {
  const Panel(this.child, {super.key, this.tap, this.featured = false});
  final Widget child;
  final VoidCallback? tap;
  final bool featured;
  @override
  Widget build(BuildContext context) {
    final bright = light(context);
    return Material(
      color: featured
          ? (bright ? const Color(0xfffff4da) : const Color(0xff262219))
          : (bright ? Colors.white : const Color(0xff191b1b)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: featured
              ? accent(context).withValues(alpha: .38)
              : bright
              ? const Color(0xffe6e3da)
              : const Color(0xff2a302f),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: tap,
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    );
  }
}

class Pair extends StatelessWidget {
  const Pair(this.a, this.b, {super.key});
  final Widget a, b;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: LayoutBuilder(
      builder: (c, bounds) {
        if (bounds.maxWidth < MediaQuery.textScalerOf(c).scale(282)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [a, const SizedBox(height: 12), b],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: a),
              const SizedBox(width: 12),
              Expanded(child: b),
            ],
          ),
        );
      },
    ),
  );
}

class Tile extends StatelessWidget {
  const Tile(
    this.title,
    this.icon,
    this.tap, {
    super.key,
    this.green = false,
    this.detail,
  });
  final String title;
  final IconData icon;
  final VoidCallback tap;
  final bool green;
  final Widget? detail;
  @override
  Widget build(BuildContext context) {
    final color = green
        ? (light(context) ? const Color(0xff11655a) : const Color(0xff8fdec4))
        : accent(context);
    return Panel(
      tap: tap,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .11),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 26, color: color),
              ),
              const Spacer(),
              Icon(
                Icons.chevron_right_rounded,
                color: muted(context),
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 11),
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: ink(context),
              fontSize: 17,
              height: 1.24,
            ),
          ),
          if (detail != null) ...[const SizedBox(height: 8), detail!],
        ],
      ),
    );
  }
}

class WidgetGuide extends StatelessWidget {
  const WidgetGuide(this.tr, {super.key});
  final bool tr;
  @override
  Widget build(BuildContext context) {
    final help = tr
        ? 'Telefonun ana ekranına basılı tutun. Widget’lar bölümünde Muslim One’ı seçip istediğiniz kutuyu ana ekrana sürükleyin.'
        : 'Press and hold on your home screen. Open Widgets, choose Muslim One and drag a widget onto your screen.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(help, style: const TextStyle(fontSize: 17, height: 1.5)),
        for (final prayer in [true, false]) ...[
          section(
            context,
            prayer
                ? (tr ? 'Namaz vakitleri' : 'Prayer times')
                : (tr ? 'Zikirmatik' : 'Tasbih'),
          ),
          Text(
            prayer
                ? (tr
                      ? 'Şehrinizin vakitlerini gösterir. Vakitler görünmezse kutuya dokunun.'
                      : 'Shows times for your city. Tap the widget to load missing times.')
                : (tr
                      ? 'Uygulamayı açmadan +1 ile sayın.'
                      : 'Tap +1 to count without opening the app.'),
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(48, 52)),
            onPressed: () async {
              bool ok = false;
              try {
                ok = await bridge.invokeMethod<bool>('pin', prayer) ?? false;
              } on Exception {
                ok = false;
              }
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(help)));
              }
            },
            icon: const Icon(Icons.add_to_home_screen),
            label: Text(tr ? 'Ana ekrana ekle' : 'Add to home screen'),
          ),
        ],
      ],
    );
  }
}
