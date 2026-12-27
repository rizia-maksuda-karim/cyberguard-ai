import 'package:flutter/material.dart';

import 'backend.dart';
import 'theme.dart';

// ─────────────────────────────────────────────
// Shared details bottom sheet
// (also usable from the Live Monitor screen later)
// ─────────────────────────────────────────────
void showThreatDetailsSheet(
  BuildContext context, {
  required String attackType,
  required String ip,
  required int risk,
  required String country,
  required List<String> reasons,
  required Color color,
}) {
  final messenger = ScaffoldMessenger.of(context);

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetCtx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.shield_rounded, color: color, size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    attackType,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _DetailRow(label: 'IP Address', value: ip),
            _DetailRow(label: 'Attack Type', value: attackType),
            _DetailRow(label: 'Country', value: country),
            const SizedBox(height: 6),
            Row(
              children: [
                const Expanded(
                  child: Text('Risk Score',
                      style:
                          TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                ),
                Text('$risk / 100',
                    style: TextStyle(
                      color: color,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    )),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (risk / 100).clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: AppColors.cardBorder.withOpacity(0.5),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Why flagged',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            for (final r in reasons)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 6, right: 10),
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                            color: color, shape: BoxShape.circle),
                      ),
                    ),
                    Expanded(
                      child: Text(r,
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 13)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 20),
            Material(
              color: Colors.transparent,
              child: Ink(
                height: 52,
                decoration: BoxDecoration(
                  gradient: AppColors.accentGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    Navigator.of(sheetCtx).pop();
                    final message = ip == 'Unknown'
                        ? 'This threat has no IP address to block'
                        : await Backend.instance.blockIp(ip, attackType);
                    messenger.showSnackBar(SnackBar(content: Text(message)));
                  },
                  child: const Center(
                    child: Text(
                      'Block IP',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style:
                    const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          ),
          Text(value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              )),
        ],
      ),
    );
  }
}
