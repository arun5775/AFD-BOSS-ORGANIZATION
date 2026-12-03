package com.example.afd_boss_organization;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.os.Build;
import android.os.Bundle;
import androidx.annotation.NonNull;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterActivity {
    public static final String CHANNEL_NAME = "tkg_nexus/runtime";
    public static final String ACTION_REQUEST_BOT_STOP = "com.tkg.futuristic.v5.REQUEST_BOT_STOP";
    public static final String ACTION_RUNTIME_ENDED = "com.tkg.futuristic.v5.RUNTIME_ENDED";

    private static MethodChannel runtimeChannel;
    private boolean receiverRegistered = false;

    private final BroadcastReceiver botControlReceiver = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            if (intent == null || intent.getAction() == null || runtimeChannel == null) return;
            String action = intent.getAction();
            if (ACTION_REQUEST_BOT_STOP.equals(action)) {
                String reason = intent.getStringExtra("reason");
                if (reason == null || reason.isEmpty()) reason = "NOTIFICATION_STOP";
                runtimeChannel.invokeMethod("stopBotRequested", reason);
            } else if (ACTION_RUNTIME_ENDED.equals(action)) {
                String reason = intent.getStringExtra("reason");
                if (reason == null || reason.isEmpty()) reason = "SERVICE_STOPPED";
                runtimeChannel.invokeMethod("runtimeEnded", reason);
            }
        }
    };

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        registerBotReceiver();
    }

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        runtimeChannel = new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), CHANNEL_NAME);
        runtimeChannel.setMethodCallHandler(this::handleMethodCall);
        registerBotReceiver();
    }

    private void handleMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        switch (call.method) {
            case "startForeground": {
                String interval = call.argument("interval");
                String intervalLabel = call.argument("intervalLabel");
                if (interval == null || interval.isEmpty()) interval = "wingo30sec";
                if (intervalLabel == null || intervalLabel.isEmpty()) intervalLabel = interval;

                Intent svcIntent = new Intent(this, BotForegroundService.class);
                svcIntent.setAction(BotForegroundService.ACTION_START);
                svcIntent.putExtra("interval", interval);
                svcIntent.putExtra("intervalLabel", intervalLabel);

                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    startForegroundService(svcIntent);
                } else {
                    startService(svcIntent);
                }
                result.success("FOREGROUND_STARTED:" + interval + ":" + intervalLabel);
                break;
            }
            case "updateStatus": {
                String status = call.argument("status");
                if (status == null || status.isEmpty()) {
                    status = "Monitoring selected WinGo game";
                }
                result.success(status);
                break;
            }
            case "stopForeground": {
                String reason = call.argument("reason");
                if (reason == null || reason.isEmpty()) reason = "USER_STOP";
                Intent svcIntent = new Intent(this, BotForegroundService.class);
                svcIntent.setAction(BotForegroundService.ACTION_STOP);
                svcIntent.putExtra("reason", reason);
                startService(svcIntent);
                result.success("FOREGROUND_STOPPED:" + reason);
                break;
            }
            default:
                result.notImplemented();
                break;
        }
    }

    private void registerBotReceiver() {
        if (receiverRegistered) return;
        IntentFilter filter = new IntentFilter();
        filter.addAction(ACTION_REQUEST_BOT_STOP);
        filter.addAction(ACTION_RUNTIME_ENDED);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(botControlReceiver, filter, Context.RECEIVER_NOT_EXPORTED);
        } else {
            registerReceiver(botControlReceiver, filter);
        }
        receiverRegistered = true;
    }

    @Override
    protected void onDestroy() {
        if (receiverRegistered) {
            try {
                unregisterReceiver(botControlReceiver);
            } catch (IllegalArgumentException ignored) {}
            receiverRegistered = false;
        }
        runtimeChannel = null;
        super.onDestroy();
    }
}
