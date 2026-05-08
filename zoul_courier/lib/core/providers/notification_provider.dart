import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/notification_model.dart';

/// مزود الإشعارات للمندوب
class NotificationProvider extends ChangeNotifier {
  List<NotificationModel> _notifications = [];
  int _unreadCount = 0;
  bool _isLoading = false;
  int _currentPage = 1;
  bool _hasMore = true;

  List<NotificationModel> get notifications => _notifications;
  int get unreadCount => _unreadCount;
  bool get isLoading => _isLoading;
  bool get hasMore => _hasMore;

  /// تحميل الإشعارات
  Future<void> loadNotifications({bool refresh = false}) async {
    if (_isLoading) return;
    if (refresh) {
      _currentPage = 1;
      _hasMore = true;
    }
    if (!_hasMore && !refresh) return;

    _isLoading = true;
    notifyListeners();

    try {
      final result = await ApiService.get(
        '/notifications',
        queryParams: {'page': '$_currentPage', 'limit': '20'},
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

        _hasMore = newNotifications.length >= 20;
        _currentPage++;
      }
    } catch (e) {
      debugPrint('Load notifications error: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  /// تحميل عدد الإشعارات غير المقروءة
  Future<void> loadUnreadCount() async {
    try {
      final result = await ApiService.get('/notifications/unread-count');
      if (result['success'] == true) {
        _unreadCount = result['count'] ?? 0;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Unread count error: $e');
    }
  }

  /// تعليم إشعار كمقروء
  Future<void> markAsRead(String notificationId) async {
    try {
      await ApiService.put('/notifications/$notificationId/read');
      final index = _notifications.indexWhere((n) => n.id == notificationId);
      if (index != -1 && !_notifications[index].isRead) {
        _notifications[index] = NotificationModel(
          id: _notifications[index].id,
          userId: _notifications[index].userId,
          type: _notifications[index].type,
          title: _notifications[index].title,
          body: _notifications[index].body,
          data: _notifications[index].data,
          isRead: true,
          createdAt: _notifications[index].createdAt,
        );
        if (_unreadCount > 0) _unreadCount--;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Mark as read error: $e');
    }
  }

  /// تعليم الكل كمقروء
  Future<void> markAllAsRead() async {
    try {
      await ApiService.put('/notifications/read-all');
      _notifications = _notifications.map((n) => NotificationModel(
        id: n.id,
        userId: n.userId,
        type: n.type,
        title: n.title,
        body: n.body,
        data: n.data,
        isRead: true,
        createdAt: n.createdAt,
      )).toList();
      _unreadCount = 0;
      notifyListeners();
    } catch (e) {
      debugPrint('Mark all read error: $e');
    }
  }

  /// حذف إشعار
  Future<void> deleteNotification(String notificationId) async {
    try {
      await ApiService.post('/notifications/$notificationId/delete');
      final notif = _notifications.firstWhere((n) => n.id == notificationId);
      if (!notif.isRead && _unreadCount > 0) _unreadCount--;
      _notifications.removeWhere((n) => n.id == notificationId);
      notifyListeners();
    } catch (e) {
      debugPrint('Delete notification error: $e');
    }
  }

  /// إضافة إشعار جديد (من Socket.io)
  void addNotification(NotificationModel notification) {
    _notifications.insert(0, notification);
    if (!notification.isRead) _unreadCount++;
    notifyListeners();
  }

  /// مسح البيانات (عند تسجيل الخروج)
  void clear() {
    _notifications = [];
    _unreadCount = 0;
    _currentPage = 1;
    _hasMore = true;
    notifyListeners();
  }
}
