package org.needlezero.companion;

import android.app.Activity;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.content.ComponentName;
import android.content.Intent;
import android.graphics.Color;
import android.media.MediaMetadata;
import android.media.session.MediaController;
import android.media.session.MediaSessionManager;
import android.media.session.PlaybackState;
import android.provider.Settings;
import android.view.View;
import android.view.KeyEvent;
import android.os.SystemClock;
import android.view.WindowInsets;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import java.util.Locale;

public final class MainActivity extends Activity {
    private static final String SPOTIFY = "com.spotify.music";
    private final Handler handler = new Handler(Looper.getMainLooper());
    private final Runnable tick = new Runnable() {
        @Override public void run() { refresh(); handler.postDelayed(this, 3000); }
    };
    private TextView status, title, position, proof, heading;
    private LinearLayout body;
    private PluginStore plugins;
    private TextView optionalTip;
    private Button previous, play, pause, next, mediaAccessButton, spotifyButton;
    private TextView setup;
    private String lastTrack = "";
    private long lastPosition = -1;
    private boolean lastPlaying;
    private long lastUpdate = -1;
    private MediaController lastController;
    private MediaSessionManager manager;
    private ComponentName access;
    private int dp(int n) { return (int) (n * getResources().getDisplayMetrics().density + .5f); }
    private TextView text(LinearLayout parent, String value, int sp, int color) {
        TextView t = new TextView(this); t.setText(value); t.setTextSize(sp); t.setTextColor(color);
        t.setPadding(0,dp(7),0,dp(7)); parent.addView(t); return t;
    }
    private Button button(LinearLayout parent, String label, View.OnClickListener action) {
        Button b = new Button(this); b.setText(label); b.setAllCaps(false); b.setOnClickListener(action);
        parent.addView(b,new LinearLayout.LayoutParams(-1,-2)); return b;
    }
    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        manager = (MediaSessionManager) getSystemService(MEDIA_SESSION_SERVICE);
        access = new ComponentName(this, MediaAccess.class);
        ScrollView scroll = new ScrollView(this); scroll.setFillViewport(true);
        body = new LinearLayout(this); body.setOrientation(LinearLayout.VERTICAL);
        body.setPadding(dp(18),dp(18),dp(18),dp(18)); body.setBackgroundColor(Color.rgb(18,18,18));
        scroll.addView(body); setContentView(scroll);
        // Accommodate system bars when Android enforces edge-to-edge layouts.
        scroll.setOnApplyWindowInsetsListener((v,insets) -> {
            if(android.os.Build.VERSION.SDK_INT >= 30) {
                android.graphics.Insets i = insets.getInsets(WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout());
                v.setPadding(i.left,i.top,i.right,i.bottom);
            }
            return insets;
        });
        heading=text(body,"Spotlite",24,Color.rgb(30,215,96));
        status=text(body,"Checking connection",17,Color.WHITE);
        setup=text(body,"",15,Color.LTGRAY);
        mediaAccessButton=button(body,"Review media access",v->openMediaSettings());
        spotifyButton=button(body,"Open Spotify",v->openSpotify());
        button(body,"Refresh connection",v->refresh());
        title=text(body,"No track information",21,Color.WHITE);
        position=text(body,"Position unavailable",15,Color.LTGRAY);
        proof=text(body,"Playback has not been verified.",14,Color.LTGRAY);
        previous=button(body,"Previous",v->send(PlaybackState.ACTION_SKIP_TO_PREVIOUS));
        play=button(body,"Play",v->send(PlaybackState.ACTION_PLAY));
        pause=button(body,"Pause",v->send(PlaybackState.ACTION_PAUSE));
        next=button(body,"Next",v->send(PlaybackState.ACTION_SKIP_TO_NEXT));
        text(body,"Privacy: Android notification access is a broad permission that can expose private notifications. Spotlite uses it only to query Spotify media sessions and does not read or transmit notification contents. You can revoke it in Settings. Spotify plays the music and adverts.",13,Color.LTGRAY);
        optionalTip=text(body,"Tip: use Plugins to customise the interface.",14,Color.LTGRAY);
        plugins=new PluginStore(this,this::applyTheme);
        button(body,"Plugins",v->plugins.show());
        applyTheme();
        disable("Checking connection");
        setupState("Open Spotify and start a song. Return here to connect.",true);
    }
    private void openSpotify(){
        Intent launch=getPackageManager().getLaunchIntentForPackage(SPOTIFY);
        if(launch==null){status.setText("Official Spotify app is not installed.");return;}
        try{startActivity(launch);}catch(RuntimeException e){status.setText("Spotify could not open.");}
    }
    private void openMediaSettings(){
        if(android.os.Build.VERSION.SDK_INT>=30){
            try{
                Intent i=new Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS);
                i.putExtra(Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME,access.flattenToString());
                startActivity(i);return;
            }catch(RuntimeException ignored){}
        }
        try{startActivity(new Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS));}
        catch(RuntimeException e){status.setText("Android notification access settings unavailable.");}
    }
    private void setupState(String message, boolean showPermission){
        setup.setText(message);setup.setVisibility(message.isEmpty()?View.GONE:View.VISIBLE);
        mediaAccessButton.setVisibility(showPermission?View.VISIBLE:View.GONE);
    }
    private void showPlayback(boolean show){
        for(View v:new View[]{title,position,proof,previous,play,pause,next})
            v.setVisibility(show?View.VISIBLE:View.GONE);
    }
    private void applyTheme(){
        ThemeCatalog.Theme t=plugins.selected();
        int bg=Color.parseColor(t==null?"#121212":t.background),fg=Color.parseColor(t==null?"#f2f2f2":t.foreground),ac=Color.parseColor(t==null?"#1ed760":t.accent);
        body.setBackgroundColor(bg);
        for(int i=0;i<body.getChildCount();i++){
            View v=body.getChildAt(i);
            if(v instanceof Button){((Button)v).setTextColor(fg);v.setBackgroundTintList(android.content.res.ColorStateList.valueOf(Color.rgb((Color.red(bg)*8+Color.red(fg)*2)/10,(Color.green(bg)*8+Color.green(fg)*2)/10,(Color.blue(bg)*8+Color.blue(fg)*2)/10)));}
            else if(v instanceof TextView)((TextView)v).setTextColor(fg);
        }
        heading.setTextColor(ac);
        optionalTip.setVisibility(plugins.focus()?View.GONE:View.VISIBLE);
    }
    @Override protected void onResume() { super.onResume(); if(plugins!=null)applyTheme(); handler.removeCallbacks(tick); tick.run(); }
    @Override protected void onPause() { handler.removeCallbacks(tick); super.onPause(); }
    private MediaController find() {
        if(manager==null) return null;
        MediaController match=null, playing=null;
        int count=0, activeCount=0;
        for(MediaController c:manager.getActiveSessions(access)) {
            if(!SPOTIFY.equals(c.getPackageName())) continue;
            match=c; count++;
            PlaybackState s=c.getPlaybackState();
            if(s!=null && (s.getState()==PlaybackState.STATE_PLAYING ||
                          s.getState()==PlaybackState.STATE_BUFFERING)) {
                playing=c; activeCount++;
            }
        }
        // Select only an unambiguous Spotify session.
        return count==1?match:activeCount==1?playing:null;
    }
    private void disable(String message) {
        status.setText(message); title.setText("No track information"); position.setText("Position unavailable");
        proof.setText("Playback has not been verified.");
        previous.setEnabled(false); play.setEnabled(false); pause.setEnabled(false); next.setEnabled(false);
        showPlayback(false);
        lastTrack=""; lastPosition=-1; lastPlaying=false; lastUpdate=-1; lastController=null;
    }
    private static boolean supports(long flags,long action) { return (flags & action) != 0; }
    private static boolean canPlay(PlaybackState p) {
        return p.getState()!=PlaybackState.STATE_PLAYING &&
            (supports(p.getActions(),PlaybackState.ACTION_PLAY) ||
             supports(p.getActions(),PlaybackState.ACTION_PLAY_PAUSE));
    }
    private static boolean canPause(PlaybackState p) {
        return p.getState()==PlaybackState.STATE_PLAYING &&
            (supports(p.getActions(),PlaybackState.ACTION_PAUSE) ||
             supports(p.getActions(),PlaybackState.ACTION_PLAY_PAUSE));
    }
    private static String safe(String s) { return s==null?"":s; }
    private static String clock(long ms) {
        long s=Math.max(0,ms)/1000;
        return String.format(Locale.ROOT,"%d:%02d",s/60,s%60);
    }
    private void refresh() {
        try {
            if(getPackageManager().getLaunchIntentForPackage(SPOTIFY)==null){
                disable("Spotify is not installed");
                setupState("Install the official Spotify app from your usual app store and sign in. Spotlite does not stream independently.",false);return;
            }
            if(android.os.Build.VERSION.SDK_INT>=27 && manager!=null &&
                !((android.app.NotificationManager)getSystemService(NOTIFICATION_SERVICE)).isNotificationListenerAccessGranted(access)) {
                disable("Media access is off");
                setupState("Review the Android permission below if you wish to connect Spotlite. If Android blocks access, leave its security restrictions enabled.",true);return;
            }
            MediaController c=find(); if(c==null) {
                disable("Waiting for Spotify");
                setupState("Open Spotify, start a song and return here. If multiple Spotify sessions are active, close the extra sessions.",false);return;
            }
            PlaybackState p=c.getPlaybackState(); if(p==null) {
                disable("Spotify has not exposed playback state");
                setupState("Start playback inside Spotify, then refresh here.",false);return;
            }
            setupState("",false);showPlayback(true);
            MediaMetadata m=c.getMetadata();
            String song=m==null?"":safe(m.getString(MediaMetadata.METADATA_KEY_TITLE));
            String artist=m==null?"":safe(m.getString(MediaMetadata.METADATA_KEY_ARTIST));
            String id=m==null?"":safe(m.getString(MediaMetadata.METADATA_KEY_MEDIA_ID));
            String key=id+"\n"+song+"\n"+artist;
            boolean playing=p.getState()==PlaybackState.STATE_PLAYING;
            String state=playing?"Playing":p.getState()==PlaybackState.STATE_PAUSED?"Paused":p.getState()==PlaybackState.STATE_BUFFERING?"Buffering":p.getState()==PlaybackState.STATE_STOPPED?"Stopped":"Other state";
            status.setText("Spotify reports: "+state);
            title.setText(song.isEmpty()?"No track information":song+(artist.isEmpty()?"":"\n"+artist));
            long pos=p.getPosition();
            long update=p.getLastPositionUpdateTime();
            long duration=m==null?0:m.getLong(MediaMetadata.METADATA_KEY_DURATION);
            long shown=pos;
            if(pos>=0 && playing && update>0 && update<=SystemClock.elapsedRealtime() &&
                !Float.isNaN(p.getPlaybackSpeed()) && !Float.isInfinite(p.getPlaybackSpeed()) && p.getPlaybackSpeed()>0) {
                double estimated=pos+(SystemClock.elapsedRealtime()-update)*(double)p.getPlaybackSpeed();
                shown=(long)Math.min(estimated,duration>0?duration:Long.MAX_VALUE);
            }
            position.setText(pos<0?"Position unavailable":(shown!=pos?"Estimated position: ":"Reported position: ")+clock(shown)+(duration>0?" / "+clock(duration):""));
            boolean sameSession=lastController!=null&&lastController.getSessionToken().equals(c.getSessionToken());
            boolean advancing=sameSession&&playing&&lastPlaying&&!song.isEmpty()&&key.equals(lastTrack)&&lastPosition>=0&&pos>lastPosition&&update>lastUpdate;
            proof.setText(advancing?"Spotify reports Playing and its media position advanced. Audio not measured.":"Waiting for an advancing reported position; audio not measured.");
            lastTrack=key; lastPosition=pos; lastPlaying=playing; lastUpdate=update; lastController=c;
            long a=p.getActions(); previous.setEnabled(supports(a,PlaybackState.ACTION_SKIP_TO_PREVIOUS));
            next.setEnabled(supports(a,PlaybackState.ACTION_SKIP_TO_NEXT));
            play.setEnabled(canPlay(p));
            pause.setEnabled(canPause(p));
        } catch(SecurityException e) {
            disable("Android has not granted media access");
            setupState("Review notification access in Android Settings if you wish to connect. Do not override Android security restrictions.",true);
        } catch(RuntimeException e) {
            disable("Spotify session unavailable");
            setupState("Open Spotify and try Refresh connection.",true);
        }
    }
    private void toggle(MediaController c) {
        c.dispatchMediaButtonEvent(new KeyEvent(KeyEvent.ACTION_DOWN,KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE));
        c.dispatchMediaButtonEvent(new KeyEvent(KeyEvent.ACTION_UP,KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE));
    }
    private void send(long action) {
        try {
            MediaController c=find(); if(c==null) { refresh(); return; }
            PlaybackState p=c.getPlaybackState(); if(p==null) { refresh(); return; }
            long a=p.getActions();
            MediaController.TransportControls t=c.getTransportControls();
            if(action==PlaybackState.ACTION_PLAY && canPlay(p)) {
                if(supports(a,action)) t.play(); else toggle(c);
            } else if(action==PlaybackState.ACTION_PAUSE && canPause(p)) {
                if(supports(a,action)) t.pause(); else toggle(c);
            }
            else if(action==PlaybackState.ACTION_SKIP_TO_PREVIOUS&&supports(a,action)) t.skipToPrevious();
            else if(action==PlaybackState.ACTION_SKIP_TO_NEXT&&supports(a,action)) t.skipToNext();
            refresh();
        } catch(RuntimeException e) { disable("Command unavailable. Retrying..."); }
    }
}
