import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Constants for consistent dialog form styling
class AdminFormConstants {
  AdminFormConstants._();
  
  static const double inputHeight = 48.0;
  static const double inputBorderRadius = 12.0;
  static const double labelSpacing = 8.0;
  static const double fieldSpacing = 16.0;
  static const double dialogPadding = 24.0;
  static const double dialogWidth = 500.0;
}

/// Standard text input field for admin dialogs
/// Uses filled background with rounded corners, matching the Categories screen style
class AdminDialogInput extends StatelessWidget {
  const AdminDialogInput({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.prefixIcon,
    this.suffixIcon,
    this.maxLines = 1,
    this.keyboardType,
    this.validator,
    this.onChanged,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final int maxLines;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      onChanged: onChanged,
      enabled: enabled,
      style: TextStyle(
        fontSize: 14,
        color: isDark ? Colors.white : AdminColors.lightTextPrimary,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: prefixIcon != null ? Icon(prefixIcon, size: 20) : null,
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: isDark 
            ? Colors.white.withOpacity(0.05) 
            : const Color(0xFFF1F5F9),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AdminFormConstants.inputBorderRadius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AdminFormConstants.inputBorderRadius),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AdminFormConstants.inputBorderRadius),
          borderSide: const BorderSide(color: AdminColors.primaryBlue, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AdminFormConstants.inputBorderRadius),
          borderSide: const BorderSide(color: Colors.red, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AdminFormConstants.inputBorderRadius),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AdminFormConstants.inputBorderRadius),
          borderSide: BorderSide.none,
        ),
        labelStyle: TextStyle(
          color: isDark ? Colors.white60 : Colors.grey.shade600,
        ),
        hintStyle: TextStyle(
          color: isDark ? Colors.white38 : Colors.grey,
        ),
      ),
    );
  }
}

/// Dropdown field for admin dialogs with consistent styling
class AdminDialogDropdown<T> extends StatelessWidget {
  const AdminDialogDropdown({
    super.key,
    required this.value,
    required this.label,
    required this.items,
    required this.onChanged,
    this.hint,
  });

  final T? value;
  final String label;
  final List<DropdownMenuItem<T>> items;
  final void Function(T?) onChanged;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return DropdownButtonFormField<T>(
      value: value,
      items: items,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: isDark 
            ? Colors.white.withOpacity(0.05) 
            : const Color(0xFFF1F5F9),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AdminFormConstants.inputBorderRadius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AdminFormConstants.inputBorderRadius),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AdminFormConstants.inputBorderRadius),
          borderSide: const BorderSide(color: AdminColors.primaryBlue, width: 1.5),
        ),
        labelStyle: TextStyle(
          color: isDark ? Colors.white60 : Colors.grey.shade600,
        ),
      ),
      dropdownColor: isDark ? AdminColors.cardSurface : Colors.white,
      style: TextStyle(
        fontSize: 14,
        color: isDark ? Colors.white : AdminColors.lightTextPrimary,
      ),
    );
  }
}

/// Standardized dialog wrapper with consistent styling
class AdminDialog extends StatelessWidget {
  const AdminDialog({
    super.key,
    required this.title,
    required this.content,
    this.actions,
    this.width = AdminFormConstants.dialogWidth,
    this.icon,
  });

  final String title;
  final Widget content;
  final List<Widget>? actions;
  final double width;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Dialog(
      backgroundColor: isDark ? AdminColors.cardSurface : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        width: width,
        padding: const EdgeInsets.all(AdminFormConstants.dialogPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                if (icon != null) ...[
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AdminColors.primaryBlue.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      icon,
                      color: AdminColors.primaryBlue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                  iconSize: 20,
                ),
              ],
            ),
            const SizedBox(height: 24),
            // Content
            Flexible(
              child: SingleChildScrollView(
                child: content,
              ),
            ),
            // Actions
            if (actions != null) ...[
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: actions!,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Selection chip for task types, category icons, etc.
class AdminSelectionChip extends StatelessWidget {
  const AdminSelectionChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? AdminColors.primaryBlue.withOpacity(0.15)
                : (isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected 
                  ? AdminColors.primaryBlue 
                  : (isDark ? Colors.white24 : Colors.grey.shade300),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 18,
                  color: isSelected 
                      ? AdminColors.primaryBlue 
                      : (isDark ? Colors.white70 : Colors.grey.shade600),
                ),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: isSelected 
                      ? AdminColors.primaryBlue 
                      : (isDark ? Colors.white70 : AdminColors.lightTextPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Icon-only selection button for icon pickers
class AdminIconSelector extends StatelessWidget {
  const AdminIconSelector({
    super.key,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: isSelected
                ? AdminColors.primaryBlue.withOpacity(0.15)
                : (isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected 
                  ? AdminColors.primaryBlue 
                  : (isDark ? Colors.white24 : Colors.grey.shade300),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Icon(
            icon,
            size: 20,
            color: isSelected 
                ? AdminColors.primaryBlue 
                : (isDark ? Colors.white70 : Colors.grey.shade600),
          ),
        ),
      ),
    );
  }
}
