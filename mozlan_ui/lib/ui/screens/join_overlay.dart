import 'package:flutter/material.dart';
import '../../core/theme.dart';

class JoinOverlay extends StatefulWidget {
  final VoidCallback onClose;

  const JoinOverlay({super.key, required this.onClose});

  @override
  State<JoinOverlay> createState() => _JoinOverlayState();
}

class _JoinOverlayState extends State<JoinOverlay> {
  final TextEditingController _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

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
                'اتصال به اتاق',
                style: TextStyle(
                  color: MozStyles.electricYellow,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _codeController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'کد اتاق را وارد کنید',
                  hintStyle: const TextStyle(color: Colors.white38),
                  border: OutlineInputBorder(
                    borderSide: const BorderSide(color: Colors.white38),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderSide: const BorderSide(color: Colors.white38),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: const BorderSide(color: MozStyles.electricYellow),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton(
                    onPressed: widget.onClose,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white24,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('لغو'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      // Handle join logic
                      widget.onClose();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: MozStyles.electricYellow,
                      foregroundColor: Colors.black,
                    ),
                    child: const Text('اتصال'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
