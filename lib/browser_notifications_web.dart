import 'dart:html' as html;

Future<void> ensureNotificationPermission() async {
  if (!html.Notification.supported) {
    return;
  }

  if (html.Notification.permission == 'default') {
    await html.Notification.requestPermission();
  }
}

void showBrowserNotification({required String title, required String body}) {
  if (!html.Notification.supported) {
    return;
  }

  if (html.Notification.permission == 'granted') {
    html.Notification(title, body: body);
  }
}
