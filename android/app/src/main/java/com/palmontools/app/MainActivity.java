package com.palmontools.app;

import android.app.*;
import android.os.Bundle;
import android.content.*;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.view.*;
import android.widget.*;
import android.text.*;
import android.net.Uri;
import org.json.*;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.text.NumberFormat;
import java.util.*;
import java.util.regex.*;

/** Native Android prototype. No WebView, external SDK or accounts. Network is limited to public catalog updates. */
public class MainActivity extends Activity {
    private int BG,CARD,INK,MUTED,ACCENT;
    private PalmonTheme theme;
    private String appearance="system";
    private final Set<String> expandedResources=new HashSet<>(),missingArt=new HashSet<>();
    private final android.util.LruCache<String,android.graphics.Bitmap> images=new android.util.LruCache<String,android.graphics.Bitmap>(16*1024*1024){
        @Override protected int sizeOf(String key,android.graphics.Bitmap bitmap){return bitmap.getByteCount();}
    };
    private static final String[] LANGS={"en","de","ja","ko","zh-Hans","zh-Hant","th"};
    private static final String[] LANGUAGE_NAMES={"English","Deutsch","日本語","한국어","简体中文","繁體中文","ไทย"};
    private static final String[] ROMAN={"0","I","II","III","IV","V","VI"};
    private final Map<String,String> strings=new HashMap<>();
    private Engine engine; private ProgressCodec codec; private JSONObject library,active,helpTopics;
    private CatalogUpdates.Store catalogStore; private CatalogUpdates.State catalogState;
    private android.window.OnBackInvokedCallback predictiveBack;
    private boolean updateBusy,autoChecked,resumed,ready; private int restoredScroll; private String updateStatus="",updateError="";
    private String pendingProfile=""; private Intent deferredDocument; private int deferredRequest;
    private LinearLayout shell,body; private ScrollView scroll;
    // Research rows keep their controls attached across edits. Only changed values are rebound.
    private LinearLayout researchSummary,researchItems;
    private Engine.Total displayedResearchTotal;
    private final Map<Integer,View> researchLayerHeaders=new LinkedHashMap<>();
    private final List<ResearchRow> researchRows=new ArrayList<>();
    private View noResearchRows;
    private int researchRefreshGeneration;
    private String screen="Home", selectedTree=null, query="", lang="en", languagePreference="system"; private boolean hide=false;
    private int dp(float v){return Math.round(v*getResources().getDisplayMetrics().density);}
    private String tr(String s){return strings.getOrDefault(s,s);}
    private String name(JSONObject o){String fallback=o.optString("display_name",o.optString("name",o.optString("label")));return strings.getOrDefault("game.id."+o.optString("name_key"),tr("game."+fallback).equals("game."+fallback)?fallback:tr("game."+fallback));}
    private String read(InputStream is)throws IOException {return read(is,25*1024*1024);}
    private String read(InputStream is,int limit)throws IOException {
        if(is==null)throw new IOException("File unavailable");
        try(InputStream in=is; ByteArrayOutputStream out=new ByteArrayOutputStream()){
            byte[] buf=new byte[8192];int n;while((n=in.read(buf))!=-1){if(out.size()+n>limit)throw new IOException("File too large");out.write(buf,0,n);}return StandardCharsets.UTF_8.newDecoder().decode(java.nio.ByteBuffer.wrap(out.toByteArray())).toString();
        }
    }
    private JSONObject asset(String p)throws Exception{return new JSONObject(read(getAssets().open(p)));}
    private JSONObject newProgress(String key)throws JSONException{return new JSONObject().put("schemaVersion",1).put(key,new JSONObject());}
    private JSONObject newProfile(String name)throws JSONException{return new JSONObject().put("id",UUID.randomUUID().toString()).put("name",name)
        .put("technology",newProgress("levels").put("modifiers",ProgressCodec.modifiers(new JSONObject(),true,false)))
        .put("buildings",newProgress("levels").put("targets",new JSONObject()).put("modifiers",ProgressCodec.modifiers(new JSONObject(),false,false)))
        .put("achievements",newProgress("stages"));}
    private void loadProfiles()throws Exception {
        String saved=getPreferences(MODE_PRIVATE).getString("profiles",null);
        if(saved==null){JSONObject p=newProfile(tr("Default profile"));library=new JSONObject().put("schemaVersion",1).put("activeID",p.getString("id")).put("profiles",new JSONArray().put(p));}
        else {if(saved.getBytes(StandardCharsets.UTF_8).length>ProgressCodec.BACKUP_LIMIT)throw new IOException("File too large");library=new JSONObject(saved);}
        // Build 1/2 stored sparse modifier dictionaries. Complete missing fields and
        // normalize their previous free-entry controls, retaining the original bytes.
        library=codec.validateLibrary(library,!getPreferences(MODE_PRIVATE).getBoolean("a4Migrated",false));selectActive();
        if(saved!=null&&!getPreferences(MODE_PRIVATE).getBoolean("a4Migrated",false)){
            android.content.SharedPreferences.Editor editor=getPreferences(MODE_PRIVATE).edit().putString("profiles",library.toString()).putString("migrationRecovery",saved).putBoolean("a4Migrated",true);
            if(!editor.commit())throw new IOException("Save failed");
        }
    }
    private void validateLibrary(JSONObject data)throws Exception {codec.validateLibrary(data,false);}
    private void selectActive()throws JSONException {
        JSONArray a=library.getJSONArray("profiles");for(int i=0;i<a.length();i++){JSONObject p=a.getJSONObject(i);if(p.getString("id").equalsIgnoreCase(library.getString("activeID"))){active=p;return;}}throw new JSONException("Active profile missing");
    }
    private void save()throws Exception {
        JSONObject candidate=codec.validateLibrary(library,false);String encoded=candidate.toString();if(encoded.getBytes(StandardCharsets.UTF_8).length>ProgressCodec.BACKUP_LIMIT)throw new IOException("File too large");
        if(!getPreferences(MODE_PRIVATE).edit().putString("profiles",encoded).putBoolean("a4Migrated",true).commit())throw new IOException("Save failed");library=candidate;selectActive();
    }
    private JSONObject part(String key)throws JSONException{return active.getJSONObject(key);}
    private JSONObject tech()throws JSONException{return part("technology").getJSONObject("levels");}
    private JSONObject snapshotOwner;
    private Engine.Snapshot techSnapshot,buildingSnapshot;
    private void refreshSnapshots(){if(snapshotOwner!=library){snapshotOwner=library;techSnapshot=null;buildingSnapshot=null;}}
    private Engine.Snapshot ts()throws JSONException{refreshSnapshots();if(techSnapshot==null)techSnapshot=engine.technology(tech(),part("technology").getJSONObject("modifiers"));return techSnapshot;}
    private Engine.Snapshot bs()throws JSONException{refreshSnapshots();if(buildingSnapshot==null){JSONObject p=part("buildings");buildingSnapshot=engine.building(p.getJSONObject("levels"),p.getJSONObject("targets"),p.getJSONObject("modifiers"),tech());}return buildingSnapshot;}
    private JSONObject stages()throws JSONException{return part("achievements").getJSONObject("stages");}
    private void localize()throws IOException {
        strings.clear();String input=read(getAssets().open("localization/"+lang+".lproj/Localizable.strings"));
        Matcher m=Pattern.compile("^\\s*\"((?:\\\\.|[^\"\\\\])*)\"\\s*=\\s*\"((?:\\\\.|[^\"\\\\])*)\"\\s*;",Pattern.MULTILINE).matcher(input);
        while(m.find())strings.put(unescape(m.group(1)),unescape(m.group(2)));
    }
    private static String unescape(String s){return s.replace("\\n","\n").replace("\\\"","\"").replace("\\\\","\\");}
    @Override public void onCreate(Bundle b){
        super.onCreate(b);if(b!=null){pendingProfile=b.getString("pendingProfile","");autoChecked=b.getBoolean("autoChecked");updateStatus=b.getString("updateStatus","");screen=b.getString("screen","Home");selectedTree=b.getString("selectedTree");query=b.getString("query","");hide=b.getBoolean("hide");restoredScroll=b.getInt("scroll");ArrayList<String> expanded=b.getStringArrayList("expanded");if(expanded!=null)expandedResources.addAll(expanded);}appearance=getPreferences(MODE_PRIVATE).getString("appearance","system");applyAppearance();
        languagePreference=getPreferences(MODE_PRIVATE).getString("lang","system");
        if(!"system".equals(languagePreference)&&!Arrays.asList(LANGS).contains(languagePreference))languagePreference="system";
        lang="system".equals(languagePreference)?DisplayFormats.language(Locale.getDefault()):languagePreference;
        try{localize();}catch(Exception ignored){}
        TextView loading=txt(tr("Loading offline data…"),20,INK);loading.setGravity(Gravity.CENTER);loading.setBackgroundColor(BG);setContentView(loading);
        new Thread(()->{
            try{
                catalogStore=new CatalogUpdates.Store(getFilesDir());
                CatalogUpdates.Snapshot bundled=CatalogUpdates.bundled((name,limit)->CatalogUpdates.read(getAssets().open(name),limit));
                String saved=getPreferences(MODE_PRIVATE).getString("profiles",null);boolean migration=!getPreferences(MODE_PRIVATE).getBoolean("a4Migrated",false);
                CatalogUpdates.Startup start=catalogStore.startup(bundled,e->{if(saved!=null){if(saved.getBytes(StandardCharsets.UTF_8).length>ProgressCodec.BACKUP_LIMIT)throw new IOException("File too large");new ProgressCodec(e).validateLibrary(new JSONObject(saved),migration);}});
                engine=start.engine();catalogState=start.state();if(selectedTree!=null){boolean found=false;for(JSONObject t:engine.trees)if(selectedTree.equals(t.optString("label")))found=true;if(!found)selectedTree=null;}if(start.recovered())updateStatus="Recovered offline catalog";
                codec=new ProgressCodec(engine);helpTopics=asset("help_screenshots/topics.json");loadProfiles();runOnUiThread(()->{if(isDestroyed()||isFinishing())return;ready=true;render();if(scroll!=null){ScrollView restored=scroll;restored.post(()->restored.scrollTo(0,restoredScroll));}if(deferredDocument!=null){Intent data=deferredDocument;int request=deferredRequest;deferredDocument=null;handleDocument(request,data);}maybeAutomaticUpdate();});
            }
            catch(Exception e){runOnUiThread(()->{if(!isDestroyed()&&!isFinishing())fatal(e);});}
        }).start();
    }
    private void fatal(Exception e){TextView error=txt(tr("Saved progress could not be opened. Editing is disabled to protect the file.")+"\n"+e.getMessage(),17,INK);error.setPadding(dp(24),dp(40),dp(24),dp(24));error.setBackgroundColor(BG);setContentView(error);}
    private void applyAppearance(){
        theme=new PalmonTheme(this,appearance);BG=theme.canvas;CARD=theme.surface;INK=theme.ink;MUTED=theme.muted;ACCENT=theme.mint;
        getWindow().setStatusBarColor(BG);getWindow().setNavigationBarColor(BG);if(android.os.Build.VERSION.SDK_INT>=29){getWindow().setNavigationBarContrastEnforced(false);}
        getWindow().getDecorView().setSystemUiVisibility(theme.dark?0:View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR|View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR);
    }
    private AlertDialog.Builder dialog(){int id=theme.dark?R.style.PalmonDialogDark:R.style.PalmonDialogLight;return new AlertDialog.Builder(this,id);}
    private GradientDrawable background(int color,int radius){return PalmonTheme.shape(color,dp(radius),0,0);}
    private TextView txt(String value,int sp,int color){TextView t=new TextView(this);t.setText(value);t.setTextSize(sp);t.setTextColor(color);t.setIncludeFontPadding(false);t.setBreakStrategy(android.graphics.text.LineBreaker.BREAK_STRATEGY_BALANCED);t.setHyphenationFrequency(android.text.Layout.HYPHENATION_FREQUENCY_NONE);return t;}
    private TextView bold(String value,int sp,int color){TextView t=txt(value,sp,color);t.setTypeface(Typeface.create("sans-serif-medium",Typeface.NORMAL));return t;}
    private TextView serif(String value,int sp,int color){TextView t=txt(value,sp,color);t.setTypeface(Typeface.create("serif",Typeface.BOLD));return t;}
    private LinearLayout vertical(){LinearLayout l=new LinearLayout(this);l.setOrientation(LinearLayout.VERTICAL);return l;}
    private LinearLayout horizontal(){LinearLayout l=new LinearLayout(this);l.setGravity(Gravity.CENTER_VERTICAL);return l;}
    private void add(LinearLayout l,View child){l.addView(child,new LinearLayout.LayoutParams(-1,-2));}
    private void gap(LinearLayout l,int size){View v=new View(this);l.addView(v,new LinearLayout.LayoutParams(-1,dp(size)));}
    private void line(LinearLayout l){View v=new View(this);v.setBackgroundColor(PalmonTheme.alpha(theme.line,120));l.addView(v,new LinearLayout.LayoutParams(-1,dp(1)));}
    private void weight(LinearLayout l,View child){l.addView(child,new LinearLayout.LayoutParams(0,-2,1));}
    private void space(LinearLayout l,int size){View v=new View(this);l.addView(v,new LinearLayout.LayoutParams(dp(size),1));}
    private TextView title(String s){return bold(s,19,INK);}
    private void label(LinearLayout l,String s){TextView t=txt(s,14,MUTED);t.setPadding(0,dp(4),0,dp(4));add(l,t);}
    private void section(LinearLayout l,String s){TextView t=bold(s,17,INK);t.setPadding(0,dp(6),0,dp(10));add(l,t);}
    private void groupTitle(LinearLayout parent,String value){TextView t=bold(value,16,MUTED);t.setPadding(dp(10),dp(13),dp(10),dp(9));add(parent,t);}
    private String number(long value){return NumberFormat.getIntegerInstance().format(value);}
    private String decimal(double value){NumberFormat n=NumberFormat.getNumberInstance();n.setMaximumFractionDigits(2);return n.format(value);}
    private void valueRow(LinearLayout parent,String label,String value,int color){
        LinearLayout row=horizontal();row.setPadding(0,dp(8),0,dp(8));weight(row,txt(label,15,INK));space(row,12);
        TextView amount=txt(value,15,color);amount.setGravity(Gravity.END);amount.setMaxWidth(dp(Math.max(100,Math.min(190,getResources().getConfiguration().screenWidthDp/3))));row.addView(amount);add(parent,row);
    }
    private View iconButton(String kind,String description,int color,Runnable onClick){
        FrameLayout f=new FrameLayout(this);NavIcon icon=new NavIcon(this,kind,color);f.addView(icon,new FrameLayout.LayoutParams(dp(23),dp(23),Gravity.CENTER));
        PalmonTheme.click(f,theme.inset,color,dp(26),0,onClick);f.setContentDescription(description);f.setLayoutParams(new LinearLayout.LayoutParams(dp(48),dp(48)));return f;
    }
    private void actionRow(LinearLayout parent,String label,String value,String icon,int accent,Runnable action){
        LinearLayout row=horizontal();row.setPadding(0,dp(11),0,dp(11));row.setMinimumHeight(dp(48));
        if(icon!=null&&!icon.isEmpty()){row.addView(new NavIcon(this,icon,accent),new LinearLayout.LayoutParams(dp(22),dp(22)));space(row,12);}
        weight(row,txt(label,15,accent));if(value!=null&&!value.isEmpty()){space(row,8);TextView v=txt(value,14,MUTED);v.setGravity(Gravity.END);v.setMaxWidth(dp(130));row.addView(v);}
        space(row,8);row.addView(new NavIcon(this,"chevron",MUTED),new LinearLayout.LayoutParams(dp(16),dp(16)));PalmonTheme.click(row,Color.TRANSPARENT,accent,dp(10),0,action);row.setContentDescription(label+(value==null?"":", "+value));add(parent,row);
    }
    private void toggleRow(LinearLayout parent,String label,boolean checked,java.util.function.Consumer<Boolean> action){
        LinearLayout row=horizontal();row.setMinimumHeight(dp(48));row.setPadding(0,dp(6),0,dp(6));TextView t=txt(label,15,INK);weight(row,t);space(row,10);
        Switch sw=new Switch(this);sw.setChecked(checked);sw.setShowText(false);sw.setMinWidth(dp(50));sw.setMinimumWidth(dp(50));sw.setThumbTintList(android.content.res.ColorStateList.valueOf(Color.WHITE));
        sw.setTrackTintList(new android.content.res.ColorStateList(new int[][]{new int[]{android.R.attr.state_checked},new int[]{}},new int[]{ACCENT,MUTED}));
        sw.setContentDescription(label);row.addView(sw,new LinearLayout.LayoutParams(-2,-2));t.setOnClickListener(v->sw.setChecked(!sw.isChecked()));add(parent,row);sw.setOnCheckedChangeListener((v,on)->action.accept(on));
    }
    private Button btn(String text,Runnable r){return button(text,ACCENT,false,r);}
    private Button button(String text,int accent,boolean primary,Runnable r){
        Button b=new Button(this);b.setAllCaps(false);b.setText(text);b.setTextColor(primary?(theme.dark?BG:Color.WHITE):accent);
        b.setTextSize(15);b.setStateListAnimator(null);b.setElevation(0);b.setTypeface(Typeface.create("sans-serif-medium",Typeface.NORMAL));b.setMinHeight(dp(48));b.setMinimumHeight(dp(48));b.setPadding(dp(14),dp(10),dp(14),dp(10));b.setHyphenationFrequency(android.text.Layout.HYPHENATION_FREQUENCY_NONE);b.setBreakStrategy(android.graphics.text.LineBreaker.BREAK_STRATEGY_BALANCED);
        PalmonTheme.click(b,primary?accent:theme.inset,accent,dp(12),0,r);return b;
    }
    private LinearLayout card(LinearLayout parent){return makeCard(parent,0,false);}
    private LinearLayout card(LinearLayout parent,int accent){return makeCard(parent,accent,false);}
    private LinearLayout dashboardCard(LinearLayout parent,int accent){return makeCard(parent,accent,true);}
    private LinearLayout makeCard(LinearLayout parent,int accent,boolean outlined){
        LinearLayout item=vertical();item.setPadding(dp(17),dp(14),dp(17),dp(14));item.setBackground(PalmonTheme.shape(CARD,dp(outlined?21:24),PalmonTheme.alpha(accent,115),outlined?dp(1):0));
        LinearLayout.LayoutParams p=new LinearLayout.LayoutParams(-1,-2);p.bottomMargin=dp(outlined?16:12);parent.addView(item,p);return item;
    }
    private String base(String path){int slash=path.lastIndexOf('/');return slash<0?path:path.substring(slash+1);}
    private View art(String folder,String asset,int size,String fallback,int accent){
        String path=folder+"/"+base(asset)+".png";
        android.graphics.Bitmap image=images.get(path);
        if(image==null&&!missingArt.contains(path)){
            try(InputStream in=getAssets().open(path)){image=android.graphics.BitmapFactory.decodeStream(in);if(image!=null)images.put(path,image);else missingArt.add(path);}catch(IOException e){missingArt.add(path);}
        }
        FrameLayout frame=new FrameLayout(this);frame.setBackground(background(theme.inset,Math.max(7,size/5)));frame.setImportantForAccessibility(View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS);
        if(image!=null){ImageView v=new ImageView(this);v.setImageBitmap(image);v.setScaleType(ImageView.ScaleType.FIT_CENTER);v.setPadding(dp(size<32?0:3),dp(size<32?0:3),dp(size<32?0:3),dp(size<32?0:3));frame.addView(v,new FrameLayout.LayoutParams(-1,-1));}
        else {NavIcon icon=new NavIcon(this,fallback,accent);FrameLayout.LayoutParams p=new FrameLayout.LayoutParams(dp(size*0.55f),dp(size*0.55f),Gravity.CENTER);frame.addView(icon,p);}
        frame.setLayoutParams(new LinearLayout.LayoutParams(dp(size),dp(size)));return frame;
    }
    private void heading(LinearLayout parent,String name,String subtitle,String folder,String asset,String kind,int size,int accent,Runnable click){
        LinearLayout row=horizontal();row.setMinimumHeight(dp(size));row.addView(art(folder,asset,size,kind,accent));space(row,12);
        LinearLayout text=vertical();add(text,folder.equals("DesignArt")?serif(name,23,INK):bold(name,17,INK));if(subtitle!=null&&!subtitle.isEmpty())label(text,subtitle);weight(row,text);
        if(click!=null){space(row,8);row.addView(new NavIcon(this,"chevron",MUTED),new LinearLayout.LayoutParams(dp(19),dp(19)));PalmonTheme.click(row,Color.TRANSPARENT,accent,dp(12),0,click);row.setContentDescription(name+(subtitle==null?"":", "+subtitle));}
        add(parent,row);
    }
    private void toolHeading(LinearLayout parent,String kind,String subtitle,Runnable action){heading(parent,tr(kind),subtitle,"DesignArt",kind.toLowerCase(Locale.ROOT),kind,64,theme.tool(kind),action);}
    private void change(String next){screen=next;selectedTree=null;query="";hide=false;expandedResources.clear();render();}
    private boolean toolScreen(){return screen.equals("Technology")||screen.equals("Buildings")||screen.equals("Achievements");}
    private void navBack(){if(screen.equals("Technology")&&selectedTree!=null){selectedTree=null;query="";hide=false;render();}else change("Tools");}
    private String screenTitle(){
        if(screen.equals("Home"))return "Palmon Tools";
        if(screen.equals("Technology")&&selectedTree!=null)for(JSONObject tree:engine.trees)if(selectedTree.equals(tree.optString("label")))return name(tree);
        return tr(screen);
    }
    private void openProgressMenu(){
        if(screen.equals("Technology")&&selectedTree!=null){
            for(JSONObject tree:engine.trees)if(selectedTree.equals(tree.optString("label"))){try{progressActions("technology",Engine.rows(tree,"techs"));}catch(Exception e){fatal(e);}return;}
        }
        progressActions(screen.toLowerCase(Locale.ROOT),null);
    }
    private void render(){
        try{
            researchSummary=null;researchItems=null;displayedResearchTotal=null;researchRows.clear();researchLayerHeaders.clear();noResearchRows=null;researchRefreshGeneration++;
            applyAppearance();shell=vertical();shell.setBackgroundColor(BG);
            shell.setOnApplyWindowInsetsListener((v,insets)->{if(android.os.Build.VERSION.SDK_INT>=30){android.graphics.Insets a=insets.getInsets(WindowInsets.Type.systemBars()|WindowInsets.Type.displayCutout());v.setPadding(a.left,a.top,a.right,a.bottom);}return insets;});
            LinearLayout header=horizontal();header.setPadding(dp(16),dp(10),dp(16),dp(12));header.setMinimumHeight(dp(66));
            if(toolScreen()){
                header.addView(iconButton("back",tr(selectedTree!=null?"Technology":"Tools"),INK,this::navBack));space(header,8);
                TextView text=bold(screenTitle(),20,INK);text.setGravity(Gravity.CENTER);weight(header,text);space(header,8);
                header.addView(iconButton("more",tr("Progress actions"),ACCENT,this::openProgressMenu));
            }else if(screen.equals("Home")){
                header.addView(new NavIcon(this,"leaf",ACCENT),new LinearLayout.LayoutParams(dp(32),dp(32)));space(header,11);
                weight(header,serif("Palmon Tools",32,INK));
            }else{weight(header,serif(screenTitle(),28,INK));}
            add(shell,header);
            scroll=new ScrollView(this);scroll.setFillViewport(true);scroll.setClipToPadding(false);scroll.setVerticalScrollBarEnabled(true);
            FrameLayout frame=new FrameLayout(this);body=vertical();body.setPadding(dp(16),dp(4),dp(16),dp(20));
            int contentWidth=getResources().getConfiguration().screenWidthDp>1040?dp(1040):-1;
            FrameLayout.LayoutParams width=new FrameLayout.LayoutParams(contentWidth,-2,Gravity.TOP|Gravity.CENTER_HORIZONTAL);frame.addView(body,width);
            scroll.addView(frame,new ScrollView.LayoutParams(-1,-2));shell.addView(scroll,new LinearLayout.LayoutParams(-1,0,1));
            switch(screen){case "Home" -> home();case "Tools" -> tools();case "Technology" -> technology();case "Buildings" -> buildings();case "Achievements" -> achievements();case "Profiles" -> profiles();case "Settings" -> settings();}
            LinearLayout nav=horizontal();nav.setPadding(dp(5),dp(5),dp(5),dp(5));nav.setBackground(PalmonTheme.shape(theme.dock,dp(32),theme.line,dp(1)));
            for(String s:new String[]{"Home","Tools","Profiles","Settings"}){
                boolean selected=s.equals(screen)||(s.equals("Tools")&&toolScreen());int col=selected?ACCENT:INK;
                LinearLayout tab=vertical();tab.setGravity(Gravity.CENTER);tab.setPadding(dp(2),dp(7),dp(2),dp(7));tab.setMinimumHeight(dp(54));
                NavIcon icon=new NavIcon(this,s,col);tab.addView(icon,new LinearLayout.LayoutParams(dp(24),dp(24)));gap(tab,3);TextView label=bold(tr(s),11,col);label.setGravity(Gravity.CENTER);add(tab,label);
                PalmonTheme.click(tab,selected?theme.dockSelected:Color.TRANSPARENT,ACCENT,dp(26),0,()->change(s));tab.setContentDescription(tr(s));tab.setSelected(selected);weight(nav,tab);
            }
            FrameLayout dock=new FrameLayout(this);dock.setPadding(dp(16),dp(5),dp(16),dp(8));FrameLayout.LayoutParams dockParams=new FrameLayout.LayoutParams(getResources().getConfiguration().screenWidthDp>760?dp(600):-1,-2,Gravity.CENTER);dock.addView(nav,dockParams);add(shell,dock);
            setContentView(shell);shell.requestApplyInsets();updateBackCallback();
        }catch(Exception e){fatal(e);}
    }
    private String amount(long v){return DisplayFormats.amount(v,Locale.getDefault());}
    private String duration(double seconds){return DisplayFormats.compactTime(seconds);}
    private String exactDuration(double seconds){return DisplayFormats.exactTime(seconds,Locale.getDefault());}
    private String game(String key){return strings.getOrDefault("game."+key,key);}
    private String resourceName(String key){return game(key.equals("resource_42")?"Pharaoh Coin":key);}
    private String resourceArt(String key){switch(key){case "Gold":return "gold";case "Lumber":return "lumber";case "Steel":return "steel";case "Electricity":return "electricity";case "resource_42":return "pharaoh-coin";case "Mastery Sigil":return "mastery-sigil";case "TriumphBadge":return "triumph-badge";case "Electric Totem Essence":return "electric-totem";case "Earth Totem Essence":return "earth-totem";case "Fire Totem Essence":return "fire-totem";case "Water Totem Essence":return "water-totem";default:return "";}}
    private List<String> resourceKeys(Map<String,Long> map){List<String> keys=new ArrayList<>();for(String p:new String[]{"Gold","Lumber","Steel","Electricity"})if(map.getOrDefault(p,0L)>0)keys.add(p);for(String k:map.keySet())if(!keys.contains(k)&&map.get(k)>0)keys.add(k);return keys;}
    private void resources(LinearLayout layout,Map<String,Long> map){resourceRows(layout,map,Collections.emptyMap(),Integer.MAX_VALUE,"",false);}
    private void resources(LinearLayout layout,Map<String,Long> map,int limit,String stateKey){resourceRows(layout,map,Collections.emptyMap(),limit,stateKey,true);}
    private void resourceRows(LinearLayout layout,Map<String,Long> net,Map<String,Long> raw,int limit,String stateKey,boolean secondary){
        Map<String,Long> all=new TreeMap<>(raw);net.forEach((k,v)->all.merge(k,v,Math::max));List<String> keys=resourceKeys(all);
        boolean expanded=expandedResources.contains(stateKey);int count=expanded?keys.size():Math.min(limit,keys.size());
        if(keys.isEmpty()){label(layout,tr("No remaining resources"));return;}
        for(int i=0;i<count;i++){
            String k=keys.get(i);long n=net.getOrDefault(k,0L),original=raw.getOrDefault(k,n);LinearLayout row=horizontal();row.setMinimumHeight(dp(48));row.setPadding(0,dp(7),0,dp(7));row.addView(art("ResourceArt",resourceArt(k),26,"",theme.gold));space(row,10);
            weight(row,txt(resourceName(k),15,INK));space(row,8);LinearLayout amounts=vertical();amounts.setGravity(Gravity.END);
            TextView value=txt(amount(n),15,secondary?MUTED:INK);value.setMaxWidth(dp(156));value.setGravity(Gravity.END);add(amounts,value);
            if(original!=n){TextView base=txt(tr("Raw")+" "+amount(original),12,MUTED);base.setMaxWidth(dp(156));base.setGravity(Gravity.END);base.setPadding(0,dp(4),0,0);add(amounts,base);}
            row.addView(amounts,new LinearLayout.LayoutParams(-2,-2));
            PalmonTheme.click(row,Color.TRANSPARENT,ACCENT,dp(8),0,()->dialog().setTitle(resourceName(k)).setMessage(number(n)+(original!=n?"\n"+tr("Raw")+": "+number(original):"")).setPositiveButton("OK",null).show());row.setContentDescription(resourceName(k)+", "+number(n)+(original!=n?", "+tr("Raw")+" "+number(original):""));add(layout,row);
        }
        if(keys.size()>limit){actionRow(layout,tr(expanded?"Show fewer resources":"Show all resources"),null,"",ACCENT,()->{int offset=scroll.getScrollY();if(expanded)expandedResources.remove(stateKey);else expandedResources.add(stateKey);render();scroll.post(()->scroll.scrollTo(0,offset));});}
    }
    private void progressBar(LinearLayout parent,int completed,int planned,int accent){
        FrameLayout track=new FrameLayout(this);track.setBackground(background(theme.inset,9));track.setClipToOutline(true);
        View fill=new View(this);fill.setBackground(new GradientDrawable(GradientDrawable.Orientation.LEFT_RIGHT,new int[]{PalmonTheme.alpha(accent,160),accent}));((GradientDrawable)fill.getBackground()).setCornerRadius(dp(9));track.addView(fill,new FrameLayout.LayoutParams(0,-1));
        double fraction=planned<=0?0:Math.min(1,Math.max(0,(double)completed/planned));track.addOnLayoutChangeListener((v,l,t,r,b,ol,ot,or,ob)->{int width=(int)Math.round((r-l)*fraction);if(fill.getLayoutParams().width!=width){fill.getLayoutParams().width=width;fill.requestLayout();}});track.setImportantForAccessibility(View.IMPORTANT_FOR_ACCESSIBILITY_NO);parent.addView(track,new LinearLayout.LayoutParams(-1,dp(9)));
    }
    private void metric(LinearLayout parent,String title,String value,int accent){LinearLayout item=vertical();item.setPadding(dp(12),dp(10),dp(12),dp(10));item.setBackground(background(theme.inset,12));add(item,txt(title,12,MUTED));add(item,bold(value,17,accent));weight(parent,item);}
    private void total(LinearLayout parent,String text,Engine.Total t){
        groupTitle(parent,text);LinearLayout c=card(parent);resourceRows(c,t.net,t.raw,Integer.MAX_VALUE,"",false);gap(c,4);
        String timeLabel=screen.equals("Buildings")?"Building work time":"Research work time";valueRow(c,tr("Remaining upgrades"),number(t.stages),MUTED);timeRows(c,t,timeLabel,false);
        line(c);label(c,tr(screen.equals("Buildings")?"Building work time, not an estimated completion date.":"Research work time, not an estimated completion date."));
    }
    private void timeRows(LinearLayout c,Engine.Total t,String timeLabel,boolean exact){
        valueRow(c,tr(timeLabel),exact?exactDuration(t.time):duration(t.time),MUTED);
        if(t.rawTime!=t.time)valueRow(c,tr("Raw time"),exact?exactDuration(t.rawTime):duration(t.rawTime),MUTED);
    }
    private void modifierSummary(LinearLayout parent,boolean research)throws Exception{
        String type=research?"technology":"buildings",label=research?"Research bonuses":"Building modifiers";
        double speed,flat;if(research){Engine.ResearchFactors f=engine.researchFactors(tech(),part(type).getJSONObject("modifiers"));speed=f.speed();flat=f.flat();}
        else{Engine.BuildFactors f=engine.buildFactors(part(type).getJSONObject("modifiers"),tech());speed=f.speed();flat=f.flat();}
        groupTitle(parent,tr(research?"Research speed":"Building speed"));LinearLayout c=card(parent);
        if(getResources().getConfiguration().screenWidthDp>=360&&getResources().getConfiguration().fontScale<=1.15f)
            actionRow(c,tr(label),"+"+decimal(speed)+"%","sliders",research?ACCENT:theme.amber,()->modifiers(type));
        else{
        LinearLayout rowButton=vertical();rowButton.setPadding(0,dp(9),0,dp(9));
        LinearLayout rowTop=horizontal();rowTop.addView(new NavIcon(this,"sliders",research?ACCENT:theme.amber),new LinearLayout.LayoutParams(dp(22),dp(22)));space(rowTop,10);weight(rowTop,txt(tr(label),15,research?ACCENT:theme.amber));space(rowTop,8);rowTop.addView(new NavIcon(this,"chevron",MUTED),new LinearLayout.LayoutParams(dp(16),dp(16)));add(rowButton,rowTop);
        TextView bonus=txt("+"+decimal(speed)+"%",14,MUTED);bonus.setPadding(dp(32),dp(5),0,0);add(rowButton,bonus);rowButton.setMinimumHeight(dp(52));PalmonTheme.click(rowButton,Color.TRANSPARENT,ACCENT,dp(10),0,()->modifiers(type));rowButton.setContentDescription(tr(label)+", +"+decimal(speed)+"%");add(c,rowButton);}
        line(c);
        LinearLayout row=horizontal();LinearLayout description=vertical();add(description,txt(tr("Flat time reduction per level"),15,INK));gap(description,5);add(description,txt(duration(flat),15,MUTED));weight(row,description);
        row.addView(iconButton("info",tr("Flat time reduction per level"),ACCENT,()->inputHelp("Flat time reduction per level","flatTime")));row.setPadding(0,dp(8),0,0);add(c,row);
    }
    private void progress(LinearLayout parent,String kind,Engine.Snapshot s,Runnable action)throws Exception{
        int accent=theme.tool(kind);LinearLayout c=dashboardCard(parent,accent);toolHeading(c,kind,null,action);gap(c,10);label(c,tr(kind.equals("Technology")?"Progress to maximum levels":"Progress to selected targets"));
        int completed=Math.max(0,s.planned()-s.grand().stages);LinearLayout row=horizontal();NumberFormat percent=NumberFormat.getPercentInstance();percent.setMaximumFractionDigits(1);
        weight(row,bold(s.planned()==0?"—":percent.format((double)completed/s.planned()),30,accent));TextView fraction=txt(number(completed)+" / "+number(s.planned()),13,MUTED);row.addView(fraction);add(c,row);gap(c,5);progressBar(c,completed,s.planned(),accent);gap(c,7);
        valueRow(c,tr("Remaining upgrades"),number(s.grand().stages),MUTED);valueRow(c,tr(kind.equals("Technology")?"Research work time":"Building work time"),duration(s.grand().time),MUTED);
        if(kind.equals("Technology")&&!part("technology").getJSONObject("modifiers").optBoolean("squad4Active"))label(c,tr("Squad 4 is excluded from overall totals."));
        if(kind.equals("Buildings")){JSONObject p=part("buildings");int done=0;for(Engine.Building b:engine.buildings)if(b.snap(p.getJSONObject("levels").optDouble(b.id(),0))>=b.target(p.getJSONObject("targets")))done++;valueRow(c,tr("Targets reached"),number(done)+" / "+number(engine.buildings.size()),MUTED);}
        gap(c,4);line(c);gap(c,8);section(c,tr("Remaining resources"));resources(c,s.grand().net,4,"home-"+kind);
    }
    private void home()throws Exception{
        LinearLayout profile=horizontal();profile.setPadding(dp(12),dp(8),dp(12),dp(8));NavIcon avatar=new NavIcon(this,"Profiles",ACCENT);profile.addView(avatar,new LinearLayout.LayoutParams(dp(22),dp(22)));space(profile,8);TextView profileName=bold(active.getString("name"),15,INK);profileName.setMaxWidth(dp(230));profile.addView(profileName);space(profile,6);PalmonTheme.click(profile,theme.inset,ACCENT,dp(24),0,()->change("Profiles"));body.addView(profile,new LinearLayout.LayoutParams(-2,-2));gap(body,12);TextView progressTitle=bold(tr("My progress"),23,INK);add(body,progressTitle);gap(body,16);
        Engine.Snapshot tech=ts(),build=bs();
        if(getResources().getConfiguration().screenWidthDp>=760&&getResources().getConfiguration().fontScale<1.3f){LinearLayout row=horizontal();row.setGravity(Gravity.TOP);LinearLayout a=vertical(),b=vertical();weight(row,a);space(row,14);weight(row,b);progress(a,"Technology",tech,()->change("Technology"));progress(b,"Buildings",build,()->change("Buildings"));add(body,row);}
        else{progress(body,"Technology",tech,()->change("Technology"));progress(body,"Buildings",build,()->change("Buildings"));}
        label(body,tr("Work times are summed, not calendar completion dates."));gap(body,10);
        LinearLayout c=dashboardCard(body,theme.gold);int done=0;for(JSONObject f:engine.fates)if(engine.fate(f,stages()).stage()==6)done++;toolHeading(c,"Achievements",done+" / "+engine.fates.size()+"  ·  "+tr("Fate stages, costs and bonuses"),()->change("Achievements"));gap(c,9);progressBar(c,done,engine.fates.size(),theme.gold);
        LinearLayout offline=horizontal();TextView dot=bold("●",12,theme.success);offline.addView(dot);space(offline,7);weight(offline,txt(tr("Offline data ready")+" · "+engine.version+" · "+tr("Catalog release")+" "+catalogState.current().manifest().release(),12,MUTED));add(body,offline);
    }
    private void tools(){String[] names={"Technology","Buildings","Achievements"};String[] descriptions={"Research costs and upgrade times","Building levels, targets and resources","Fate stages, costs and bonuses"};for(int i=0;i<names.length;i++){String key=names[i];LinearLayout c=card(body,theme.tool(key));toolHeading(c,key,tr(descriptions[i]),()->change(key));}}
    private interface Checked {void run()throws Exception;}
    private void safe(Checked action){
        String before=library.toString();
        try{action.run();save();}
        catch(Exception e){try{library=new JSONObject(before);selectActive();}catch(Exception ignored){}render();dialog().setMessage(e.getMessage()).setPositiveButton("OK",null).show();return;}
        int offset=scroll.getScrollY();
        // Keep the window, scroll view and buttons attached for edits in a research tree.
        if(screen.equals("Technology")&&selectedTree!=null&&researchItems!=null){
            try{refreshResearchTree();return;}catch(Exception ignored){/* Recover the UI from saved data. */}
        }
        render();ScrollView updated=scroll;updated.post(()->updated.scrollTo(0,offset));
    }
    private EditText field(String hint){
        EditText e=new EditText(this);e.setTextColor(INK);e.setHintTextColor(MUTED);e.setTextSize(15);e.setHint(hint);e.setSingleLine(true);e.setPadding(dp(13),dp(10),dp(13),dp(10));e.setMinHeight(dp(48));e.setBackground(PalmonTheme.shape(theme.inset,dp(12),theme.line,dp(1)));return e;
    }
    private void filter(String search,String toggle){filter(search,toggle,null);}
    private void filter(String search,String toggle,Runnable maxTree){
        LinearLayout c=card(body);LinearLayout row=horizontal();EditText input=field(tr(search));input.setText(query);input.setImeOptions(android.view.inputmethod.EditorInfo.IME_ACTION_SEARCH);weight(row,input);space(row,8);
        Runnable apply=()->{query=input.getText().toString();((android.view.inputmethod.InputMethodManager)getSystemService(INPUT_METHOD_SERVICE)).hideSoftInputFromWindow(input.getWindowToken(),0);render();};
        row.addView(iconButton("search",tr(search),ACCENT,apply));add(c,row);input.setOnEditorActionListener((v,a,event)->{apply.run();return true;});
        gap(c,5);line(c);toggleRow(c,tr(toggle),hide,value->{hide=value;query=input.getText().toString();render();});
        if(maxTree!=null){line(c);actionRow(c,tr("Max tree levels"),null,"check",ACCENT,maxTree);}
    }
    private boolean matches(String value){return value.toLowerCase(Locale.ROOT).contains(query.trim().toLowerCase(Locale.ROOT));}
    private void choose(String caption,List<String> labels,java.util.function.IntConsumer handler){dialog().setTitle(caption).setItems(labels.toArray(new String[0]),(d,n)->handler.accept(n)).show();}
    private LinearLayout compactButton(LinearLayout parent,String title,String value,int accent,Runnable action){
        LinearLayout box=vertical();box.setPadding(dp(12),dp(7),dp(12),dp(7));add(box,txt(title,11,MUTED));add(box,bold(value+"  ▾",18,accent));box.setMinimumHeight(dp(55));PalmonTheme.click(box,theme.inset,accent,dp(12),0,action);box.setContentDescription(title+", "+value);weight(parent,box);return box;
    }
    private void detailResources(LinearLayout c,String key,Engine.Total total){
        if(total.stages==0){return;}
        label(c,tr("Remaining upgrades")+": "+total.stages+"   ·   "+duration(total.time));gap(c,5);resources(c,total.net,3,key);
    }
    private interface DetailContent {void fill(LinearLayout parent)throws Exception;}
    private void detailDialog(String title,DetailContent content){
        try{LinearLayout panel=vertical();panel.setPadding(dp(12),dp(8),dp(12),dp(12));panel.setBackgroundColor(BG);content.fill(panel);ScrollView sc=new ScrollView(this);sc.addView(panel);dialog().setTitle(title).setView(sc).setPositiveButton(tr("Done"),null).show();}
        catch(Exception e){dialog().setMessage(e.getMessage()).setPositiveButton("OK",null).show();}
    }
    private void inputHelp(String label,String topic){
        detailDialog(tr(label),p->{label(p,tr("help."+topic));gap(p,8);label(p,tr("Help is based on the web calculator. Exact game menu paths may vary."));
            JSONArray photos=helpTopics.optJSONArray(topic);if(photos==null)return;
            label(p,tr("Screenshot language may differ from the app."));
            for(int i=0;i<photos.length();i++){
                String file=photos.getString(i);if(!file.matches("[A-Za-z0-9_-]+\\.jpg"))continue;
                try(InputStream in=getAssets().open("help_screenshots/"+file)){
                    android.graphics.Bitmap image=android.graphics.BitmapFactory.decodeStream(in);if(image==null)continue;ImageView view=new ImageView(this);view.setImageBitmap(image);view.setAdjustViewBounds(true);view.setScaleType(ImageView.ScaleType.FIT_CENTER);view.setContentDescription(tr("Game screenshot"));add(p,view);gap(p,10);
                }
            }
        });
    }
    private void helpLabel(LinearLayout p,String label,String topic){LinearLayout row=horizontal();weight(row,bold(tr(label),14,INK));row.addView(iconButton("info",tr("Input help")+": "+tr(label),ACCENT,()->inputHelp(label,topic)));add(p,row);}
    private void helpValue(LinearLayout p,String label,String topic,String value){LinearLayout row=horizontal();LinearLayout text=vertical();add(text,txt(tr(label),15,INK));gap(text,5);add(text,txt(value,14,MUTED));weight(row,text);row.addView(iconButton("info",tr(label),ACCENT,()->inputHelp(label,topic)));add(p,row);}
    private void disclosure(LinearLayout parent,String title,DetailContent content){
        LinearLayout c=card(parent);LinearLayout details=vertical();details.setVisibility(View.GONE);
        TextView header=bold(title+"  ▾",16,INK);header.setMinHeight(dp(44));header.setGravity(Gravity.CENTER_VERTICAL);
        PalmonTheme.click(header,Color.TRANSPARENT,ACCENT,dp(9),0,()->{boolean show=details.getVisibility()!=View.VISIBLE;if(show&&details.getChildCount()==0)try{content.fill(details);}catch(Exception e){label(details,e.getMessage());}details.setVisibility(show?View.VISIBLE:View.GONE);header.setText(getString(show?R.string.palmon_label_expanded:R.string.palmon_label_collapsed,title));});add(c,header);add(c,details);
    }
    private void amountBreakdown(LinearLayout c,Engine.Total total,String timeLabel){
        resourceRows(c,total.net,total.raw,Integer.MAX_VALUE,"",false);timeRows(c,total,timeLabel,true);
    }
    private void requirements(LinearLayout c,JSONObject source,String...keys)throws JSONException{
        boolean heading=false;for(String key:keys){JSONArray rows=source.optJSONArray(key);if(rows==null||rows.length()==0)continue;
            if(!heading){gap(c,6);section(c,tr("Requirements"));heading=true;}
            for(int i=0;i<rows.length();i++){JSONObject req=rows.optJSONObject(i);if(req==null)continue;String text=name(req);String level=req.has("at_level")?req.optString("at_level"):"";label(c,text+" · "+tr("Level")+" "+level);}
        }
    }
    private void treeRequirements(LinearLayout c,JSONObject tree)throws JSONException{
        JSONArray unlock=tree.optJSONArray("unlock_buildings_any_of"),season=tree.optJSONArray("season_restriction"),progress=tree.optJSONArray("prerequisite_tech_progress");
        if(unlock!=null&&unlock.length()>0){section(c,tr("Any of the following buildings"));for(JSONObject p:Engine.rows(tree,"unlock_buildings_any_of"))label(c,name(p)+" · "+tr("Level")+" "+p.optString("at_level"));}
        if(tree.optInt("open_day_after")>0)label(c,tr("Server day")+": "+tree.optInt("open_day_after"));
        if(season!=null&&season.length()>=2)label(c,tr("Season / day")+": "+season.optString(0)+" / "+season.optString(1));

    }
    private void researchDetails(JSONObject t){
        detailDialog(name(t),p->{int current=engine.currentTech(tech(),t);Engine.ResearchFactors f=engine.researchFactors(tech(),part("technology").getJSONObject("modifiers"));LinearLayout summary=card(p,theme.mint);heading(summary,name(t),tr("Current level")+" "+current+" / "+t.getInt("max_level"),"tech_icons",t.optString("icon_sprite_path"),"Technology",64,ACCENT,null);helpLabel(summary,"Current level","currentResearch");section(summary,tr("Remaining total"));amountBreakdown(summary,ts().items().get(Engine.id(t)),"Research work time");
            section(p,tr("Level details"));boolean any=false;for(JSONObject level:Engine.rows(t,"levels"))if(level.getInt("level")>current){any=true;String title=tr("Level")+" "+level.getInt("level");disclosure(p,title,d->{amountBreakdown(d,engine.researchLevel(level,f),"Research work time");requirements(d,level,"prerequisite_buildings","prerequisite_techs");});}if(!any)label(p,tr("Maximum level reached"));
        });
    }
    private void buildDetails(Engine.Building b){
        detailDialog(name(b.data())+(b.slot()==1?"":" #"+b.slot()),p->{JSONObject progress=part("buildings");double current=b.snap(progress.getJSONObject("levels").optDouble(b.id(),0)),target=b.target(progress.getJSONObject("targets"));Engine.BuildFactors f=engine.buildFactors(progress.getJSONObject("modifiers"),tech());LinearLayout summary=card(p,theme.amber);
            heading(summary,name(b.data()),levelLabel(b,current)+" → "+levelLabel(b,target),"building_icons",b.data().optString("icon_sprite_path"),"Buildings",64,theme.amber,null);helpLabel(summary,"Current level","currentBuilding");helpLabel(summary,"Target level","targetBuilding");
            label(summary,tr("Building speed")+": "+engine.buildingSpeed(f,b.data().getInt("build_type"))+"%");section(summary,tr("Remaining total"));amountBreakdown(summary,bs().items().get(b.id()),"Building work time");
            section(p,tr("Level details"));boolean any=false;for(JSONObject level:b.levels())if(level.getDouble("level")>current&&level.getDouble("level")<=target){any=true;disclosure(p,level.optString("level_label"),d->{amountBreakdown(d,engine.buildingLevel(level,b.data().getInt("build_type"),f),"Building work time");requirements(d,level,"prerequisite_buildings");});}if(!any)label(p,tr("No remaining resources"));
        });
    }
    private void fateRequirement(LinearLayout p,JSONObject req)throws JSONException{
        if(req==null)return;String title=req.optString("name"),stage=req.optString("stage");boolean met=false;
        for(JSONObject f:engine.fates)if(f.optString("name").equals(title)){int needed=Arrays.asList(ROMAN).indexOf(stage);met=needed>=0&&engine.fate(f,stages()).stage()>=needed;break;}
        label(p,game(title)+" · "+tr("Required stage")+" "+stage+" · "+tr(met?"Requirement met":"Requirement not met"));
    }
    private void fateStats(LinearLayout p,JSONObject level)throws JSONException{
        label(p,tr("Achievement power")+": "+amount(level.getLong("power")));
        for(JSONObject s:Engine.rows(level,"stats"))label(p,game(s.getString("name"))+": "+(s.optBoolean("pct")?s.getLong("value")/100.0+"%":amount(s.getLong("value"))));
    }
    private void fateDetails(JSONObject f){
        detailDialog(name(f),p->{Engine.FateResult r=engine.fate(f,stages());int st=r.stage();LinearLayout summary=card(p,theme.gold);label(summary,tr("Current stage")+": "+ROMAN[st]);helpLabel(summary,"Current stage","currentFate");
            section(summary,tr("Required Palmon"));for(JSONObject h:Engine.rows(f,"heroes"))heading(summary,game(h.getString("name")),h.optInt("evo")>0?tr("Evolution")+": "+h.optInt("evo"):null,"palmon_icons",String.valueOf(h.getInt("id")),"Achievements",44,theme.gold,null);
            section(summary,tr("Requirements"));int day=f.optInt("open_day");JSONArray season=f.optJSONArray("season_day");if(f.optInt("base_level")>0)label(summary,tr("Camp level")+": "+f.optInt("base_level"));if(day>0&&day<9999)label(summary,tr("Server day")+": "+day);if(season!=null&&season.length()>=2)label(summary,tr("Season / day")+": "+season.optString(0)+" / "+season.optString(1));if(day>0&&day<9999&&season!=null&&season.length()>=2)label(summary,tr("Server day or season/day condition."));
            fateRequirement(summary,f.optJSONObject("requires_fate"));label(summary,tr("Requirements are planning information, not a restriction on editing your saved progress."));
            section(summary,tr("Current bonus"));if(st==0){label(summary,tr("Activation at stage I is free once all required Palmon and conditions are met."));}else for(JSONObject level:Engine.rows(f,"levels"))if(level.getInt("quality")==st)fateStats(summary,level);
            if(st<6){section(summary,tr("Next stage")+" "+ROMAN[st+1]);if(st==0)label(summary,tr("Activate for free"));else for(JSONObject level:Engine.rows(f,"levels"))if(level.getInt("quality")==st){JSONObject cost=level.optJSONObject("upgrade_cost");if(cost!=null)resources(summary,Collections.singletonMap(cost.getString("item"),cost.getLong("count")));}}
            section(summary,tr("Remaining to stage VI"));resources(summary,r.remaining());
            section(p,tr("All stages"));for(JSONObject level:Engine.rows(f,"levels")){int q=level.getInt("quality");disclosure(p,ROMAN[q]+(q==st?" · "+tr("Current stage"):""),d->{fateStats(d,level);JSONObject cost=level.optJSONObject("upgrade_cost");if(cost!=null&&q<6){section(d,tr("Cost to next stage")+" "+ROMAN[q+1]);resources(d,Collections.singletonMap(cost.getString("item"),cost.getLong("count")));}fateRequirement(d,level.optJSONObject("requires_fate"));});}
        });
    }
    private void confirmChange(String action,String message,Checked change){
        dialog().setTitle(tr(action)).setMessage(tr(message)).setNegativeButton(tr("Cancel"),null).setPositiveButton(tr("Save"),(d,w)->safe(change)).show();
    }
    private void progressActions(String type,List<JSONObject> tree){
        boolean research=type.equals("technology"),building=type.equals("buildings");String message=research?"This changes your saved technology levels. Modifiers are kept.":building?"This changes your saved building levels or targets. Modifiers are kept.":"This changes all saved achievement stages.";
        List<String> options=new ArrayList<>();List<Runnable> handlers=new ArrayList<>();
        if(tree!=null){options.add(tr("Research bonuses"));handlers.add(()->modifiers("technology"));}
        if(tree==null){
            options.add(tr(type.equals("achievements")?"Import stages":"Import levels"));handlers.add(()->document(type,false));
            options.add(tr(type.equals("achievements")?"Export stages":"Export levels"));handlers.add(()->document(type,true));
        }
        String reset=tree!=null?"Reset tree levels":type.equals("achievements")?"Reset all achievements":"Reset all levels",max=tree!=null?"Max tree levels":type.equals("achievements")?"Set all to stage VI":"Max all levels";
        for(boolean maxed:new boolean[]{false,true}){
            if(tree!=null&&maxed)continue; // Tree maximum is shown directly beside the completed filter.
            String action=maxed?max:reset;options.add(tr(action));handlers.add(()->confirmChange(action,message,()->{
                JSONObject p=part(type),values=tree==null?new JSONObject():p.getJSONObject("levels");
                if(research){List<JSONObject> items=new ArrayList<>();if(tree!=null)items.addAll(tree);else for(JSONObject t:engine.trees)items.addAll(Engine.rows(t,"techs"));for(JSONObject t:items)if(maxed)values.put(Engine.id(t),t.getInt("max_level"));else values.remove(Engine.id(t));}
                else if(building){if(maxed)for(Engine.Building b:engine.buildings)values.put(b.id(),b.max());}
                else if(maxed)for(JSONObject f:engine.fates)values.put(String.valueOf(f.getInt("group")),6);
                p.put(type.equals("achievements")?"stages":"levels",values);
            }));
        }
        if(building)for(boolean maxed:new boolean[]{false,true}){String action=maxed?"Max all targets":"Reset targets";options.add(tr(action));handlers.add(()->confirmChange(action,message,()->{JSONObject targets=new JSONObject();if(maxed)for(Engine.Building b:engine.buildings)targets.put(b.id(),b.max());part(type).put("targets",targets);}));}
        choose(tr("Progress actions"),options,n->handlers.get(n).run());
    }
    private void technology()throws Exception{
        Engine.Snapshot s=ts();JSONObject levels=tech();int accent=theme.mint;
        if(selectedTree==null){
            total(body,tr("Remaining total"),s.grand());modifierSummary(body,true);filter("Search technologies","Hide completed technologies");groupTitle(body,tr("Research trees"));
            int shown=0;for(JSONObject tree:engine.trees){String key=tree.getString("label");Engine.Total t=s.groups().get(key);int max=0,complete=0;boolean match=matches(name(tree));for(JSONObject node:Engine.rows(tree,"techs")){max+=node.getInt("max_level");if(engine.currentTech(levels,node)==node.getInt("max_level"))complete++;if(matches(name(node)))match=true;}if((hide&&t.stages==0)||!match)continue;shown++;
                LinearLayout c=card(body,accent);heading(c,name(tree),tr("Remaining upgrades")+": "+t.stages,"tech_icons",tree.optString("icon_sprite_path"),"Technology",52,accent,()->{selectedTree=key;if(matches(name(tree)))query="";render();});gap(c,9);progressBar(c,max-t.stages,max,accent);valueRow(c,number(complete)+" / "+number(Engine.rows(tree,"techs").size()),duration(t.time),MUTED);}if(shown==0)label(body,tr("No matching technologies"));
            return;
        }
        for(JSONObject tree:engine.trees)if(selectedTree.equals(tree.getString("label"))){
            LinearLayout treeCard=card(body,accent);heading(treeCard,name(tree),null,"tech_icons",tree.optString("icon_sprite_path"),"Technology",64,accent,null);
            researchSummary=vertical();add(body,researchSummary);
            List<JSONObject> items=Engine.rows(tree,"techs");items.sort(Comparator.comparingInt(a->a.optInt("layers")));
            filter("Search technologies","Hide completed technologies",()->confirmChange("Max tree levels","This changes your saved technology levels. Modifiers are kept.",()->{JSONObject live=tech();for(JSONObject t:items)live.put(Engine.id(t),t.getInt("max_level"));}));
            groupTitle(body,tr("Requirements"));LinearLayout requirementCard=card(body);treeRequirements(requirementCard,tree);if(requirementCard.getChildCount()==0){body.removeView(requirementCard);body.removeViewAt(body.getChildCount()-1);}
            researchItems=vertical();add(body,researchItems);
            for(JSONObject t:items){
                if(!matches(name(t)))continue;
                int layer=t.optInt("layers");
                if(!researchLayerHeaders.containsKey(layer)){section(researchItems,tr("Layer")+" "+layer);researchLayerHeaders.put(layer,researchItems.getChildAt(researchItems.getChildCount()-1));}
                researchRows.add(new ResearchRow(t));
            }
            label(researchItems,tr("No matching technologies"));noResearchRows=researchItems.getChildAt(researchItems.getChildCount()-1);
            refreshResearchTree();
        }
    }
    private static boolean sameTotal(Engine.Total a,Engine.Total b){
        return a==b||(a!=null&&b!=null&&a.stages==b.stages&&a.rawTime==b.rawTime&&Double.compare(a.time,b.time)==0&&a.net.equals(b.net)&&a.raw.equals(b.raw));
    }
    private final class ResearchRow {
        final JSONObject node;final String key;final int max,layer;
        final LinearLayout cardView,info,details,picker;
        final Button minus,plus;
        final TextView pickerValue;
        int displayedLevel=-1;Engine.Total displayedTotal;
        ResearchRow(JSONObject t)throws JSONException{
            node=t;key=Engine.id(t);max=t.getInt("max_level");layer=t.optInt("layers");
            cardView=card(researchItems,theme.line);
            info=vertical();add(cardView,info);
            details=vertical();add(cardView,details);gap(cardView,5);
            LinearLayout controls=horizontal();
            minus=btn("−",()->adjust(-1));minus.setContentDescription(tr("Current level")+" −");controls.addView(minus,new LinearLayout.LayoutParams(dp(48),dp(52)));space(controls,8);
            picker=compactButton(controls,tr("Current level"),"0 / "+max,ACCENT,()->{
                List<String> options=new ArrayList<>();for(int i=0;i<=max;i++)options.add(String.valueOf(i));
                choose(name(node),options,n->safe(()->tech().put(key,n)));
            });
            pickerValue=(TextView)picker.getChildAt(1);
            space(controls,8);plus=btn("+",()->adjust(1));plus.setContentDescription(tr("Current level")+" +");controls.addView(plus,new LinearLayout.LayoutParams(dp(48),dp(52)));add(cardView,controls);
        }
        void adjust(int delta){
            safe(()->{JSONObject live=tech();int current=engine.currentTech(live,node);live.put(key,Math.max(0,Math.min(max,current+delta)));});
        }
        boolean bind(JSONObject levels,Engine.Total total)throws JSONException{
            int cur=engine.currentTech(levels,node);boolean visible=!hide||cur<max;
            cardView.setVisibility(visible?View.VISIBLE:View.GONE);
            if(!visible)return false;
            if(cur!=displayedLevel){
                info.removeAllViews();
                heading(info,name(node),cur==max?tr("Maximum level reached"):tr("Current level")+" "+cur+" / "+max,"tech_icons",node.optString("icon_sprite_path"),"Technology",50,ACCENT,()->researchDetails(node));
                gap(info,8);progressBar(info,cur,max,ACCENT);gap(info,9);
                minus.setEnabled(cur>0);minus.setAlpha(cur>0?1f:.4f);
                plus.setEnabled(cur<max);plus.setAlpha(cur<max?1f:.4f);
                String value=cur+" / "+max;pickerValue.setText(getString(R.string.palmon_label_collapsed,value));picker.setContentDescription(tr("Current level")+", "+value);
                displayedLevel=cur;
            }
            if(!sameTotal(displayedTotal,total)){
                details.removeAllViews();detailResources(details,"tech-"+key,total);displayedTotal=total;
            }
            return true;
        }
    }
    private void refreshResearchTree()throws Exception{
        ScrollView viewport=scroll;int offset=viewport.getScrollY(),generation=++researchRefreshGeneration;
        // Anchor to the first visible card rather than an absolute offset: totals or
        // completed cards above it can change height. No window/content replacement.
        ResearchRow anchor=null;int anchorTop=0;int[] viewportPos=new int[2];viewport.getLocationInWindow(viewportPos);
        if(researchItems.isLaidOut())for(ResearchRow row:researchRows){
            View v=row.cardView;if(v.getVisibility()!=View.VISIBLE||!v.isLaidOut())continue;
            int[] pos=new int[2];v.getLocationInWindow(pos);int top=pos[1]-viewportPos[1];
            if(top+v.getHeight()>0&&top<viewport.getHeight()&&(!hide||engine.currentTech(tech(),row.node)<row.max)){anchor=row;anchorTop=top;break;}
        }
        Engine.Snapshot snapshot=ts();JSONObject levels=tech();Engine.Total total=snapshot.groups().get(selectedTree);
        if(!sameTotal(displayedResearchTotal,total)){researchSummary.removeAllViews();total(researchSummary,tr("Remaining total"),total);displayedResearchTotal=total;}
        Set<Integer> visibleLayers=new HashSet<>();
        for(ResearchRow row:researchRows)if(row.bind(levels,snapshot.items().get(row.key)))visibleLayers.add(row.layer);
        for(Map.Entry<Integer,View> entry:researchLayerHeaders.entrySet())entry.getValue().setVisibility(visibleLayers.contains(entry.getKey())?View.VISIBLE:View.GONE);
        noResearchRows.setVisibility(visibleLayers.isEmpty()?View.VISIBLE:View.GONE);
        if(anchor!=null&&anchor.cardView.getVisibility()==View.VISIBLE){
            final View keep=anchor.cardView;final int top=anchorTop;
            viewport.getViewTreeObserver().addOnPreDrawListener(new android.view.ViewTreeObserver.OnPreDrawListener(){
                @Override public boolean onPreDraw(){
                    viewport.getViewTreeObserver().removeOnPreDrawListener(this);
                    if(scroll==viewport&&generation==researchRefreshGeneration&&viewport.getScrollY()==offset&&keep.isAttachedToWindow()){
                        int[] current=new int[2],origin=new int[2];keep.getLocationInWindow(current);viewport.getLocationInWindow(origin);
                        viewport.scrollBy(0,current[1]-origin[1]-top);
                    }
                    return true;
                }
            });
        }
    }
    private void buildingPick(Engine.Building b,JSONObject state,String title){
        try{List<Double> values=new ArrayList<>(Collections.singletonList(0.0));List<String> labels=new ArrayList<>(Collections.singletonList("0"));for(JSONObject l:b.levels()){double level=l.getDouble("level");if(level>0&&!values.contains(level)){values.add(level);labels.add(l.optString("level_label",String.valueOf(level)));}}
            choose(title,labels,n->safe(()->state.put(b.id(),values.get(n))));
        }catch(Exception e){fatal(e);}
    }
    private String levelLabel(Engine.Building b,double v)throws JSONException{if(v==0)return "0";for(JSONObject l:b.levels())if(Math.abs(l.getDouble("level")-v)<1e-8)return l.optString("level_label",String.valueOf(v));return String.valueOf(v);}
    private void buildings()throws Exception{
        JSONObject p=part("buildings"),levels=p.getJSONObject("levels"),targets=p.getJSONObject("targets");Engine.Snapshot s=bs();int accent=theme.amber;
        total(body,tr("Remaining total"),s.grand());modifierSummary(body,false);filter("Search buildings","Hide completed buildings");
        for(Engine.Building b:engine.buildings){double cur=b.snap(levels.optDouble(b.id(),0)),target=b.target(targets);String n=name(b.data())+(b.slot()==1?"":" #"+b.slot());if((hide&&cur>=target)||!matches(n))continue;
            LinearLayout c=card(body,cur>=target?theme.success:theme.line);heading(c,n,null,"building_icons",b.data().optString("icon_sprite_path"),"Buildings",56,accent,()->buildDetails(b));gap(c,10);
            LinearLayout controls=horizontal();compactButton(controls,tr("Current level"),levelLabel(b,cur),accent,()->buildingPick(b,levels,tr("Current level")));space(controls,8);compactButton(controls,tr("Target level"),levelLabel(b,target),accent,()->buildingPick(b,targets,tr("Target level")));add(c,controls);gap(c,9);
            detailResources(c,"build-"+b.id(),s.items().get(b.id()));}
    }
    private void achievements()throws Exception{
        JSONObject p=stages();Map<String,Long> costs=new TreeMap<>(),stats=new TreeMap<>();long power=0;int done=0,activeCount=0;int accent=theme.gold;
        for(JSONObject f:engine.fates){Engine.FateResult r=engine.fate(f,p);r.remaining().forEach((k,v)->Engine.merge(costs,k,v));r.stats().forEach((k,v)->Engine.merge(stats,k,v));power+=r.power();if(r.stage()==6)done++;if(r.stage()>0)activeCount++;}
        groupTitle(body,tr("Remaining to stage VI"));LinearLayout c=card(body);valueRow(c,tr("Current stage"),number(done)+" / "+number(engine.fates.size())+" VI",accent);valueRow(c,tr("Achievement power"),amount(power),MUTED);gap(c,6);progressBar(c,done,engine.fates.size(),accent);gap(c,10);line(c);gap(c,6);section(c,tr("Remaining resources"));resources(c,costs);line(c);
        actionRow(c,tr("Total bonuses"),null,"sliders",accent,()->detailDialog(tr("Total bonuses"),list->{LinearLayout values=card(list);for(Map.Entry<String,Long> stat:stats.entrySet())valueRow(values,game(stat.getKey().replace("|%","")),stat.getKey().endsWith("|%")?decimal(stat.getValue()/100.0)+"%":amount(stat.getValue()),MUTED);}));
        filter("Search achievements, Palmon or bonuses","Hide stage VI");
        for(JSONObject f:engine.fates){Engine.FateResult r=engine.fate(f,p);String key=String.valueOf(f.getInt("group"));if((hide&&r.stage()==6)||!matches(name(f)+" "+f.optJSONArray("heroes")+" "+r.stats()))continue;
            LinearLayout item=card(body,r.stage()==6?theme.success:theme.line);add(item,title(name(f)));label(item,tr("Achievement power")+" "+amount(r.power()));gap(item,7);
            LinearLayout heroes=horizontal();heroes.setGravity(Gravity.TOP|Gravity.START);
            List<JSONObject> heroList=Engine.rows(f,"heroes");for(JSONObject h:heroList){LinearLayout hero=vertical();hero.setGravity(Gravity.CENTER_HORIZONTAL);hero.addView(art("palmon_icons",String.valueOf(h.getInt("id")),46,"Achievements",accent));TextView ht=txt(game(h.getString("name")),11,MUTED);ht.setGravity(Gravity.CENTER);add(hero,ht);weight(heroes,hero);}add(item,heroes);gap(item,10);
            if(getResources().getConfiguration().screenWidthDp>=410&&getResources().getConfiguration().fontScale<=1.15f){
                label(item,tr("Current stage"));LinearLayout stagesRow=horizontal();stagesRow.setBackground(background(theme.inset,15));stagesRow.setPadding(dp(3),dp(3),dp(3),dp(3));
                for(int i=0;i<ROMAN.length;i++){int stage=i;TextView tier=bold(ROMAN[i],13,i==r.stage()?accent:INK);tier.setGravity(Gravity.CENTER);tier.setMinHeight(dp(48));PalmonTheme.click(tier,i==r.stage()?theme.dockSelected:Color.TRANSPARENT,accent,dp(13),0,()->safe(()->stages().put(key,stage)));tier.setContentDescription(tr("Current stage")+" "+ROMAN[i]);tier.setSelected(i==r.stage());weight(stagesRow,tier);}add(item,stagesRow);gap(item,10);
            }else actionRow(item,tr("Current stage"),ROMAN[r.stage()],"check",accent,()->choose(tr("Current stage"),Arrays.asList(ROMAN),stage->safe(()->stages().put(key,stage))));line(item);
            resources(item,r.remaining());for(Map.Entry<String,Long> stat:r.stats().entrySet())label(item,game(stat.getKey().replace("|%",""))+": "+(stat.getKey().endsWith("|%")?stat.getValue()/100.0+"%":amount(stat.getValue())));line(item);actionRow(item,tr("All stages"),null,"",accent,()->fateDetails(f));
        }
    }
    private String modTitle(String key,boolean research){
        switch(key){
            case "title":return "Title";case "researchAid":return "Research aid";case "constructionAid":return "Construction aid";case "vip":return "VIP level";
            case "fieldlabSpeedPct1":return "Field Lab 1 speed (%)";case "fieldlabSpeedPct2":return "Field Lab 2 speed (%)";case "builderClassPct":return research?"Thrifty Science (%)":"Cost Cutter";
            case "limudroidPct":return "Limudroid research speed (%)";case "limudroidMinuteBonus":case "palmonBuildMin":return "Palmon time bonus (min)";
            case "scholarlyPassionMin":return "Scholarly Passion";case "guildOfficialPct":return "Guild official";case "sanctumPct":return "Sanctum buff";case "allianceTechPct":return "Guild technology";case "desertOfficialPct":return "Desert official";case "researchQueue":return "Research queue";
            case "masterBuilderPct":return "Master Builder";case "builderPassionMin":return "Builder's Passion";case "desertAdvEng":return "Advanced Engineering I";case "desertAdvEng2":return "Advanced Engineering II";case "desertAdvEng3":return "Advanced Engineering III";
            case "desertExpansion":return "Building Expansion I";case "desertExpansion2":return "Building Expansion II";case "desertExpansion3":return "Building Expansion III";case "desertSandcraft":return "Sandcraft";case "desertProspect":return "Prospect Tech";case "desertOracle":return "Oracle Craftsmanship";case "desertColossus":return "Colossus Build";case "desertBarracks":return "Barracks Fort";case "desertCalculus":return "Build Calculus";
            case "lifetimePass":return "Lifetime pass (+30%)";case "monthlyPass":return "Monthly pass (+10%)";case "squad4Active":return "Include Squad 4 in totals";default:return key;
        }
    }
    private String modHelp(String key,boolean research){
        switch(key){
            case "title":return "title";case "researchAid":case "constructionAid":return "aid";case "vip":return "vip";
            case "fieldlabSpeedPct1":case "fieldlabSpeedPct2":return "fieldLab";
            case "builderClassPct":return research?"thriftyScience":"costCutter";
            case "limudroidPct":return "limudroidSpeed";case "limudroidMinuteBonus":return "palmonResearch";case "palmonBuildMin":return "palmonBuilding";
            case "scholarlyPassionMin":return "scholarlyPassion";case "guildOfficialPct":return research?"guildResearch":"guildBuilding";case "sanctumPct":return research?"sanctumResearch":"sanctumBuilding";case "allianceTechPct":return research?"guildTechResearch":"guildTechBuilding";case "desertOfficialPct":return "desertOfficial";case "researchQueue":return "queue";
            case "masterBuilderPct":return "masterBuilder";case "builderPassionMin":return "buildersPassion";
            case "desertSandcraft":return "sandcraft";case "desertProspect":return "prospect";case "desertOracle":return "oracle";case "desertColossus":return "colossus";case "desertBarracks":return "barracks";case "desertCalculus":return "buildCalculus";
            case "lifetimePass":case "monthlyPass":return key;case "squad4Active":return "squad4";default:return "desertGeneral";
        }
    }
    private double[] modOptions(String key,boolean research){
        switch(key){
            case "title":return new double[]{0,15,20,25,30,40,50,60};
            case "researchAid":case "constructionAid":return new double[]{0,10,20};
            case "vip":return research?new double[]{0,5,10,15,20}:new double[]{0,5,10,20,30,50};
            case "guildOfficialPct":return new double[]{0,2};
            case "sanctumPct":return new double[]{0,20,21,22};
            case "allianceTechPct":return new double[]{0,1,2,3,4,5,6,7,8,9,10};
            case "desertOfficialPct":return new double[]{0,40};
            case "researchQueue":return new double[]{1,2};
            case "scholarlyPassionMin":case "builderPassionMin":return new double[]{0,36,72,108,144,180};
            case "masterBuilderPct":return new double[]{0,5,10,15,20,25};
            case "desertCalculus":return new double[]{0,.5,1,1.5,2,2.5};
            case "fieldlabSpeedPct1":case "fieldlabSpeedPct2":case "limudroidPct":case "limudroidMinuteBonus":case "palmonBuildMin":return null;
            default:return new double[]{0,1,2,3,4,5};
        }
    }
    private String titleCondition(String title,String condition){return game(title)+(condition.isEmpty()?"":" ("+tr(condition)+")");}
    private String optionLabel(String key,double value,boolean research){
        String n=NumberFormat.getNumberInstance().format(value);
        if(key.equals("researchQueue"))return tr(value==2?"Queue 2":"Queue 1");
        if(key.equals("scholarlyPassionMin")||key.equals("builderPassionMin"))return n+" min";
        String desc="";
        if(key.equals("title")){
            if(research){
                if(value==60)desc=titleCondition("Scientist / Warden","Cross-server win");else if(value==50)desc=game("Scientist");else if(value==40)desc=titleCondition("Scientist","S3 defence lost");else if(value==30)desc=titleCondition("Architect","Cross-server win");else if(value==25)desc=game("Architect")+" / "+titleCondition("Consort","Cross-server win");else if(value==20)desc=game("Consort")+" / "+titleCondition("Architect","S3 defence lost");
            }else{
                if(value==60)desc=titleCondition("Architect / Warden","Cross-server win");else if(value==50)desc=game("Architect");else if(value==40)desc=titleCondition("Architect","S3 defence lost");else if(value==30)desc=titleCondition("Scientist","Cross-server win");else if(value==25)desc=game("Scientist")+" / "+titleCondition("Consort","Cross-server win");else if(value==20)desc=game("Consort")+" / "+titleCondition("Scientist","S3 defence lost");
            }
            if(value==15)desc=titleCondition("Consort","S3 defence lost");
        }else if(key.equals("vip")&&value!=0){
            if(research)desc=value==5?"VIP 7":value==10?"VIP 10":value==15?"VIP 11":value==20?"VIP 12":"";
            else desc=value==5?"VIP 3–4":value==10?"VIP 5":value==20?"VIP 6–7":value==30?"VIP 8":value==50?"VIP 9+":"";
        }else if(key.equals("guildOfficialPct")&&value==2)desc=game(research?"Polymath":"Artisan");
        else if(key.equals("desertOfficialPct")&&value==40)desc=game("Sage of Oasis");
        return (desc.isEmpty()?"":desc+" · ")+n+"%";
    }
    private void modifiers(String type){
        try{
            JSONObject m=ProgressCodec.modifiers(part(type).getJSONObject("modifiers"),type.equals("technology"),false);boolean research=type.equals("technology");
            String[] keys=research?new String[]{"title","desertOfficialPct","researchAid","vip","guildOfficialPct","sanctumPct","allianceTechPct","limudroidPct","researchQueue","fieldlabSpeedPct1","fieldlabSpeedPct2","builderClassPct","scholarlyPassionMin","limudroidMinuteBonus"}:new String[]{"title","constructionAid","vip","guildOfficialPct","sanctumPct","allianceTechPct","builderClassPct","masterBuilderPct","builderPassionMin","palmonBuildMin","desertAdvEng","desertAdvEng2","desertAdvEng3","desertExpansion","desertExpansion2","desertExpansion3","desertSandcraft","desertProspect","desertOracle","desertColossus","desertBarracks","desertCalculus"};
            LinearLayout form=vertical();form.setPadding(dp(10),dp(8),dp(10),dp(12));form.setBackgroundColor(BG);Map<String,EditText> inputs=new LinkedHashMap<>();
            LinearLayout flagGroup=card(form);for(String k:research?ProgressCodec.TECH_BOOL:ProgressCodec.BUILD_BOOL){
                if(flagGroup.getChildCount()>0)line(flagGroup);LinearLayout row=horizontal();LinearLayout holder=vertical();toggleRow(holder,tr(modTitle(k,research)),m.optBoolean(k),on->{try{m.put(k,on);}catch(JSONException e){throw new IllegalStateException(e);}});weight(row,holder);row.addView(iconButton("info",tr(modTitle(k,research)),ACCENT,()->inputHelp(modTitle(k,research),modHelp(k,research))));add(flagGroup,row);
            }
            groupTitle(form,tr(research?"Research bonuses":"Building speed"));LinearLayout fields=card(form);
            for(String k:keys){
                String heading=k.equals("researchQueue")?"Research queue":k.equals("builderClassPct")?"Resource and time reductions":k.equals("desertAdvEng")?"Desert technology":null;
                if(heading!=null){groupTitle(form,tr(heading));fields=card(form);}else if(fields.getChildCount()>0)line(fields);
                helpLabel(fields,modTitle(k,research),modHelp(k,research));double[] options=modOptions(k,research);
                if(options==null){EditText e=field("");e.setInputType(android.text.InputType.TYPE_CLASS_NUMBER|android.text.InputType.TYPE_NUMBER_FLAG_DECIMAL);e.setText(String.valueOf(m.optDouble(k)));add(fields,e);inputs.put(k,e);}
                else{
                    List<Double> values=new ArrayList<>();for(double v:options)values.add(v);double cur=m.optDouble(k);if(!values.contains(cur))values.add(cur);Collections.sort(values);
                    List<String> labels=new ArrayList<>();for(double v:values)labels.add(optionLabel(k,v,research));Button picker=btn(optionLabel(k,cur,research)+"  ▾",()->{});
                    picker.setOnClickListener(v->choose(tr(modTitle(k,research)),labels,n->{try{m.put(k,values.get(n));picker.setText(getString(R.string.palmon_label_collapsed,labels.get(n)));}catch(JSONException e){dialog().setMessage(e.getMessage()).setPositiveButton("OK",null).show();}}));add(fields,picker);
                }gap(fields,8);
            }
            label(form,tr(research?"Do not include the automatic Adept Academic bonus in Palmon time.":"Do not include the automatic Master Mason bonus in Palmon time."));groupTitle(form,tr("Automatic bonuses"));LinearLayout autoGroup=card(form);
            if(research){Engine.ResearchFactors f=engine.researchFactors(tech(),m);helpValue(autoGroup,"Development resource reduction","developmentResearchCost",decimal(f.resource())+"%");line(autoGroup);helpValue(autoGroup,"Development research speed","developmentResearchSpeed",decimal(f.developmentSpeed())+"%");line(autoGroup);helpValue(autoGroup,"Guild Duel research speed","guildDuel",decimal(f.guildSpeed())+"%");line(autoGroup);helpValue(autoGroup,"Adept Academic","adeptAcademic",decimal(f.adeptMinutes())+" min");}
            else{Engine.BuildFactors f=engine.buildFactors(m,tech());helpValue(autoGroup,"Development resource reduction","developmentBuildingCost",decimal(f.resource())+"%");line(autoGroup);helpValue(autoGroup,"Development building speed","developmentBuildingSpeed",decimal(f.developmentSpeed())+"%");line(autoGroup);helpValue(autoGroup,"Master Mason (min)","masterMason",decimal(f.masonMinutes())+" min");}
            ScrollView view=new ScrollView(this);view.addView(form);
            dialog().setTitle(tr(research?"Research bonuses":"Building modifiers")).setView(view).setNegativeButton(tr("Cancel"),null).setPositiveButton(tr("Save"),(d,w)->safe(()->{
                for(Map.Entry<String,EditText> e:inputs.entrySet()){String v=e.getValue().getText().toString().replace(',','.');double n=v.isEmpty()?0:Double.parseDouble(v);if(!Double.isFinite(n))throw new IOException("Invalid value");m.put(e.getKey(),n);}part(type).put("modifiers",ProgressCodec.modifiers(m,research,false));
            })).show();
        }catch(Exception e){dialog().setMessage(e.getMessage()).setPositiveButton("OK",null).show();}
    }
    private void profileNameDialog(JSONObject profile){
        EditText e=field(tr("Profile name"));if(profile!=null)e.setText(profile.optString("name"));LinearLayout holder=vertical();holder.setPadding(dp(18),dp(12),dp(18),dp(6));add(holder,e);
        dialog().setTitle(tr(profile==null?"Create profile":"Rename profile")).setView(holder).setPositiveButton(tr("Save"),(d,w)->safe(()->{
            String n=e.getText().toString().trim();JSONArray a=library.getJSONArray("profiles");if(n.isEmpty()||n.codePointCount(0,n.length())>80||(profile==null&&a.length()>=100))throw new IOException(tr("error.profileName"));
            if(profile==null){JSONObject p=newProfile(n);a.put(p);library.put("activeID",p.getString("id"));selectActive();}else profile.put("name",n);
        })).setNegativeButton(tr("Cancel"),null).show();
    }
    private void profiles()throws Exception{
        JSONArray a=library.getJSONArray("profiles");groupTitle(body,tr("Local profiles"));LinearLayout group=card(body);
        for(int i=0;i<a.length();i++){
            JSONObject p=a.getJSONObject(i);boolean selected=p.getString("id").equalsIgnoreCase(library.getString("activeID"));int index=i;
            if(i>0)line(group);LinearLayout row=horizontal();row.setPadding(0,dp(8),0,dp(8));LinearLayout info=horizontal();info.addView(art("","",42,"Profiles",ACCENT));space(info,10);LinearLayout title=vertical();add(title,bold(p.getString("name"),17,INK));if(selected)label(title,tr("Active profile"));weight(info,title);
            PalmonTheme.click(info,Color.TRANSPARENT,ACCENT,dp(12),0,()->safe(()->{library.put("activeID",p.getString("id"));selectActive();}));info.setContentDescription(p.getString("name")+(selected?", "+tr("Active profile"):""));weight(row,info);
            row.addView(iconButton("more",p.getString("name")+" · "+tr("Progress actions"),ACCENT,()->{List<String> actions=new ArrayList<>();actions.add(tr("Rename profile"));if(a.length()>1)actions.add(tr("Delete profile"));choose(p.optString("name"),actions,n->{if(n==0){profileNameDialog(p);return;}dialog().setTitle(tr("Delete profile")).setMessage(p.optString("name")).setNegativeButton(tr("Cancel"),null).setPositiveButton(tr("Delete profile"),(d,w)->safe(()->{a.remove(index);if(selected){library.put("activeID",a.getJSONObject(0).getString("id"));selectActive();}})).show();});}));add(group,row);
        }
        line(group);actionRow(group,tr("Create profile"),null,"plus",ACCENT,()->profileNameDialog(null));backupCard();
    }
    private void backupCard(){
        groupTitle(body,tr("Backup"));LinearLayout c=card(body);label(c,tr("A backup contains all local profiles, progress, targets and modifiers. Restore replaces the current profile library."));gap(c,8);
        actionRow(c,tr("Export profile backup"),null,"export",ACCENT,()->document("backup",true));line(c);actionRow(c,tr("Restore profile backup"),null,"import",ACCENT,()->document("backup",false));
    }
    private void settings(){
        groupTitle(body,tr("Appearance"));LinearLayout c=card(body);
        String[] modes={"system","light","dark"},labels={"System appearance","Daylight","Midnight"};for(int i=0;i<modes.length;i++){String mode=modes[i];boolean chosen=mode.equals(appearance);LinearLayout row=horizontal();row.setPadding(0,dp(12),0,dp(12));row.setMinimumHeight(dp(48));weight(row,txt(tr(labels[i]),15,INK));if(chosen)row.addView(new NavIcon(this,"check",ACCENT),new LinearLayout.LayoutParams(dp(22),dp(22)));PalmonTheme.click(row,Color.TRANSPARENT,ACCENT,dp(11),0,()->{appearance=mode;getPreferences(MODE_PRIVATE).edit().putString("appearance",mode).apply();render();});row.setContentDescription(tr(labels[i]));row.setSelected(chosen);if(i>0)line(c);add(c,row);}
        groupTitle(body,tr("App language"));LinearLayout l=card(body);
        List<String> options=new ArrayList<>();options.add(tr("System language"));options.addAll(Arrays.asList(LANGUAGE_NAMES));
        actionRow(l,tr("App language"),"system".equals(languagePreference)?options.get(0):LANGUAGE_NAMES[Arrays.asList(LANGS).indexOf(lang)],"",ACCENT,()->choose(tr("Language"),options,n->{
            languagePreference=n==0?"system":LANGS[n-1];lang=n==0?DisplayFormats.language(Locale.getDefault()):languagePreference;
            getPreferences(MODE_PRIVATE).edit().putString("lang",languagePreference).apply();try{localize();render();}catch(Exception e){fatal(e);}
        }));label(l,tr("Language changes immediately for all profiles. Number formatting follows your device region."));
        backupCard();
        catalogCard();
        groupTitle(body,tr("About"));LinearLayout about=card(body);add(about,serif("Palmon Tools",21,INK));label(about,appVersion());label(about,tr("Offline data ready")+" · "+engine.version);label(about,tr("Independent, noncommercial community project. Not affiliated with or endorsed by the game publisher."));gap(about,12);
        line(about);gap(about,6);section(about,tr("Legal information"));label(about,tr("Legal texts are available in German and English. Internet connection required."));
        for(String[] item:new String[][]{{"Privacy","privacy.html"},{"Legal notice","impressum.html"},{"Support","support.html"}}){line(about);actionRow(about,tr(item[0]),null,"",ACCENT,()->openLegal(item[1]));}
        gap(about,10);add(about,btn(tr("Clear recovery copies"),()->dialog().setTitle(tr("Clear recovery copies")).setMessage(tr("Recovery copies may contain deleted profiles. Clear them to remove local restore and migration copies. Current profiles and exported backups are kept.")).setNegativeButton(tr("Cancel"),null).setPositiveButton(tr("Done"),(d,w)->{try{validateLibrary(library);if(!getPreferences(MODE_PRIVATE).edit().remove("restoreRecovery").remove("migrationRecovery").commit())throw new IOException(tr("Recovery copies could not be completely cleared."));}catch(Exception e){dialog().setMessage(e.getMessage()).setPositiveButton("OK",null).show();}}).show()));
    }
    private String appVersion(){try{android.content.pm.PackageInfo p=getPackageManager().getPackageInfo(getPackageName(),0);return "Android "+p.versionName+" · Build "+(android.os.Build.VERSION.SDK_INT>=28?p.getLongVersionCode():p.versionCode);}catch(Exception e){return "Android";}}
    private boolean automaticUpdates(){return getPreferences(MODE_PRIVATE).getBoolean("automaticCatalogUpdates",true);}
    @Override protected void onResume(){super.onResume();resumed=true;maybeAutomaticUpdate();}
    @Override protected void onPause(){resumed=false;super.onPause();}
    private void maybeAutomaticUpdate(){if(resumed&&ready&&catalogState!=null&&!autoChecked&&automaticUpdates()){autoChecked=true;checkCatalog(false);}}
    private void refreshCatalogStatus(){if(screen.equals("Settings")&&!isDestroyed()&&!isFinishing()&&resumed)render();}
    private void catalogCard(){
        groupTitle(body,tr("Catalog updates"));LinearLayout c=card(body);valueRow(c,tr("Catalog release"),number(catalogState.current().manifest().release()),MUTED);line(c);
        toggleRow(c,tr("Automatic catalog updates"),automaticUpdates(),on->{getPreferences(MODE_PRIVATE).edit().putBoolean("automaticCatalogUpdates",on).apply();if(on){autoChecked=false;maybeAutomaticUpdate();}});
        gap(c,8);Button check=btn(tr("Check for updates"),()->checkCatalog(true));check.setEnabled(!updateBusy);add(c,check);
        if(updateBusy){gap(c,8);ProgressBar progress=new ProgressBar(this,null,android.R.attr.progressBarStyleHorizontal);progress.setIndeterminate(true);add(c,progress);label(c,tr("Checking catalog…"));}
        if(!updateStatus.isEmpty())label(c,tr(updateStatus));if(!updateError.isEmpty())label(c,updateError);
        if(catalogState.previous()!=null){gap(c,8);Button rollback=btn(tr("Restore previous catalog")+" ("+catalogState.previous().manifest().release()+")",()->dialog().setTitle(tr("Restore previous catalog?")).setMessage(tr("The previous validated catalog replaces the current one only if all profiles remain compatible.")).setNegativeButton(tr("Cancel"),null).setPositiveButton(tr("Restore previous catalog"),(d,w)->rollbackCatalog()).show());rollback.setEnabled(!updateBusy);add(c,rollback);}
        label(c,tr("Updates download public catalog data only. Your profiles stay on this device."));
    }
    private void checkCatalog(boolean manual){
        if(updateBusy||catalogState==null)return;updateBusy=true;updateError="";updateStatus="";refreshCatalogStatus();CatalogUpdates.State before=catalogState;
        new Thread(()->{
            try{
                CatalogUpdates.Manifest manifest=CatalogUpdates.remoteManifest();
                if(manifest.release()<=before.current().manifest().release()||(!manual&&manifest.release()<=before.highest())){
                    runOnUiThread(()->finishCatalog(manifest.release()>before.current().manifest().release()?"Newer catalog deferred":"Catalog is up to date",""));return;
                }
                CatalogUpdates.Snapshot downloaded=CatalogUpdates.download(manifest);Engine candidate=downloaded.validated();CatalogUpdates.State next=before.install(downloaded,manual);
                runOnUiThread(()->{if(isDestroyed()||isFinishing())return;if(!resumed||(!manual&&!automaticUpdates())){finishCatalog("Newer catalog deferred","");return;}applyCatalog(next,candidate,"Catalog updated",manual);});
            }catch(Exception e){runOnUiThread(()->finishCatalog("Offline catalog retained",manual?safeUpdateError(e):""));}
        },"palmon-catalog-update").start();
    }
    private String safeUpdateError(Exception e){String msg=e.getMessage();return msg==null?e.getClass().getSimpleName():msg;}
    private void finishCatalog(String status,String error){if(isDestroyed()||isFinishing())return;updateBusy=false;updateStatus=status;updateError=error;refreshCatalogStatus();}
    private void rollbackCatalog(){
        if(updateBusy)return;updateBusy=true;updateError="";refreshCatalogStatus();CatalogUpdates.State before=catalogState;
        new Thread(()->{try{CatalogUpdates.State next=before.rollback();Engine candidate=next.current().validated();runOnUiThread(()->{if(!resumed){finishCatalog("Offline catalog retained","");return;}applyCatalog(next,candidate,"Previous catalog restored",true);});}catch(Exception e){runOnUiThread(()->finishCatalog("Offline catalog retained",safeUpdateError(e)));}},"palmon-catalog-rollback").start();
    }
    private void applyCatalog(CatalogUpdates.State next,Engine candidate,String status,boolean manual){
        if(isDestroyed()||isFinishing())return;
        try{
            // The latest in-memory library includes any edits made during the download.
            // Verify every profile again on the UI thread, then atomically persist only
            // the catalog. Recreating the Activity invalidates old calculator dialogs.
            new ProgressCodec(candidate).validateLibrary(library,false);
            catalogStore.save(next);updateBusy=false;updateStatus=status;autoChecked=true;recreate();
        }catch(Exception e){finishCatalog("Offline catalog retained",manual?safeUpdateError(e):"");}
    }
    private void openLegal(String page){try{startActivity(new Intent(Intent.ACTION_VIEW,Uri.parse("https://palmon-tools.github.io/palmon-calculator-tools/"+page+"#"+(lang.equals("de")?"de":"en"))));}catch(ActivityNotFoundException e){dialog().setMessage(tr("Legal texts are available in German and English. Internet connection required.")).setPositiveButton("OK",null).show();}}
    private static String toolForRequest(int request){return request>=30?"achievements":request>=20?"buildings":"technology";}
    private int requestFor(String type,boolean export){return (type.equals("technology")?10:type.equals("buildings")?20:30)+(export?0:1);}
    private void document(String type,boolean export){
        pendingProfile=active.optString("id");int request=type.equals("backup")?(export?1:2):requestFor(type,export);
        Intent i=new Intent(export?Intent.ACTION_CREATE_DOCUMENT:Intent.ACTION_OPEN_DOCUMENT).setType("application/json").addCategory(Intent.CATEGORY_OPENABLE);
        if(export)i.putExtra(Intent.EXTRA_TITLE,type.equals("backup")?"palmon-profiles.json":type.equals("technology")?"current_tech_levels.json":type.equals("buildings")?"current_building_levels.json":"current_fate_stages.json");
        try{startActivityForResult(i,request);}catch(ActivityNotFoundException e){dialog().setMessage(tr("error.invalidImport")).setPositiveButton("OK",null).show();}
    }
    @Override protected void onSaveInstanceState(Bundle out){super.onSaveInstanceState(out);out.putString("pendingProfile",pendingProfile);out.putBoolean("autoChecked",autoChecked);out.putString("updateStatus",updateStatus);out.putString("screen",screen);out.putString("selectedTree",selectedTree);out.putString("query",query);out.putBoolean("hide",hide);out.putInt("scroll",scroll==null?restoredScroll:scroll.getScrollY());out.putStringArrayList("expanded",new ArrayList<>(expandedResources));}
    @Override protected void onActivityResult(int request,int result,Intent data){
        super.onActivityResult(request,result,data);if(result!=RESULT_OK||data==null||data.getData()==null)return;
        if(!ready){deferredRequest=request;deferredDocument=data;return;}handleDocument(request,data);
    }
    private void handleDocument(int request,Intent data){
        Uri uri=data.getData();try{
            boolean backup=request==1||request==2,export=request==1||(!backup&&request%10==0);String type=toolForRequest(request);
            if(!backup&&!active.getString("id").equalsIgnoreCase(pendingProfile))throw new IOException(tr("error.staleSession"));
            if(export){
                JSONObject payload=backup?codec.validateLibrary(library,false):codec.legacyExport(type,part(type));
                byte[] bytes=payload.toString(2).getBytes(StandardCharsets.UTF_8);if(bytes.length>(backup?ProgressCodec.BACKUP_LIMIT:ProgressCodec.LEGACY_LIMIT))throw new IOException("File too large");
                try(OutputStream out=getContentResolver().openOutputStream(uri,"wt")){if(out==null)throw new IOException("Export failed");out.write(bytes);}
            }else{
                JSONObject raw=new JSONObject(read(getContentResolver().openInputStream(uri),backup?ProgressCodec.BACKUP_LIMIT:ProgressCodec.LEGACY_LIMIT));
                if(backup){
                    JSONObject candidate=codec.validateLibrary(raw,false);
                    dialog().setTitle(tr("Replace all local profiles?")).setMessage(tr("A recovery copy of the previous profile library is kept on this device before restore. After a successful restore, older restore copies are removed if the previous library was valid.")).setNegativeButton(tr("Cancel"),null).setPositiveButton(tr("Save"),(d,w)->{
                        try{String encoded=candidate.toString();if(encoded.getBytes(StandardCharsets.UTF_8).length>ProgressCodec.BACKUP_LIMIT)throw new IOException("File too large");String previous=codec.validateLibrary(library,false).toString();
                            if(!getPreferences(MODE_PRIVATE).edit().putString("restoreRecovery",previous).putString("profiles",encoded).putBoolean("a4Migrated",true).commit())throw new IOException("Save failed");
                            library=candidate;selectActive();render();
                        }catch(Exception e){dialog().setMessage(e.getMessage()).setPositiveButton("OK",null).show();}
                    }).show();
                }else {
                    JSONObject payload=codec.legacyImport(type,raw);String expected=active.getString("id");
                    dialog().setTitle(tr(type.equals("achievements")?"Replace saved stages":type.equals("buildings")?"Replace saved levels":"Replace saved levels")).setMessage(tr(type.equals("achievements")?"This changes all saved achievement stages.":type.equals("buildings")?"This changes your saved building levels or targets. Modifiers are kept.":"This changes your saved technology levels. Modifiers are kept.")).setNegativeButton(tr("Cancel"),null).setPositiveButton(tr("Save"),(d,w)->safe(()->{
                        if(!expected.equalsIgnoreCase(active.getString("id")))throw new IOException(tr("error.staleSession"));
                        JSONObject p=part(type);if(type.equals("buildings")){p.put("levels",payload.getJSONObject("levels"));p.put("targets",payload.getJSONObject("targets"));}else p.put(type.equals("achievements")?"stages":"levels",payload);
                    })).show();
                }
            }
        }catch(Exception e){dialog().setMessage(tr("error.invalidImport")+"\n"+e.getMessage()).setPositiveButton("OK",null).show();}
    }
    /** Android 16 uses the predictive back dispatcher instead of onBackPressed. */
    private void updateBackCallback(){
        if(android.os.Build.VERSION.SDK_INT<33)return;
        if(!"Home".equals(screen)&&ready){
            if(predictiveBack==null){predictiveBack=()->{if(toolScreen())navBack();else change("Home");};
                getOnBackInvokedDispatcher().registerOnBackInvokedCallback(android.window.OnBackInvokedDispatcher.PRIORITY_DEFAULT,predictiveBack);}
        }else unregisterBackCallback();
    }
    private void unregisterBackCallback(){
        if(android.os.Build.VERSION.SDK_INT>=33&&predictiveBack!=null){
            getOnBackInvokedDispatcher().unregisterOnBackInvokedCallback(predictiveBack);predictiveBack=null;
        }
    }
    @Override protected void onDestroy(){unregisterBackCallback();super.onDestroy();}
    @Override public void onBackPressed(){if(!ready){super.onBackPressed();return;}if(toolScreen())navBack();else if(!screen.equals("Home"))change("Home");else super.onBackPressed();}
}

