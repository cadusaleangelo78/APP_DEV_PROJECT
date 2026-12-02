import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'models.dart';
import 'theme.dart';

String formatMoney(int cents) {
  final value = cents.abs() / 100;
  final parts = value.toStringAsFixed(2).split('.');
  final whole = parts.first.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return '${cents < 0 ? '-\$' : '\$'}$whole.${parts.last}';
}

String formatDate(String date) {
  final parts = date.split('-');
  if (parts.length != 3) return date;
  final months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];
  final month = int.tryParse(parts[1]);
  if (month == null || month < 1 || month > 12) return date;
  return '${months[month - 1]} ${int.tryParse(parts[2]) ?? parts[2]}, ${parts[0]}';
}

String localIsoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

class TrackFlowLogo extends StatelessWidget {
  const TrackFlowLogo({super.key, this.light = false, this.compact = false});

  final bool light;
  final bool compact;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: compact ? 29 : 34,
            height: compact ? 29 : 34,
            decoration: BoxDecoration(
              color: const Color(0xFF42B197),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.waterfall_chart_rounded,
                color: Colors.white, size: 20),
          ),
          const SizedBox(width: 9),
          Text.rich(
            TextSpan(
              text: 'track',
              style: TextStyle(
                color: light ? Colors.white : ink,
                fontSize: compact ? 19 : 23,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
              ),
              children: const [
                TextSpan(
                  text: 'flow',
                  style: TextStyle(color: Color(0xFF43B69B)),
                )
              ],
            ),
          )
        ],
      );
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.label, {super.key, this.light = false});

  final String label;
  final bool light;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
                color: Color(0xFF51B69A), shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            label.toUpperCase(),
            style: TextStyle(
              color: light ? const Color(0xFFB7DDCF) : const Color(0xFF488F80),
              fontSize: 10,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
            ),
          )
        ],
      );
}

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding ?? const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: line),
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08274338),
              blurRadius: 16,
              offset: Offset(0, 4),
            )
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: child,
        ),
      );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title,
      {super.key, this.subtitle, this.action, this.onAction});

  final String title;
  final String? subtitle;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: ink, fontSize: 15, fontWeight: FontWeight.w700)),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(subtitle!,
                      style: const TextStyle(color: muted, fontSize: 11)),
                ]
              ],
            ),
          ),
          if (action != null)
            TextButton(
              onPressed: onAction,
              child: Text(action!,
                  style: const TextStyle(
                      color: greenDark,
                      fontSize: 11,
                      fontWeight: FontWeight.w700)),
            )
        ],
      );
}

