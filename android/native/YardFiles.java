package com.enoootina.floweryard3d;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.concurrent.atomic.AtomicReference;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

/** A single document chosen by the player. No storage permission or persistent URI grants. */
public final class YardFiles extends GodotPlugin {
    private static final int EXPORT = 4983, IMPORT = 4984;
    private static final int LIMIT = 4 * 1024 * 1024;
    private final AtomicBoolean busy = new AtomicBoolean();
    private final AtomicReference<String> result = new AtomicReference<>("");
    private volatile String buffer = "";

    public YardFiles(Godot godot) { super(godot); }
    @Override public String getPluginName() { return "YardFiles"; }

    @UsedByGodot public boolean choose(String data) {
        Activity a = getActivity();
        if (a == null || data.length() > LIMIT || !busy.compareAndSet(false,true)) return false;
        buffer = data;
        boolean writing = !data.isEmpty();
        a.runOnUiThread(() -> {
            try {
                Intent intent = new Intent(writing ? Intent.ACTION_CREATE_DOCUMENT : Intent.ACTION_OPEN_DOCUMENT);
                intent.addCategory(Intent.CATEGORY_OPENABLE);
                intent.setType(writing ? "application/octet-stream" : "*/*");
                if (writing) intent.putExtra(Intent.EXTRA_TITLE,"Flower-Yard.yard");
                a.startActivityForResult(intent, writing ? EXPORT : IMPORT);
            } catch (Exception e) { finish("error"); }
        });
        return true;
    }

    private void finish(String text) {
        buffer = "";
        result.set(text);
        busy.set(false);
    }

    @UsedByGodot public String takeResult() { return result.getAndSet(""); }

    @Override public void onMainActivityResult(int requestCode, int resultCode, Intent data) {
        if ((requestCode != IMPORT && requestCode != EXPORT) || !busy.get()) return;
        Activity a = getActivity();
        if (a == null || resultCode != Activity.RESULT_OK || data == null || data.getData() == null) {
            finish("cancel"); return;
        }
        Uri uri = data.getData();
        if (!"content".equals(uri.getScheme())) { finish("error"); return; }
        new Thread(() -> {
            try {
                if (requestCode == EXPORT) {
                    try (OutputStream out = a.getContentResolver().openOutputStream(uri, "wt")) {
                        out.write(buffer.getBytes("UTF-8"));
                    }
                    finish("saved");
                } else {
                    ByteArrayOutputStream file = new ByteArrayOutputStream();
                    try (InputStream in = a.getContentResolver().openInputStream(uri)) {
                        byte[] chunk = new byte[16384];
                        int n;
                        while ((n = in.read(chunk)) != -1) {
                            if (file.size()+n > LIMIT) { finish("error"); return; }
                            file.write(chunk,0,n);
                        }
                    }
                    String text = file.toString("UTF-8");
                    finish(text.startsWith("YARD13|") ? text : "error");
                }
            } catch (Exception e) { finish("error"); }
        }, "YardDocument").start();
    }
}
