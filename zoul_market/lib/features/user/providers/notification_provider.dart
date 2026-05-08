import 'package:flutter/material.dart';
import '../../../core/services/api_service.dart';
import '../../../shared/models/notification_model.dart';

/// مزود الإشعارات
class NotificationProvider extends ChangeNotifier {
  List<NotificationModel> _notifications = [];
  int _unreadCount = 0;
  bool _isLoading = false;
  int _currentPage = 1;
  int _totalPages = 1;

  List<NotificationModel> get notifications => _notifications;
  int get unreadCount => _unreadCount;
  bool get isLoading => _isLoading;
  bool get hasMore => _currentPage < _totalPages;

  /// تحميل الإشعارات
  Future<void> loadNotifications({bool refresh = false}) async {
    if (_isLoading) return;
    
    if (refresh) {
      _currentPage = 1;
      _notifications = [];
    }

    _isLoading = true;
    notifyListeners();

    try {
      final result = await ApiService.get(
        '/notifications',
        queryParams: {
          'page': '$_currentPage',
          'limit': '20',
        },
      );

      if (result['success'] == true) {
        final List items = result['notifications'] ?? [];
        final newNotifications = items
            .map((json) => NotificationModel.fromJson(json))
            .toList();

        if (refresh) {
          _notifications = newNotifications;
        } else {
          _notifications.addAll(newNotifications);
        }

        final pagination = result['pagination'];
        if (pagination != null) {
          _totalPages = pagination['pages'] ?? 1;
          _currentPage = pagination['page'] ?? 1;
        }
      }
    } catch (e) {
      debugPrint('Load notifications error: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  /// تحميل المزيد
  Future<void> loadMore() async {
    if (!hasMore || _isLoading) return;
    _currentPage++;
    await loadNotifications();
  }

  /// تحميل عدد الإشعارات غير المقروءة
  Future<void> loadUnreadCount() async {
    try {
      final result = await ApiService.get('/notifications/unread');
      if (result['success'] == true) {
        _unreadCount = result['count'] ?? 0;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Load unread count error: $e');
    }
  }

  /// تعليم إشعار كمقروء
  Future<void> markAsRead(String notificationId) async {
    try {
      final result = await ApiService.put('/notifications/$notificationId/read');
      if (result['success'] == true) {
        final index = _notifications.indexWhere((n) => n.id == notificationId);
        if (index >= 0 && !_notifications[index].isRead) {
          _notifications[index] = NotificationModel.fromJson(result['notification']);
          _unreadCount = (_unreadCount - 1).clamp(0, 999);
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('Mark as read error: $e');
    }
  }

  /// تعليم الكل كمقروء
  Future<void> markAllAsRead() async {
    try {
      final result = await ApiService.put('/notifications/read-all');
      if (result['success'] == true) {
        _unreadCount = 0;
        await loadNotifications(refresh: true);
      }
    } catch (e) {
      debugPrint('Mark all as read error: $e');
    }
  }

  /// حذف إشعار
  Future<void> deleteNotification(String notificationId) async {
    try {
      final result = await ApiService.delete('/notifications/$notificationId');
      if (result['success'] == true) {
        final removed = _notifications.firstWhere((n) => n.id == notificationId, orElse: () => _notifications.first);
        if (!removed.isRead) {
          _unreadCount = (_unreadCount - 1).clamp(0, 999);
        }
        _notifications.removeWhere((n) => n.id == notificationId);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Delete notification error: $e');
    }
  }

  /// تحديث الإشعارات عند استقبال إشعار جديد (من Socket.io)
  void addNotification(NotificationModel notification) {
    _notifications.insert(0, notification);
    _unreadCount++;
    notifyListeners();
  }

  /// مسح البيانات
  void clear() {
    _notifications = [];
    _unreadCount = 0;
    _currentPage = 1;
    _totalPages = 1;
    notifyListeners();
  }
}