class DonutSlice {
  const DonutSlice({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final int amount;
  final Color color;
}

class ExpenseDonutChart extends StatelessWidget {
  const ExpenseDonutChart({super.key, required this.slices});

  final List<DonutSlice> slices;

  @override
  Widget build(BuildContext context) {
    final total = slices.fold<int>(0, (sum, slice) => sum + slice.amount);
    if (total == 0) return const SizedBox.shrink();
    return Tooltip(
      message: slices
          .map((slice) =>
              '${slice.label}: ${formatMoney(slice.amount)} (${(slice.amount * 100 / total).round()}%)')
          .join('\n'),
      child: SizedBox(
        height: 170,
        child: CustomPaint(
          painter: _DonutChartPainter(slices),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('TOTAL SPENT',
                    style: TextStyle(
                        color: muted,
                        fontSize: 8,
                        letterSpacing: .7,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(formatMoney(total),
                    style: const TextStyle(
                        color: ink, fontSize: 16, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  _DonutChartPainter(this.slices);

  final List<DonutSlice> slices;

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold<int>(0, (sum, slice) => sum + slice.amount);
    if (total == 0) return;
    final radius = size.shortestSide * .35;
    final center = Offset(size.width / 2, size.height / 2);
    final bounds = Rect.fromCircle(center: center, radius: radius);
    final background = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22;
    canvas.drawArc(bounds, 0, math.pi * 2, false, background);
    var start = -math.pi / 2;
    for (final slice in slices) {
      final sweep = slice.amount / total * math.pi * 2;
      final paint = Paint()
        ..color = slice.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(bounds, start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    if (slices.length != oldDelegate.slices.length) return true;
    for (var index = 0; index < slices.length; index++) {
      final current = slices[index];
      final previous = oldDelegate.slices[index];
      if (current.label != previous.label ||
          current.amount != previous.amount ||
          current.color != previous.color) {
        return true;
      }
    }
    return false;
  }
}

class EmptyPanel extends StatelessWidget {
  const EmptyPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                  color: mint, borderRadius: BorderRadius.circular(15)),
              child: Icon(icon, color: greenDark),
            ),
            const SizedBox(height: 12),
            Text(title,
                style: const TextStyle(
                    color: ink, fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 5),
            Text(message,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(color: muted, fontSize: 11, height: 1.5)),
            if (action != null) ...[
              const SizedBox(height: 8),
              TextButton(onPressed: onAction, child: Text(action!)),
            ]
          ],
        ),
      );
}

class WalletCard extends StatelessWidget {
  const WalletCard({
    super.key,
    required this.wallet,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.compact = false,
  });

  final TrackFlowWallet wallet;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool compact;

  Color get _color {
    final value =
        int.tryParse(wallet.cardColor.replaceFirst('#', ''), radix: 16);
    if (value != null && wallet.cardColor.length == 7) {
      return Color(0xFF000000 | value);
    }
    return switch (wallet.type) {
      'credit' => const Color(0xFF55798A),
      'savings' => const Color(0xFF737D9A),
      'debit' => const Color(0xFF347F71),
      _ => const Color(0xFF568C72),
    };
  }

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            _color,
            Color.lerp(_color, const Color(0xFF66B68E), .42)!
          ]),
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
                color: Color(0x1C276B58), blurRadius: 14, offset: Offset(0, 5))
          ],
        ),
        child: Stack(
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: onTap,
                child: Padding(
                  padding: EdgeInsets.all(compact ? 14 : 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              wallet.type == 'cash'
                                  ? 'CASH WALLET'
                                  : '${wallet.type.toUpperCase()} CARD',
                              style: const TextStyle(
                                  color: Color(0xDDEBFAF2),
                                  fontSize: 9,
                                  letterSpacing: 1.2,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                          const Icon(Icons.contactless_rounded,
                              color: Color(0xCCEBFAF2), size: 19),
                        ],
                      ),
                      SizedBox(height: compact ? 16 : 25),
                      const Text('Current balance',
                          style: TextStyle(
                              color: Color(0xDDEBFAF2), fontSize: 10)),
                      const SizedBox(height: 3),
                      Text(formatMoney(wallet.balance),
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: compact ? 22 : 27,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.7)),
                      const SizedBox(height: 17),
                      Row(
                        children: [
                          Expanded(
                              child: Text(
                                  wallet.lastFour == null
                                      ? (wallet.cardholderName.isEmpty
                                          ? wallet.name
                                          : wallet.cardholderName)
                                      : '${wallet.cardholderName.isEmpty ? wallet.name : wallet.cardholderName}  ···· ${wallet.lastFour}',
                                  style: const TextStyle(
                                      color: Color(0xF0F5FFF8),
                                      fontSize: 10,
                                      letterSpacing: .6))),
                          Text(wallet.bankName.toUpperCase(),
                              style: const TextStyle(
                                  color: Color(0xDDEBFAF2),
                                  fontSize: 8,
                                  letterSpacing: 1)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (onEdit != null || onDelete != null)
              Positioned(
                right: 3,
                top: 3,
                child: PopupMenuButton<String>(
                  icon: const Icon(Icons.more_horiz,
                      color: Color(0xEEFFFFFF), size: 21),
                  onSelected: (value) {
                    if (value == 'edit') onEdit?.call();
                    if (value == 'delete') onDelete?.call();
                  },
                  itemBuilder: (context) => [
                    if (onEdit != null)
                      const PopupMenuItem(
                          value: 'edit',
                          child: Text('Edit bank card or wallet')),
                    if (onDelete != null)
                      const PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete bank card or wallet')),
                  ],
                ),
              ),
          ],
        ),
      );
}

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    this.onEdit,
    this.onDelete,
  });

  final TrackFlowTransaction transaction;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final income = transaction.type == 'income';
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 1, vertical: 2),
      leading: Container(
        width: 39,
        height: 39,
        decoration: BoxDecoration(
          color: income ? const Color(0xFFE9F5EF) : const Color(0xFFFBF0E9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          income ? Icons.south_west_rounded : Icons.north_east_rounded,
          color: income ? incomeColor : expenseColor,
          size: 19,
        ),
      ),
      title: Text(transaction.description,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
              color: ink, fontSize: 12, fontWeight: FontWeight.w600)),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
            '${transaction.category} · ${transaction.walletName} · ${formatDate(transaction.date)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: muted, fontSize: 9)),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${income ? '+' : '−'}${formatMoney(transaction.amount)}',
            style: TextStyle(
                color: income ? incomeColor : expenseColor,
                fontSize: 11,
                fontWeight: FontWeight.w700),
          ),
          if (onEdit != null || onDelete != null)
            PopupMenuButton<String>(
              padding: EdgeInsets.zero,
              iconSize: 19,
              onSelected: (value) {
                if (value == 'edit') onEdit?.call();
                if (value == 'delete') onDelete?.call();
              },
              itemBuilder: (context) => [
                if (onEdit != null)
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                if (onDelete != null)
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
        ],
      ),
    );
  }
}
