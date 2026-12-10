package org.needlezero.companion;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.SharedPreferences;
import android.widget.Toast;

/** Shared application-private appearance settings; never runs plugin code. */
final class PluginStore {
    private final Activity owner;
    private final SharedPreferences prefs;
    private final Runnable onChanged;
    PluginStore(Activity owner,Runnable onChanged) {
        this.owner=owner;this.onChanged=onChanged;
        prefs=owner.getSharedPreferences("global_plugins",Activity.MODE_PRIVATE);
    }
    private int installed(ThemeCatalog.Theme t){return prefs.getInt("theme-"+t.id,0);}
    private String active(){return prefs.getString("active","");}
    ThemeCatalog.Theme selected(){
        String token=active();
        for(ThemeCatalog.Theme t:ThemeCatalog.ALL)
            if(t.token().equals(token))return ThemeCatalog.approved(token,installed(t));
        return null;
    }
    private void save(ThemeCatalog.Theme t,int operation){
        int v=installed(t);String a=active();SharedPreferences.Editor edit=prefs.edit();
        boolean same=a.startsWith(t.id+":");
        switch(operation){
            case 0: if(v>=t.version)return;if(same)edit.remove("active");edit.putInt("theme-"+t.id,t.version);break;
            case 1: if(v!=t.version)return;edit.putString("active",t.token());break;
            case 2: if(same)edit.remove("active");break;
            case 3: if(same)edit.remove("active");edit.remove("theme-"+t.id);break;
            default:return;
        }
        if(!edit.commit()){Toast.makeText(owner,"Could not save plugin settings",Toast.LENGTH_SHORT).show();return;}
        onChanged.run();show();
    }
    boolean focus(){return prefs.getBoolean("focus",false);}
    void show(){
        String[] labels=new String[ThemeCatalog.ALL.length];
        for(int i=0;i<labels.length;i++){
            ThemeCatalog.Theme t=ThemeCatalog.ALL[i];int v=installed(t);
            String state=v==0?"available":v<t.version?"update available / disabled":v>t.version?"newer installed / disabled":t.token().equals(active())?"enabled":"installed / disabled";
            labels[i]=t.name+" v"+t.version+" | "+state;
        }
        new AlertDialog.Builder(owner).setTitle("Global plugins · appearance only").setItems(labels,(d,i)->actions(ThemeCatalog.ALL[i])).setNeutralButton(focus()?"Disable focus":"Enable focus",(d,i)->{if(prefs.edit().putBoolean("focus",!focus()).commit())onChanged.run();else Toast.makeText(owner,"Could not save settings",Toast.LENGTH_SHORT).show();}).setNegativeButton("Close",null).show();
    }
    private void actions(ThemeCatalog.Theme t){
        int v=installed(t);boolean enabled=v==t.version&&t.token().equals(active());
        java.util.ArrayList<String> labels=new java.util.ArrayList<>();java.util.ArrayList<Integer> operations=new java.util.ArrayList<>();
        if(v<t.version){labels.add(v==0?"Install":"Update");operations.add(0);}
        if(v==t.version&&!enabled){labels.add("Enable…");operations.add(1);}
        if(enabled){labels.add("Disable");operations.add(2);}
        if(v>0){labels.add("Uninstall");operations.add(3);}
        new AlertDialog.Builder(owner).setTitle(t.name+" · appearance only").setItems(labels.toArray(new String[0]),(d,i)->{
            int op=operations.get(i);
            if(op==1)new AlertDialog.Builder(owner).setTitle("Plugin permission").setMessage("Allow this theme to change Needle Zero appearance only? It cannot access credentials, playback or the network.").setPositiveButton("Allow",(a,b)->save(t,1)).setNegativeButton("Cancel",(a,b)->show()).show();
            else save(t,op);
        }).setNegativeButton("Back",(d,i)->show()).show();
    }
}
