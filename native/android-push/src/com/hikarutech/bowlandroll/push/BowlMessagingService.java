package com.hikarutech.bowlandroll.push;

import com.google.firebase.messaging.FirebaseMessagingService;
import com.google.firebase.messaging.RemoteMessage;

import java.util.Map;

public class BowlMessagingService extends FirebaseMessagingService {
    @Override
    public void onNewToken(String token) {
        BowlPushStore.saveToken(this, token);
    }

    @Override
    public void onMessageReceived(RemoteMessage message) {
        Map<String, String> data = message.getData();
        String event = data.get("event");
        String code = data.get("code");
        String from = data.get("from");
        String title = data.get("title");
        String body = data.get("body");
        if (title == null || title.isEmpty()) {
            title = "Bowl & Roll";
        }
        if (body == null) {
            body = "";
        }
        BowlPushPlugin plugin = BowlPushPlugin.current();
        if (plugin != null && plugin.isForeground()) {
            BowlPushStore.saveOpen(this, event, code, from, title, body);
            return;
        }
        BowlPushStore.show(this, event == null ? "" : event, code == null ? "" : code, from == null ? "" : from, title, body);
    }
}
