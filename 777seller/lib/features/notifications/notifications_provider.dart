import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/router/app_router.dart';
import '../../core/services/notification_service.dart';
import '../../core/storage/hive_cache.dart';
import '../transactions/transactions_provider.dart';

class NotificationItem {
  final String id;
  final String title;
  final String body;
  final String timestamp;
  final bool isRead;
  final String type; // 'approved', 'rejected', 'verified', 'info'
  final String? txId;
  final double? amountUsdt;
  final double? payoutInr;
  final String? network;
  final String? utr;

  NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.timestamp,
    this.isRead = false,
    this.type = 'info',
    this.txId,
    this.amountUsdt,
    this.payoutInr,
    this.network,
    this.utr,
  });

  NotificationItem copyWith({
    String? id,
    String? title,
    String? body,
    String? timestamp,
    bool? isRead,
    String? type,
    String? txId,
    double? amountUsdt,
    double? payoutInr,
    String? network,
    String? utr,
  }) {
    return NotificationItem(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      type: type ?? this.type,
      txId: txId ?? this.txId,
      amountUsdt: amountUsdt ?? this.amountUsdt,
      payoutInr: payoutInr ?? this.payoutInr,
      network: network ?? this.network,
      utr: utr ?? this.utr,
    );
  }
}

class NotificationsNotifier extends StateNotifier<List<NotificationItem>> {
  bool _isInitialSync = true;

  NotificationsNotifier() : super([]) {
    _loadPersistedNotifications();
  }

  void _loadPersistedNotifications() {
    // Loaded state begins empty or restored on transaction sync
    state = [];
  }

  /// Synchronize notification feed with transactions fetched from backend
  void syncFromTransactions(List<TransactionModel> transactions) {
    final currencyFormatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );

    final List<NotificationItem> items = [];

    for (final tx in transactions) {
      final st = tx.status.toLowerCase().trim();
      final isPaid = st == 'paid' || tx.payout?.status == 'paid';
      final isApproved = st == 'approved' || isPaid;
      final isRejected = st == 'rejected';
      final isVerified = st == 'verified';

      if (!isApproved && !isRejected && !isVerified) {
        continue;
      }

      final amountStr = tx.amountUsdt.toStringAsFixed(
        tx.amountUsdt.truncateToDouble() == tx.amountUsdt ? 0 : 2,
      );
      final payoutAmount = tx.payout?.amountInr ??
          (tx.amountUsdt * (tx.rateLockedInr > 0 ? tx.rateLockedInr : 90.0));
      final payoutStr = currencyFormatter.format(payoutAmount);
      final refStr = tx.payout?.payoutReference != null &&
              tx.payout!.payoutReference!.trim().isNotEmpty
          ? ' (UTR: ${tx.payout!.payoutReference})'
          : '';

      final String type = isApproved
          ? 'approved'
          : (isRejected ? 'rejected' : 'verified');
      final String id = 'tx_${tx.id}_$type';

      final String title = isApproved
          ? 'Deposit Approved (भुगतान स्वीकृत) ✅'
          : (isRejected
              ? 'Deposit Rejected (डिपॉजिट अस्वीकृत) ❌'
              : 'Deposit Verified (सत्यापित) ⚡');

      final String body = isApproved
          ? 'Your deposit of $amountStr USDT (${tx.network}) was APPROVED! Payout of $payoutStr has been initiated$refStr.'
          : (isRejected
              ? 'Your deposit of $amountStr USDT (${tx.network}) was REJECTED by Admin. Please check your TXID or contact support.'
              : 'Your deposit of $amountStr USDT (${tx.network}) has been verified on the blockchain. Processing payout.');

      final String ts = tx.payout?.paidAt ?? tx.createdAt;

      // Check if user previously marked this as read
      final bool isRead = HiveCache.notificationsBox.get(
        'read_$id',
        defaultValue: false,
      ) as bool;

      // Check if user was already alerted on screen
      final bool isAlerted = HiveCache.notificationsBox.get(
        'alerted_$id',
        defaultValue: false,
      ) as bool;

      final notifItem = NotificationItem(
        id: id,
        title: title,
        body: body,
        timestamp: ts,
        isRead: isRead,
        type: type,
        txId: tx.id,
        amountUsdt: tx.amountUsdt,
        payoutInr: payoutAmount,
        network: tx.network,
        utr: tx.payout?.payoutReference,
      );

      items.add(notifItem);

      // Trigger real-time OS notification + in-app floating banner if this is a live update
      if (!_isInitialSync && !isAlerted) {
        HiveCache.notificationsBox.put('alerted_$id', true);
        if (type == 'approved' || type == 'rejected') {
          _showInAppAlert(notifItem);
          NotificationService.instance.showNotification(
            id: notifItem.id.hashCode,
            title: notifItem.title,
            body: notifItem.body,
            isApproved: type == 'approved',
          );
        }
      } else if (_isInitialSync) {
        HiveCache.notificationsBox.put('alerted_$id', true);
        // If there is an unread approved or rejected transaction, also post to Android notification tray
        if (!isRead && (type == 'approved' || type == 'rejected')) {
          NotificationService.instance.showNotification(
            id: notifItem.id.hashCode,
            title: notifItem.title,
            body: notifItem.body,
            isApproved: type == 'approved',
          );
        }
      }
    }

    _isInitialSync = false;

    // Sort newest to oldest
    items.sort((a, b) {
      final aDate = DateTime.tryParse(a.timestamp) ?? DateTime.now();
      final bDate = DateTime.tryParse(b.timestamp) ?? DateTime.now();
      return bDate.compareTo(aDate);
    });

    state = items;
  }

  void _showInAppAlert(NotificationItem item) {
    final isApproved = item.type == 'approved';
    try {
      rootScaffoldMessengerKey.currentState?.removeCurrentSnackBar();
      rootScaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          backgroundColor:
              isApproved ? const Color(0xFF138808) : const Color(0xFFD32F2F),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          duration: const Duration(seconds: 6),
          content: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isApproved
                      ? Icons.check_circle_rounded
                      : Icons.cancel_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    } catch (_) {}
  }

  void markAsRead(String id) {
    HiveCache.notificationsBox.put('read_$id', true);
    state = state.map((item) {
      if (item.id == id) {
        return item.copyWith(isRead: true);
      }
      return item;
    }).toList();
  }

  void markAllAsRead() {
    for (final item in state) {
      HiveCache.notificationsBox.put('read_${item.id}', true);
    }
    state = state.map((item) => item.copyWith(isRead: true)).toList();
  }

  void clearAll() {
    state = [];
  }
}

final notificationsNotifierProvider =
    StateNotifierProvider<NotificationsNotifier, List<NotificationItem>>((ref) {
  return NotificationsNotifier();
});
