import 'package:flutter/material.dart';
import '../../core/theme.dart';

class CyberButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool isPrimary;
  final IconData? icon;

  const CyberButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isPrimary = true,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      height: 56,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: isPrimary ? MozStyles.electricYellow : Colors.transparent,
          foregroundColor: isPrimary ? Colors.black : MozStyles.electricYellow,
          shadowColor: isPrimary ? MozStyles.electricYellow.withValues(alpha: 0.4) : null,
          elevation: isPrimary ? 8 : 0,
          side: isPrimary 
              ? BorderSide.none 
              : const BorderSide(color: MozStyles.electricYellow, width: 2),
          shape: const BeveledRectangleBorder(
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(10),
              bottomRight: Radius.circular(10),
            ),
          ),
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
