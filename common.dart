import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// White rounded container with a thin border (the "card" look of the app).
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.line),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Teal gradient panel.
class GradientCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const GradientCard({super.key, required this.child, this.padding = const EdgeInsets.all(20)});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(gradient: brandGradient, borderRadius: BorderRadius.circular(22)),
      child: child,
    );
  }
}

/// Gradient rounded square with an icon (onboarding, details header).
class IconTile extends StatelessWidget {
  final IconData icon;
  final double size;
  const IconTile(this.icon, {super.key, this.size = 80});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(gradient: brandGradient, borderRadius: BorderRadius.circular(size * 0.3)),
      child: Icon(icon, color: Colors.white, size: size * 0.5),
    );
  }
}

/// Small rounded time label such as 02:15.
class TimePill extends StatelessWidget {
  final String text;
  const TimePill(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: AppColors.tealSoft, borderRadius: BorderRadius.circular(10)),
      child: Text(text,
          textDirection: TextDirection.ltr,
          style: const TextStyle(
              color: AppColors.teal, fontWeight: FontWeight.w700, fontSize: 12.5)),
    );
  }
}

/// Amber highlighted box with a coloured left bar (summary).
class Callout extends StatelessWidget {
  final Widget child;
  const Callout({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(width: 5, color: AppColors.amber),
          Expanded(
            child: Container(
              color: AppColors.amberBg,
              padding: const EdgeInsets.all(14),
              child: child,
            ),
          ),
        ]),
      ),
    );
  }
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}
