package org.godotengine.godot.plugin;

import android.app.Activity;
import android.content.Intent;
import android.view.View;

import org.godotengine.godot.Godot;

import java.util.Collections;
import java.util.List;
import java.util.Set;

public abstract class GodotPlugin {
    public GodotPlugin(Godot godot) {}

    protected Activity getActivity() {
        return null;
    }

    protected void emitSignal(String signalName, Object... signalArgs) {}

    protected void runOnHostThread(Runnable action) {}

    public abstract String getPluginName();

    public List<String> getPluginMethods() {
        return Collections.emptyList();
    }

    public Set<SignalInfo> getPluginSignals() {
        return Collections.emptySet();
    }

    public View onMainCreate(Activity activity) {
        return null;
    }

    public void onMainResume() {}

    public void onMainPause() {}

    public void onMainDestroy() {}

    public void onMainRequestPermissionsResult(int requestCode, String[] permissions, int[] grantResults) {}

    public void onMainActivityResult(int requestCode, int resultCode, Intent data) {}
}
