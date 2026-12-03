package com.gathin.tvhome;

import android.app.Activity;
import android.app.PendingIntent;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.content.pm.PackageInstaller;
import android.net.Uri;
import android.os.Bundle;
import android.os.StrictMode;
import android.os.storage.StorageManager;
import android.os.storage.StorageVolume;
import android.text.format.Formatter;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ArrayAdapter;
import android.widget.ListView;
import android.widget.TextView;
import android.widget.Toast;

import java.io.File;
import java.io.FileInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Locale;

/** Small file browser for the remote: internal storage and USB drives. OK on a picture shows it, on video or
 *  music opens VLC (in the ROM), on an APK installs it through the system installer, which asks the user to
 *  confirm. Needs the ROM's platform-signed copy. */
public class FilesActivity extends Activity {
    static final String IMAGES = "jpg jpeg png webp gif bmp heic heif";
    private static final String VIDEOS = "mp4 mkv avi mov webm ts m2ts mpg mpeg wmv flv 3gp m4v vob iso";
    private static final String AUDIO = "mp3 flac m4a aac ogg opus wav wma";
    private static final String VLC = "org.videolan.vlc";
    private static final String ACTION_STATUS = "com.gathin.tvhome.INSTALL_STATUS";

    private final List<File> entries = new ArrayList<>();
    private final List<String> labels = new ArrayList<>();
    /** The folder shown, or null for the list of drives; root is the drive it belongs to. */
    private File folder, root;
    private ArrayAdapter<String> adapter;
    private TextView path;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        setContentView(R.layout.activity_files);
        path = findViewById(R.id.files_path);
        ListView list = findViewById(R.id.files_list);
        adapter = new ArrayAdapter<>(this, R.layout.item_file, labels);
        list.setAdapter(adapter);
        list.setEmptyView(findViewById(R.id.files_empty));
        list.setOnItemClickListener((parent, view, position, id) -> open(entries.get(position)));
        list.requestFocus();
    }

    @Override
    protected void onResume() {
        super.onResume();
        show(folder);
    }

    @Override
    public void onBackPressed() {
        if (folder == null) super.onBackPressed();
        else show(folder.equals(root) ? null : folder.getParentFile());
    }

    private void open(File file) {
        if (folder == null) root = file;
        if (file.isDirectory()) show(file);
        else if (is(file, "apk")) install(file);
        else if (is(file, IMAGES)) startActivity(new Intent(this, ImageActivity.class)
                .putExtra(ImageActivity.EXTRA_PATH, file.getAbsolutePath()));
        else if (is(file, VIDEOS)) play(file, "video/*");
        else if (is(file, AUDIO)) play(file, "audio/*");
        else Toast.makeText(this, R.string.files_unsupported, Toast.LENGTH_SHORT).show();
    }

    static boolean is(File file, String extensions) {
        String name = file.getName();
        String extension = name.substring(name.lastIndexOf('.') + 1).toLowerCase(Locale.ROOT);
        return name.indexOf('.') >= 0 && Arrays.asList(extensions.split(" ")).contains(extension);
    }

    private void play(File file, String type) {
        // VLC gets the plain path; without this Android refuses a file:// address leaving the app.
        StrictMode.setVmPolicy(new StrictMode.VmPolicy.Builder().build());
        try {
            startActivity(new Intent(Intent.ACTION_VIEW).setPackage(VLC).setDataAndType(Uri.fromFile(file), type));
        } catch (ActivityNotFoundException e) {
            Toast.makeText(this, R.string.files_unsupported, Toast.LENGTH_SHORT).show();
        }
    }

    private void show(File target) {
        folder = target;
        entries.clear();
        labels.clear();
        if (target == null) {
            for (StorageVolume volume : getSystemService(StorageManager.class).getStorageVolumes()) {
                File directory = volume.getDirectory();
                if (directory == null) continue;
                entries.add(directory);
                labels.add(volume.getDescription(this));
            }
            path.setText(R.string.files_title);
        } else {
            File[] files = target.listFiles();
            if (files != null) {
                Arrays.sort(files, (a, b) -> a.isDirectory() != b.isDirectory()
                        ? (a.isDirectory() ? -1 : 1) : a.getName().compareToIgnoreCase(b.getName()));
                for (File file : files) {
                    if (file.isHidden()) continue;
                    entries.add(file);
                    labels.add(file.isDirectory() ? file.getName() + "  /"
                            : file.getName() + "   ·   " + Formatter.formatShortFileSize(this, file.length()));
                }
            }
            path.setText(target.getAbsolutePath());
        }
        adapter.notifyDataSetChanged();
    }

    private void install(File apk) {
        Toast.makeText(this, R.string.files_installing, Toast.LENGTH_SHORT).show();
        new Thread(() -> {
            PackageInstaller installer = getPackageManager().getPackageInstaller();
            try {
                int id = installer.createSession(new PackageInstaller.SessionParams(
                        PackageInstaller.SessionParams.MODE_FULL_INSTALL));
                try (PackageInstaller.Session session = installer.openSession(id)) {
                    try (InputStream in = new FileInputStream(apk);
                         OutputStream out = session.openWrite("base.apk", 0, apk.length())) {
                        byte[] buffer = new byte[65536];
                        for (int n; (n = in.read(buffer)) > 0; ) out.write(buffer, 0, n);
                        session.fsync(out);
                    }
                    Intent status = new Intent(this, FilesActivity.class).setAction(ACTION_STATUS);
                    session.commit(PendingIntent.getActivity(this, id, status,
                            PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_MUTABLE).getIntentSender());
                }
            } catch (IOException | RuntimeException e) {
                runOnUiThread(() -> Toast.makeText(this, R.string.files_failed, Toast.LENGTH_LONG).show());
            }
        }).start();
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        if (!ACTION_STATUS.equals(intent.getAction())) return;
        int status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE);
        if (status == PackageInstaller.STATUS_PENDING_USER_ACTION) {
            Intent confirm = intent.getParcelableExtra(Intent.EXTRA_INTENT);
            if (confirm != null) startActivity(confirm);
        } else if (status != PackageInstaller.STATUS_FAILURE_ABORTED) {
            Toast.makeText(this, status == PackageInstaller.STATUS_SUCCESS
                    ? R.string.files_installed : R.string.files_failed, Toast.LENGTH_LONG).show();
        }
    }
}
