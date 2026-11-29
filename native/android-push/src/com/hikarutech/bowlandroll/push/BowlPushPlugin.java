package com.hikarutech.bowlandroll.push;

import android.app.Activity;
import android.content.Context;
import android.content.pm.PackageManager;
import android.os.Build;
import android.view.View;

import com.google.android.gms.tasks.OnFailureListener;
import com.google.android.gms.tasks.OnSuccessListener;
import com.google.firebase.FirebaseApp;
import com.google.firebase.FirebaseOptions;
import com.google.firebase.messaging.FirebaseMessaging;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;
import org.json.JSONArray;
import org.json.JSONObject;

import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

public class BowlPushPlugin extends GodotPlugin {
    private static final int PERMISSION_REQUEST = 4401;
    private static volatile BowlPushPlugin current;
    private volatile boolean foreground = true;
    private volatile boolean configured = false;

    public BowlPushPlugin(Godot godot) {
        super(godot);
    }

    static BowlPushPlugin current() {
        return current;
    }

    boolean isForeground() {
        return foreground;
    }

    void emitToken(String token) {
        emitSignal("token_changed", token);
    }

    void emitOpened(String json) {
        emitSignal("opened", json);
    }

    @Override
    public String getPluginName() {
        return "BowlPush";
    }

    @Override
    public List<String> getPluginMethods() {
        return Arrays.asList("configure", "request_permission", "token", "consume_open", "permission_state");
    }

    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> signals = new HashSet<>();
        signals.add(new SignalInfo("token_changed", String.class));
        signals.add(new SignalInfo("opened", String.class));
        return signals;
    }

    @Override
    public View onMainCreate(Activity activity) {
        current = this;
        if (activity != null) {
            BowlPushStore.ensureChannel(activity);
        }
        return null;
    }

    @Override
    public void onMainResume() {
        foreground = true;
    }

    @Override
    public void onMainPause() {
        foreground = false;
    }

    @Override
    public void onMainDestroy() {
        if (current == this) {
            current = null;
        }
    }

    @Override
    public void onMainRequestPermissionsResult(int requestCode, String[] permissions, int[] grantResults) {
        if (requestCode != PERMISSION_REQUEST) {
            return;
        }
        Activity activity = getActivity();
        if (activity != null && grantResults.length > 0 && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
            fetchToken(activity);
        }
    }

    @UsedByGodot
    public boolean configure(String json) {
        Activity activity = getActivity();
        if (activity == null || json == null || json.isEmpty()) {
            return false;
        }
        try {
            JSONObject root = new JSONObject(json);
            String packageName = activity.getPackageName();
            String projectId = text(root, "project_id");
            String applicationId = text(root, "mobilesdk_app_id");
            String apiKey = text(root, "api_key");
            String sender = text(root, "project_number");
            JSONObject info = root.optJSONObject("project_info");
            if (info != null) {
                if (projectId.isEmpty()) {
                    projectId = info.optString("project_id", "");
                }
                if (sender.isEmpty()) {
                    sender = info.optString("project_number", "");
                }
            }
            JSONArray clients = root.optJSONArray("client");
            if (clients != null) {
                for (int i = 0; i < clients.length(); i++) {
                    JSONObject client = clients.optJSONObject(i);
                    if (client == null) {
                        continue;
                    }
                    JSONObject clientInfo = client.optJSONObject("client_info");
                    String clientPackage = "";
                    if (clientInfo != null) {
                        JSONObject androidInfo = clientInfo.optJSONObject("android_client_info");
                        if (androidInfo != null) {
                            clientPackage = androidInfo.optString("package_name", "");
                        }
                        if (applicationId.isEmpty()) {
                            applicationId = clientInfo.optString("mobilesdk_app_id", "");
                        }
                    }
                    if (!clientPackage.isEmpty() && !clientPackage.equals(packageName)) {
                        applicationId = "";
                        apiKey = "";
                        continue;
                    }
                    if (clientPackage.equals(packageName) || clientPackage.isEmpty()) {
                        if (clientInfo != null && applicationId.isEmpty()) {
                            applicationId = clientInfo.optString("mobilesdk_app_id", "");
                        }
                        JSONArray keys = client.optJSONArray("api_key");
                        if (keys != null && keys.length() > 0) {
                            apiKey = keys.getJSONObject(0).optString("current_key", apiKey);
                        }
                        break;
                    }
                }
            }
            if (projectId.isEmpty() || applicationId.isEmpty() || apiKey.isEmpty()) {
                return false;
            }
            if (FirebaseApp.getApps(activity).isEmpty()) {
                FirebaseOptions.Builder builder = new FirebaseOptions.Builder()
                        .setProjectId(projectId)
                        .setApplicationId(applicationId)
                        .setApiKey(apiKey);
                if (!sender.isEmpty()) {
                    builder.setGcmSenderId(sender);
                }
                FirebaseApp.initializeApp(activity, builder.build());
            }
            FirebaseMessaging.getInstance().setAutoInitEnabled(true);
            configured = true;
            return true;
        } catch (Exception ignored) {
            return false;
        }
    }

    @UsedByGodot
    public void request_permission() {
        final Activity activity = getActivity();
        if (activity == null) {
            return;
        }
        runOnHostThread(() -> {
            BowlPushStore.ensureChannel(activity);
            if (Build.VERSION.SDK_INT < 33) {
                fetchToken(activity);
                return;
            }
            if (activity.checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED) {
                fetchToken(activity);
                return;
            }
            activity.requestPermissions(new String[]{android.Manifest.permission.POST_NOTIFICATIONS}, PERMISSION_REQUEST);
        });
    }

    @UsedByGodot
    public String token() {
        Activity activity = getActivity();
        if (activity == null) {
            return "";
        }
        return BowlPushStore.token(activity);
    }

    @UsedByGodot
    public String consume_open() {
        Activity activity = getActivity();
        if (activity == null) {
            return "";
        }
        return BowlPushStore.consumeOpen(activity);
    }

    @UsedByGodot
    public String permission_state() {
        Activity activity = getActivity();
        if (activity == null) {
            return "unknown";
        }
        if (Build.VERSION.SDK_INT < 33) {
            return "granted";
        }
        return activity.checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
                ? "granted"
                : "denied";
    }

    private void fetchToken(Context context) {
        if (!configured && FirebaseApp.getApps(context).isEmpty()) {
            return;
        }
        FirebaseMessaging.getInstance().getToken()
                .addOnSuccessListener(new OnSuccessListener<String>() {
                    @Override
                    public void onSuccess(String value) {
                        BowlPushStore.saveToken(context, value);
                    }
                })
                .addOnFailureListener(new OnFailureListener() {
                    @Override
                    public void onFailure(Exception error) {
                        // The game keeps running. The next resume asks again.
                    }
                });
    }

    private static String text(JSONObject json, String key) {
        String value = json.optString(key, "");
        return value == null ? "" : value;
    }
}
