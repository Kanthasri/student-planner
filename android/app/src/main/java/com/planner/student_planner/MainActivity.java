package com.planner.student_planner;

import android.Manifest;
import android.app.AlarmManager;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Build;

import androidx.annotation.NonNull;

import java.util.HashSet;
import java.util.Set;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * Main FlutterActivity exposing a native Java MethodChannel for scheduling
 * and cancelling task/class reminders via Android AlarmManager.
 */
public class MainActivity extends FlutterActivity {
    private static final String REMINDER_CHANNEL = "com.planner.student_planner/reminders";
    private final Set<Integer> scheduledIds = new HashSet<>();

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);

        NotificationManager notificationManager =
                (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
        if (notificationManager != null) {
            ReminderAlarmReceiver.ensureNotificationChannel(notificationManager);
        }

        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), REMINDER_CHANNEL)
                .setMethodCallHandler(this::handleMethodCall);
    }

    private void handleMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        switch (call.method) {
            case "scheduleReminder": {
                Integer id = call.argument("id");
                String title = call.argument("title");
                String body = call.argument("body");
                Number triggerAtMillis = call.argument("triggerAtMillis");
                if (id == null || triggerAtMillis == null) {
                    result.error("INVALID_ARGS", "Reminder id and triggerAtMillis are required.", null);
                    return;
                }
                boolean scheduled = scheduleReminder(
                        id,
                        title != null ? title : "Student Planner Reminder",
                        body != null ? body : "",
                        triggerAtMillis.longValue()
                );
                result.success(scheduled);
                break;
            }
            case "cancelReminder": {
                Integer id = call.argument("id");
                if (id == null) {
                    result.error("INVALID_ARGS", "Reminder id is required.", null);
                    return;
                }
                cancelReminder(id);
                result.success(true);
                break;
            }
            case "getPendingCount": {
                result.success(scheduledIds.size());
                break;
            }
            case "hasNotificationPermission": {
                result.success(hasNotificationPermission());
                break;
            }
            default:
                result.notImplemented();
                break;
        }
    }

    private boolean hasNotificationPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            return checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)
                    == PackageManager.PERMISSION_GRANTED;
        }
        return true;
    }

    private boolean scheduleReminder(int id, String title, String body, long triggerAtMillis) {
        AlarmManager alarmManager = (AlarmManager) getSystemService(Context.ALARM_SERVICE);
        if (alarmManager == null) {
            return false;
        }
        Intent intent = new Intent(this, ReminderAlarmReceiver.class);
        intent.putExtra(ReminderAlarmReceiver.EXTRA_REMINDER_ID, id);
        intent.putExtra(ReminderAlarmReceiver.EXTRA_TITLE, title);
        intent.putExtra(ReminderAlarmReceiver.EXTRA_BODY, body);

        PendingIntent pendingIntent = PendingIntent.getBroadcast(
                this,
                id,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
        );

        long safeTrigger = Math.max(triggerAtMillis, System.currentTimeMillis() + 1000L);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarmManager.canScheduleExactAlarms()) {
            alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, safeTrigger, pendingIntent);
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, safeTrigger, pendingIntent);
        } else {
            alarmManager.setExact(AlarmManager.RTC_WAKEUP, safeTrigger, pendingIntent);
        }
        scheduledIds.add(id);
        return true;
    }

    private void cancelReminder(int id) {
        AlarmManager alarmManager = (AlarmManager) getSystemService(Context.ALARM_SERVICE);
        Intent intent = new Intent(this, ReminderAlarmReceiver.class);
        PendingIntent pendingIntent = PendingIntent.getBroadcast(
                this,
                id,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
        );
        if (alarmManager != null) {
            alarmManager.cancel(pendingIntent);
        }
        scheduledIds.remove(id);
    }
}
