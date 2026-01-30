import 'package:flutter/material.dart';
import '../../core/theme.dart';

class HostOverlay extends StatelessWidget {
  final VoidCallback onClose;

  const HostOverlay({super.key, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.8),
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: MozStyles.matteBlack,
            border: Border.all(color: MozStyles.electricYellow),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'ایجاد اتاق',
                style: TextStyle(
                  color: MozStyles.electricYellow,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'کد اتاق: 1234',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  letterSpacing: 8,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: onClose,
                style: ElevatedButton.styleFrom(
                  backgroundColor: MozStyles.electricYellow,
                  foregroundColor: Colors.black,
                ),
                child: const Text('بستن'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
