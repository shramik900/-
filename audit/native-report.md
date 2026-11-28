# ANDROID SOURCE AUDIT

## FILE LIST
audit/native/znanie3d-android/gradle.properties
audit/native/znanie3d-android/settings.gradle
audit/native/znanie3d-android/app/src/main/AndroidManifest.xml
audit/native/znanie3d-android/app/src/main/java/ru/znanie/next/MainActivity.java
audit/native/znanie3d-android/app/build.gradle
audit/native/znanie3d-android/build.gradle


================================
FILE: audit/native/znanie3d-android/gradle.properties
================================
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
android.useAndroidX=true

================================
FILE: audit/native/znanie3d-android/settings.gradle
================================
pluginManagement { repositories { google(); mavenCentral(); gradlePluginPortal() } }
dependencyResolutionManagement { repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS); repositories { google(); mavenCentral() } }
rootProject.name = "Znanie3D"
include(":app")

================================
FILE: audit/native/znanie3d-android/app/src/main/AndroidManifest.xml
================================
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.CAMERA"/>
    <uses-permission android:name="android.permission.RECORD_AUDIO"/>
    <uses-permission android:name="android.permission.READ_MEDIA_IMAGES"/>
    <uses-permission android:name="android.permission.READ_MEDIA_VIDEO"/>
    <uses-permission android:name="android.permission.READ_MEDIA_AUDIO"/>
    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32"/>
    <uses-feature android:name="android.hardware.camera" android:required="false"/>
    <uses-feature android:name="android.hardware.microphone" android:required="false"/>
    <application android:theme="@android:style/Theme.Material.Light.NoActionBar"
        android:label="Знание" android:usesCleartextTraffic="false">
        <activity android:name=".MainActivity" android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity>
    </application>
</manifest>
================================
FILE: audit/native/znanie3d-android/app/src/main/java/ru/znanie/next/MainActivity.java
================================
package ru.znanie.next;

import android.Manifest;
import android.app.Activity;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.speech.tts.TextToSpeech;
import android.speech.tts.Voice;
import android.webkit.JavascriptInterface;
import org.json.JSONArray;
import org.json.JSONObject;
import java.util.Locale;
import android.webkit.PermissionRequest;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Toast;

