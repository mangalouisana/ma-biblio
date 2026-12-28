import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class PapyrusAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;

  const PapyrusAppBar({super.key, required this.title, this.actions});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.parchemin,
      foregroundColor: AppColors.moka,
      elevation: 0,
      centerTitle: true,
      title: Text(
        title,
        style: const TextStyle(
          fontFamily: 'Serif',
          fontWeight: FontWeight.bold,
          color: AppColors.moka,
        ),
      ),
      actions: actions,
    );
  }
}
flutter analyze