package com.hikarutech.bowlandroll.push;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.net.Uri;
import android.os.Build;

import org.json.JSONObject;

public final class BowlPushStore {
    public static final String CHANNEL_ID = "bowl_club";
    static final String PREFS = "bowl_push";
    private static final int FLAG_UPDATE_CURRENT = 0x08000000;
    private static final int FLAG_IMMUTABLE = 0x04000000;
    private static final int FLAG_ACTIVITY_NEW_TASK = 0x10000000;
    private static final int FLAG_ACTIVITY_CLEAR_TOP = 0x04000000;

    private BowlPushStore() {}

    static SharedPreferences prefs(Context context) {
        return context.getApplicationContext().getSharedPreferences(PREFS, Context.MODE_PRIVATE);
    }

    public static void ensureChannel(Context context) {
        if (Build.VERSION.SDK_INT < 26) {
            return;
        }
        NotificationManager manager = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        if (manager == null) {
            return;
        }
        NotificationChannel channel = new NotificationChannel(CHANNEL_ID, "Club", NotificationManager.IMPORTANCE_HIGH);
        channel.setDescription("Invites, your turn, and match results.");
        manager.createNotificationChannel(channel);
    }

    public static void saveToken(Context context, String token) {
        if (token == null || token.isEmpty()) {
            return;
        }
        prefs(context).edit().putString("token", token).apply();
        BowlPushPlugin plugin = BowlPushPlugin.current();
        if (plugin != null) {
            plugin.emitToken(token);
        }
    }

    public static String token(Context context) {
        return prefs(context).getString("token", "");
    }

    public static void saveOpen(Context context, String event, String code, String from, String title, String body) {
        try {
            JSONObject json = new JSONObject();
            json.put("event", event == null ? "" : event);
            json.put("code", code == null ? "" : code);
            json.put("from", from == null ? "" : from);
            json.put("title", title == null ? "" : title);
            json.put("body", body == null ? "" : body);
            String text = json.toString();
            prefs(context).edit().putString("open", text).apply();
            BowlPushPlugin plugin = BowlPushPlugin.current();
            if (plugin != null) {
                plugin.emitOpened(text);
            }
        } catch (Exception ignored) {
            // A bad extra should not crash the tap.
        }
    }

    public static void saveOpen(Context context, Intent intent) {
        if (intent == null) {
            return;
        }
        String event = intent.getStringExtra("bowl_event");
        String code = intent.getStringExtra("bowl_code");
        String from = intent.getStringExtra("bowl_from");
        String title = intent.getStringExtra("bowl_title");
        String body = intent.getStringExtra("bowl_body");
        Uri data = intent.getData();
        if (data != null && "bowlandroll".equals(data.getScheme())) {
            if (event == null || event.isEmpty()) {
                event = data.getQueryParameter("event");
            }
            if (code == null || code.isEmpty()) {
                code = data.getQueryParameter("code");
            }
            if (from == null || from.isEmpty()) {
                from = data.getQueryParameter("from");
            }
        }
        if ((event == null || event.isEmpty()) && (code == null || code.isEmpty())) {
            return;
        }
        saveOpen(context, event, code, from, title, body);
    }

    public static String consumeOpen(Context context) {
        SharedPreferences preferences = prefs(context);
        String text = preferences.getString("open", "");
        if (text != null && !text.isEmpty()) {
            preferences.edit().remove("open").apply();
        }
        return text == null ? "" : text;
    }

    public static void show(Context context, String event, String code, String from, String title, String body) {
        ensureChannel(context);
        Intent open = new Intent(context, BowlPushOpenActivity.class);
        open.putExtra("bowl_event", event);
        open.putExtra("bowl_code", code);
        open.putExtra("bowl_from", from);
        open.putExtra("bowl_title", title);
        open.putExtra("bowl_body", body);
        open.setData(Uri.parse("bowlandroll://club?event=" + Uri.encode(event) + "&code=" + Uri.encode(code)));
        open.setFlags(FLAG_ACTIVITY_NEW_TASK | FLAG_ACTIVITY_CLEAR_TOP);
        int request = (event + ":" + code).hashCode();
        PendingIntent pending = PendingIntent.getActivity(
                context,
                request,
                open,
                FLAG_UPDATE_CURRENT | FLAG_IMMUTABLE
        );
        int icon = context.getApplicationInfo().icon;
        if (icon == 0) {
            icon = android.R.drawable.stat_notify_chat;
        }
        Notification.Builder builder = Build.VERSION.SDK_INT >= 26
                ? new Notification.Builder(context, CHANNEL_ID)
                : new Notification.Builder(context);
        builder.setContentTitle(title == null || title.isEmpty() ? "Bowl & Roll" : title)
                .setContentText(body == null ? "" : body)
                .setSmallIcon(icon)
                .setAutoCancel(true)
                .setContentIntent(pending);
        NotificationManager manager = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        if (manager != null) {
            manager.notify(Math.abs(request), builder.build());
        }
    }
}
