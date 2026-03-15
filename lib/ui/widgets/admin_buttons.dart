import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Standard button dimensions for consistent UI
class AdminButtonConstants {
  AdminButtonConstants._();
  
  static const double height = 36.0;
  static const double horizontalPadding = 16.0;
  static const double verticalPadding = 0.0; // Handled by height/alignment
  static const double borderRadius = 8.0;
  static const double iconSize = 18.0;
  static const double spacing = 12.0;
  static const double fontSize = 13.0;
  static const double searchBarHeight = 36.0;
}

/// Primary elevated button with strict height
class AdminPrimaryButton extends StatelessWidget {
  const AdminPrimaryButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.backgroundColor,
  });

  final VoidCallback onPressed;
  final String label;
  final IconData? icon;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor ?? AdminColors.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        fixedSize: const Size.fromHeight(AdminButtonConstants.height),
        padding: const EdgeInsets.symmetric(horizontal: AdminButtonConstants.horizontalPadding),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminButtonConstants.borderRadius),
        ),
        textStyle: const TextStyle(
          fontSize: AdminButtonConstants.fontSize,
          fontWeight: FontWeight.w500,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: AdminButtonConstants.iconSize),
            const SizedBox(width: 8),
          ],
          Text(label),
        ],
      ),
    );
  }
}

/// Secondary outlined button with strict height
class AdminSecondaryButton extends StatelessWidget {
  const AdminSecondaryButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.foregroundColor,
  });

  final VoidCallback onPressed;
  final String label;
  final IconData? icon;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final contentColor = foregroundColor ?? (isDark ? Colors.white70 : AdminColors.lightTextPrimary);
    final borderColor = isDark ? Colors.white24 : AdminColors.lightBorder;

    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: contentColor,
        fixedSize: const Size.fromHeight(AdminButtonConstants.height),
        padding: const EdgeInsets.symmetric(horizontal: AdminButtonConstants.horizontalPadding),
        side: BorderSide(color: borderColor),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminButtonConstants.borderRadius),
        ),
        textStyle: const TextStyle(
          fontSize: AdminButtonConstants.fontSize,
          fontWeight: FontWeight.w500,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: AdminButtonConstants.iconSize),
            const SizedBox(width: 8),
          ],
          Text(label),
        ],
      ),
    );
  }
}

/// Dropdown button with strict height wrapping
class AdminFilterDropdown<T> extends StatelessWidget {
  const AdminFilterDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint,
  });

  final T? value;
  final List<DropdownMenuItem<T>> items;
  final void Function(T?) onChanged;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      height: AdminButtonConstants.height,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border.all(
          color: isDark ? Colors.white24 : AdminColors.lightBorder,
        ),
        borderRadius: BorderRadius.circular(AdminButtonConstants.borderRadius),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          items: items,
          onChanged: onChanged,
          hint: hint != null ? Text(hint!, style: const TextStyle(fontSize: AdminButtonConstants.fontSize)) : null,
          isDense: true,
          style: TextStyle(
            fontSize: AdminButtonConstants.fontSize,
            color: isDark ? Colors.white : AdminColors.lightTextPrimary,
          ),
          icon: Icon(Icons.keyboard_arrow_down, size: 20, color: isDark ? Colors.white70 : Colors.black54),
        ),
      ),
    );
  }
}

/// Toggle filter button (for tab-like filters)
class AdminFilterToggle extends StatelessWidget {
  const AdminFilterToggle({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onPressed,
    this.activeColor = AdminColors.primaryBlue,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onPressed;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AdminButtonConstants.borderRadius),
        child: Container(
          height: AdminButtonConstants.height,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: isSelected ? activeColor.withOpacity(0.1) : null,
            border: Border.all(
              color: isSelected 
                  ? activeColor 
                  : (isDark ? Colors.white24 : AdminColors.lightBorder),
            ),
            borderRadius: BorderRadius.circular(AdminButtonConstants.borderRadius),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected 
                  ? activeColor 
                  : (isDark ? Colors.white70 : AdminColors.lightTextPrimary),
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}

/// Icon-only button with strict square dimension
class AdminIconButton extends StatelessWidget {
  const AdminIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? Colors.white24 : AdminColors.lightBorder;
    final iconColor = isDark ? Colors.white70 : AdminColors.lightTextPrimary;

    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AdminButtonConstants.borderRadius),
          child: Container(
            width: AdminButtonConstants.height, // Square
            height: AdminButtonConstants.height, // Square
            decoration: BoxDecoration(
              border: Border.all(color: borderColor),
              borderRadius: BorderRadius.circular(AdminButtonConstants.borderRadius),
            ),
            child: Icon(icon, size: AdminButtonConstants.iconSize, color: iconColor),
          ),
        ),
      ),
    );
  }
}

/// Search field with height constraint only - uses theme's rounded borderless style
class AdminSearchField extends StatelessWidget {
  const AdminSearchField({
    super.key,
    required this.controller,
    required this.hintText,
    this.onChanged,
    this.width = 220,
  });

  final TextEditingController controller;
  final String hintText;
  final void Function(String)? onChanged;
  final double width;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return SizedBox(
      width: width,
      height: AdminButtonConstants.height,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: const TextStyle(fontSize: AdminButtonConstants.fontSize),
        textAlignVertical: TextAlignVertical.center,
        decoration: InputDecoration(
          filled: true,
          fillColor: isDark ? AdminColors.accentSurface : const Color(0xFFF1F5F9),
          hintText: hintText,
          hintStyle: TextStyle(
            fontSize: AdminButtonConstants.fontSize,
            color: isDark ? Colors.white38 : Colors.grey,
          ),
          prefixIcon: const Icon(Icons.search, size: 18),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
          isDense: true,
          // Explicitly remove all borders
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}