public class MainActivity extends Activity {
    private WebView web;
    private TextToSpeech textToSpeech;
    private boolean ttsReady = false;
    private ValueCallback<Uri[]> fileCallback;
    private PermissionRequest pendingWebPermission;
    private static final int FILE_CHOOSER = 41;
    private static final int MEDIA_PERMISSION = 42;

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        web = new WebView(this);
        setContentView(web);
        WebSettings settings = web.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        settings.setMediaPlaybackRequiresUserGesture(true);
        settings.setAllowFileAccess(true);
        settings.setAllowContentAccess(true);
        textToSpeech = new TextToSpeech(this, status -> {
            ttsReady = status == TextToSpeech.SUCCESS;
            if (ttsReady) textToSpeech.setLanguage(new Locale("ru", "RU"));
        });
        web.addJavascriptInterface(new TtsBridge(), "AndroidTTS");
        web.setWebViewClient(new WebViewClient());
        web.setWebChromeClient(new WebChromeClient() {
            @Override public boolean onShowFileChooser(WebView view, ValueCallback<Uri[]> callback,
                    FileChooserParams params) {
                if (fileCallback != null) fileCallback.onReceiveValue(null);
                fileCallback = callback;
                try { startActivityForResult(params.createIntent(), FILE_CHOOSER); }
                catch (Exception e) {
                    fileCallback = null;
                    Toast.makeText(MainActivity.this, "Не удалось открыть выбор файла", Toast.LENGTH_SHORT).show();
                    return false;
                }
                return true;
            }

            @Override public void onPermissionRequest(PermissionRequest request) {
                runOnUiThread(() -> {
                    boolean needsCamera = false, needsMic = false;
                    for (String resource : request.getResources()) {
                        if (PermissionRequest.RESOURCE_VIDEO_CAPTURE.equals(resource)) needsCamera = true;
                        if (PermissionRequest.RESOURCE_AUDIO_CAPTURE.equals(resource)) needsMic = true;
                    }
                    boolean cameraGranted = !needsCamera || Build.VERSION.SDK_INT < 23 ||
                            checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED;
                    boolean micGranted = !needsMic || Build.VERSION.SDK_INT < 23 ||
                            checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED;
                    if (cameraGranted && micGranted) request.grant(request.getResources());
                    else {
                        pendingWebPermission = request;
                        if (Build.VERSION.SDK_INT >= 23) {
                            java.util.ArrayList<String> permissions = new java.util.ArrayList<>();
                            if (needsCamera && !cameraGranted) permissions.add(Manifest.permission.CAMERA);
                            if (needsMic && !micGranted) permissions.add(Manifest.permission.RECORD_AUDIO);
                            requestPermissions(permissions.toArray(new String[0]), MEDIA_PERMISSION);
                        } else request.deny();
                    }
                });
            }

            @Override public void onPermissionRequestCanceled(PermissionRequest request) {
                if (pendingWebPermission == request) pendingWebPermission = null;
            }
        });
        web.loadUrl("file:///android_asset/index.html");
    }

    @Override public void onRequestPermissionsResult(int requestCode, String[] permissions, int[] results) {
        super.onRequestPermissionsResult(requestCode, permissions, results);
        if (requestCode == MEDIA_PERMISSION && pendingWebPermission != null) {
            boolean granted = results.length > 0;
            for (int result : results) if (result != PackageManager.PERMISSION_GRANTED) granted = false;
            if (granted) pendingWebPermission.grant(pendingWebPermission.getResources());
            else pendingWebPermission.deny();
            pendingWebPermission = null;
        }
    }

    @Override protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (requestCode == FILE_CHOOSER && fileCallback != null) {
            Uri[] result = null;
            if (resultCode == RESULT_OK && data != null && data.getData() != null) result = new Uri[]{data.getData()};
            fileCallback.onReceiveValue(result);
            fileCallback = null;
        }
    }


    private class TtsBridge {
        @JavascriptInterface public void speak(String text, String languageTag, float rate) {
            runOnUiThread(() -> {
                if (!ttsReady || textToSpeech == null) return;
                Locale locale = Locale.forLanguageTag(languageTag == null ? "ru-RU" : languageTag);
                int result = textToSpeech.setLanguage(locale);
                if (result == TextToSpeech.LANG_MISSING_DATA || result == TextToSpeech.LANG_NOT_SUPPORTED) {
                    textToSpeech.setLanguage(new Locale("ru", "RU"));
                }
                textToSpeech.setSpeechRate(Math.max(0.65f, Math.min(1.25f, rate)));
                textToSpeech.speak(text == null ? "" : text, TextToSpeech.QUEUE_FLUSH, null, "znanie-voice");
            });
        }
        @JavascriptInterface public void stop() {
            runOnUiThread(() -> { if (textToSpeech != null) textToSpeech.stop(); });
        }
        @JavascriptInterface public String getVoices() {
            JSONArray result = new JSONArray();
            if (ttsReady && textToSpeech != null && textToSpeech.getVoices() != null) {
                for (Voice voice : textToSpeech.getVoices()) {
                    try {
                        JSONObject item = new JSONObject();
                        item.put("name", voice.getName());
                        item.put("lang", voice.getLocale().toLanguageTag());
                        result.put(item);
                    } catch (Exception ignored) { }
                }
            }
            return result.toString();
        }
        @JavascriptInterface public void setVoice(String name) {
            runOnUiThread(() -> {
                if (!ttsReady || textToSpeech == null || name == null || name.isEmpty()) return;
                if (textToSpeech.getVoices() != null) {
                    for (Voice voice : textToSpeech.getVoices()) {
                        if (name.equals(voice.getName())) { textToSpeech.setVoice(voice); break; }
                    }
                }
            });
        }
    }

    @Override protected void onDestroy() {
        if (textToSpeech != null) { textToSpeech.stop(); textToSpeech.shutdown(); }
        if (web != null) web.destroy();
        super.onDestroy();
    }

    @Override public void onBackPressed() {
        if (web != null && web.canGoBack()) web.goBack();
        else super.onBackPressed();
    }
}

================================
FILE: audit/native/znanie3d-android/app/build.gradle
================================
plugins { id 'com.android.application' }

android {
    namespace 'ru.znanie.next'
    compileSdk 35

    defaultConfig {
        applicationId 'ru.znanie.next'
        minSdk 23
        targetSdk 35
        versionCode 6
        versionName '1.5.5'
    }
}

================================
FILE: audit/native/znanie3d-android/build.gradle
================================
plugins {
    id 'com.android.application' version '8.7.3' apply false
}
