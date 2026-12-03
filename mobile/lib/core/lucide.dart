import 'package:flutter/material.dart';
import 'package:flutter_lucide_animated/flutter_lucide_animated.dart' as lucide;

import 'navigation.dart';
import 'theme.dart';

export 'package:flutter_lucide_animated/flutter_lucide_animated.dart'
    show AnimationTrigger, LucideAnimatedIconController, LucideAnimatedIconData;

/// Animated Lucide icons used across the app.
///
/// Keeping the icon choices here means screens do not need to import the
/// package directly and the strokes stay visually consistent with the theme.
abstract final class AppIcons {
  static const home = lucide.home;
  static const users = lucide.users;
  static const user = lucide.user;
  static const userCheck = lucide.user_check;
  static const layers = lucide.layers;
  static const book = lucide.book_text;
  static const tasks = lucide.clipboard_check;
  static const calendar = lucide.calendar_check;
  static const calendarDays = lucide.calendar_days;
  static const fees = lucide.indian_rupee;
  static const bell = lucide.bell;
  static const mail = lucide.mail_check;
  static const lock = lucide.lock;
  static const eye = lucide.eye;
  static const eyeOff = lucide.eye_off;
  static const arrowRight = lucide.arrow_right;
  static const chevronRight = lucide.chevron_right;
  static const plus = lucide.plus;
  static const edit = lucide.pen_tool;
  static const delete = lucide.delete;
  static const search = lucide.search;
  static const settings = lucide.settings;
  static const logout = lucide.logout;
  static const refresh = lucide.refresh_ccw;
  static const download = lucide.download;
  static const upload = lucide.upload;
  static const play = lucide.play;
  static const check = lucide.check;
  static const clock = lucide.clock;
  static const chart = lucide.chart_line;
  static const wallet = lucide.dollar_sign;
  static const file = lucide.file_text;
  static const folder = lucide.folder_open;
  static const menu = lucide.menu;
  static const external = lucide.arrow_up_right;
  static const shield = lucide.shield_check;
  static const key = lucide.key;
  static const sparkles = lucide.sparkles;
  static const alert = lucide.badge_alert;
  static const info = lucide.circle_help;
}

/// A themed wrapper around [lucide.LucideAnimatedIcon].
class AppAnimatedIcon extends StatelessWidget {
  const AppAnimatedIcon(
    this.icon, {
    super.key,
    this.size = 20,
    this.color = AppColors.ink,
    this.trigger = lucide.AnimationTrigger.onTap,
    this.controller,
    this.onTap,
    this.strokeWidth,
  });

  final lucide.LucideAnimatedIconData icon;
  final double size;
  final Color color;
  final lucide.AnimationTrigger trigger;
  final lucide.LucideAnimatedIconController? controller;
  final VoidCallback? onTap;
  final double? strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Center(
        child: lucide.LucideAnimatedIcon(
          icon: icon,
          size: size,
          color: color,
          trigger: trigger,
          controller: controller,
          onTap: onTap,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

/// The animated icon that represents a shell tab.
lucide.LucideAnimatedIconData appSectionIconData(AppSection section) {
  switch (section) {
    case AppSection.overview:
      return AppIcons.home;
    case AppSection.students:
      return AppIcons.users;
    case AppSection.mentors:
      return AppIcons.user;
    case AppSection.batches:
      return AppIcons.layers;
    case AppSection.courses:
      return AppIcons.book;
    case AppSection.tasks:
      return AppIcons.tasks;
    case AppSection.attendance:
      return AppIcons.calendar;
    case AppSection.fees:
      return AppIcons.fees;
    case AppSection.profile:
      return AppIcons.user;
  }
}
