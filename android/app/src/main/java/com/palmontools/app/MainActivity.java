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

/** Native Android prototype. No WebView, external SDK, accounts or network permission. */
public class MainActivity extends Activity {
    private static final int BG=0xff142322, CARD=0xff213834, INK=0xfff1f8eb, MUTED=0xffb5ccbd, ACCENT=0xffb8e986;
    private static final String[] LANGS={"en","de","ja","ko","zh-Hans","zh-Hant","th"};
    private static final String[] LANGUAGE_NAMES={"English","Deutsch","日本語","한국어","简体中文","繁體中文","ไทย"};
    private static final String[] ROMAN={"0","I","II","III","IV","V","VI"};
    private final Map<String,String> strings=new HashMap<>();
    private Engine engine; private JSONObject library,active;
    private LinearLayout shell,body; private ScrollView scroll;
    private String screen="Home", selectedTree=null, query="", lang="en"; private boolean hide=false;
    private int dp(float v){return Math.round(v*getResources().getDisplayMetrics().density);}
    private String tr(String s){return strings.getOrDefault(s,s);}
    private String name(JSONObject o){String fallback=o.optString("display_name",o.optString("name",o.optString("label")));return strings.getOrDefault("game.id."+o.optString("name_key"),tr("game."+fallback).equals("game."+fallback)?fallback:tr("game."+fallback));}
    private String read(InputStream is)throws IOException {
        try(InputStream in=is; ByteArrayOutputStream out=new ByteArrayOutputStream()){
            byte[] buf=new byte[8192];int n;while((n=in.read(buf))!=-1){if(out.size()+n>25*1024*1024)throw new IOException("File too large");out.write(buf,0,n);}return out.toString(StandardCharsets.UTF_8.name());
        }
    }
    private JSONObject asset(String p)throws Exception{return new JSONObject(read(getAssets().open(p)));}
    private JSONObject newProgress(String key)throws JSONException{return new JSONObject().put("schemaVersion",1).put(key,new JSONObject());}
    private JSONObject newProfile(String name)throws JSONException{return new JSONObject().put("id",UUID.randomUUID().toString()).put("name",name)
        .put("technology",newProgress("levels").put("modifiers",new JSONObject()))
        .put("buildings",newProgress("levels").put("targets",new JSONObject()).put("modifiers",new JSONObject()))
        .put("achievements",newProgress("stages"));}
    private void loadProfiles()throws Exception {
        String saved=getPreferences(MODE_PRIVATE).getString("profiles",null);
        if(saved==null){JSONObject p=newProfile("Default");library=new JSONObject().put("schemaVersion",1).put("activeID",p.getString("id")).put("profiles",new JSONArray().put(p));}
        else library=new JSONObject(saved);
        validateLibrary(library);selectActive();
    }
    private void validateLibrary(JSONObject data)throws Exception {
        if(data.getInt("schemaVersion")!=1)throw new IOException("Unsupported backup");
        JSONArray a=data.getJSONArray("profiles");if(a.length()<1||a.length()>100)throw new IOException("Invalid profiles");
        Set<String> ids=new HashSet<>();boolean found=false;
        for(int i=0;i<a.length();i++){
            JSONObject p=a.getJSONObject(i);String id=p.getString("id");UUID.fromString(id);String n=p.getString("name").trim();
            if(!ids.add(id)||n.isEmpty()||n.length()>80)throw new IOException("Invalid profile");found|=id.equalsIgnoreCase(data.getString("activeID"));
            for(String key:new String[]{"technology","buildings","achievements"}){
                JSONObject part=p.getJSONObject(key);if(part.getInt("schemaVersion")!=1)throw new IOException("Unknown schema");
                part.getJSONObject(key.equals("achievements")?"stages":"levels");
                if(!key.equals("achievements"))part.getJSONObject("modifiers");
                if(key.equals("buildings"))part.getJSONObject("targets");
            }
        }
        if(!found)throw new IOException("Active profile missing");
    }
    private void selectActive()throws JSONException {
        JSONArray a=library.getJSONArray("profiles");for(int i=0;i<a.length();i++){JSONObject p=a.getJSONObject(i);if(p.getString("id").equalsIgnoreCase(library.getString("activeID"))){active=p;return;}}throw new JSONException("Active profile missing");
    }
    private void save()throws Exception {
        if(!getPreferences(MODE_PRIVATE).edit().putString("profiles",library.toString()).commit())throw new IOException("Save failed");
    }
    private JSONObject part(String key)throws JSONException{return active.getJSONObject(key);}
    private JSONObject tech()throws JSONException{return part("technology").getJSONObject("levels");}
    private Engine.Snapshot ts()throws JSONException{return engine.technology(tech(),part("technology").getJSONObject("modifiers"));}
    private Engine.Snapshot bs()throws JSONException{JSONObject p=part("buildings");return engine.building(p.getJSONObject("levels"),p.getJSONObject("targets"),p.getJSONObject("modifiers"),tech());}
    private JSONObject stages()throws JSONException{return part("achievements").getJSONObject("stages");}
    private void localize()throws IOException {
        strings.clear();String input=read(getAssets().open("localization/"+lang+".lproj/Localizable.strings"));
        Matcher m=Pattern.compile("^\\s*\"((?:\\\\.|[^\"\\\\])*)\"\\s*=\\s*\"((?:\\\\.|[^\"\\\\])*)\"\\s*;",Pattern.MULTILINE).matcher(input);
        while(m.find())strings.put(unescape(m.group(1)),unescape(m.group(2)));
    }
    private static String unescape(String s){return s.replace("\\n","\n").replace("\\\"","\"").replace("\\\\","\\");}
    @Override public void onCreate(Bundle b){
        super.onCreate(b);
        String device=Locale.getDefault().toLanguageTag();String defaultLang=device.startsWith("zh")?(device.contains("Hant")||device.contains("TW")||device.contains("HK")?"zh-Hant":"zh-Hans"):Locale.getDefault().getLanguage();lang=getPreferences(MODE_PRIVATE).getString("lang",defaultLang);
        if(!Arrays.asList(LANGS).contains(lang))lang="en";
        try{localize();}catch(Exception ignored){}
        TextView loading=txt(tr("Loading offline data…"),20,INK);loading.setGravity(Gravity.CENTER);loading.setBackgroundColor(BG);setContentView(loading);
        new Thread(()->{
            try{engine=new Engine(asset("techtrees_final.json"),asset("buildings_final.json"),asset("fates_final.json"));loadProfiles();runOnUiThread(this::render);}
            catch(Exception e){runOnUiThread(()->fatal(e));}
        }).start();
    }
    private void fatal(Exception e){TextView error=txt(tr("Saved progress could not be opened. Editing is disabled to protect the file.")+"\n"+e.getMessage(),17,INK);error.setPadding(dp(24),dp(40),dp(24),dp(24));error.setBackgroundColor(BG);setContentView(error);}
    private GradientDrawable background(int color,int radius){GradientDrawable d=new GradientDrawable();d.setColor(color);d.setCornerRadius(dp(radius));return d;}
    private TextView txt(String value,int sp,int color){TextView t=new TextView(this);t.setText(value);t.setTextSize(sp);t.setTextColor(color);return t;}
    private LinearLayout vertical(){LinearLayout l=new LinearLayout(this);l.setOrientation(LinearLayout.VERTICAL);return l;}
    private void add(LinearLayout l,View child){l.addView(child,new LinearLayout.LayoutParams(-1,-2));}
    private TextView title(String s){TextView t=txt(s,23,INK);t.setTypeface(null,Typeface.BOLD);return t;}
    private void label(LinearLayout l,String s){TextView t=txt(s,15,MUTED);t.setPadding(0,dp(4),0,dp(4));add(l,t);}
    private Button btn(String text,Runnable r){Button b=new Button(this);b.setAllCaps(false);b.setText(text);b.setTextColor(ACCENT);b.setOnClickListener(v->r.run());return b;}
    private LinearLayout card(LinearLayout parent){LinearLayout item=vertical();item.setPadding(dp(16),dp(13),dp(16),dp(13));item.setBackground(background(CARD,16));LinearLayout.LayoutParams p=new LinearLayout.LayoutParams(-1,-2);p.bottomMargin=dp(12);parent.addView(item,p);return item;}
    private void change(String next){screen=next;selectedTree=null;query="";hide=false;render();}
    private void render(){
        try{
            shell=vertical();shell.setBackgroundColor(BG);shell.setOnApplyWindowInsetsListener((v,insets)->{if(android.os.Build.VERSION.SDK_INT>=30){android.graphics.Insets a=insets.getInsets(WindowInsets.Type.systemBars());v.setPadding(a.left,a.top,a.right,a.bottom);}return insets;});
            LinearLayout header=vertical();header.setPadding(dp(18),dp(8),dp(18),dp(8));add(header,title("Palmon Tools"));label(header,active.getString("name")+"  •  "+tr(screen));add(shell,header);
            scroll=new ScrollView(this);body=vertical();body.setPadding(dp(16),dp(8),dp(16),dp(12));scroll.addView(body);shell.addView(scroll,new LinearLayout.LayoutParams(-1,0,1));
            switch(screen){
                case "Home" -> home();
                case "Tools" -> tools();
                case "Technology" -> technology();
                case "Buildings" -> buildings();
                case "Achievements" -> achievements();
                case "Profiles" -> profiles();
                case "Settings" -> settings();
            }
            LinearLayout nav=new LinearLayout(this);
            for(String s:new String[]{"Home","Tools","Profiles","Settings"}){Button b=btn(tr(s),()->change(s));b.setTextSize(12);nav.addView(b,new LinearLayout.LayoutParams(0,-2,1));}
            add(shell,nav);setContentView(shell);
        }catch(Exception e){fatal(e);}
    }
    private String amount(long v){NumberFormat n=NumberFormat.getNumberInstance();n.setMaximumFractionDigits(2);return v>=1000000000L?n.format(v/1e9)+" B":v>=1000000?n.format(v/1e6)+" M":n.format(v);}
    private String duration(double seconds){long s=(long)Math.max(0,seconds);return (s/86400)+"d "+(s%86400/3600)+"h "+(s%3600/60)+"m";}
    private void resources(LinearLayout layout,Map<String,Long> map){for(Map.Entry<String,Long> e:map.entrySet()){TextView t=txt(e.getKey()+"   "+amount(e.getValue()),15,INK);t.setPadding(0,dp(3),0,dp(3));t.setOnClickListener(v->new AlertDialog.Builder(this).setTitle(e.getKey()).setMessage(NumberFormat.getIntegerInstance().format(e.getValue())).setPositiveButton("OK",null).show());add(layout,t);}}
    private void total(LinearLayout parent,String text,Engine.Total t){LinearLayout c=card(parent);add(c,title(text));label(c,tr("Remaining upgrades")+": "+t.stages+"  •  "+duration(t.time));resources(c,t.net);}
    private void progress(LinearLayout parent,String title,Engine.Snapshot s,Runnable action){LinearLayout c=card(parent);add(c,title(title));label(c,(s.planned()-s.grand().stages)+" / "+s.planned());ProgressBar bar=new ProgressBar(this,null,android.R.attr.progressBarStyleHorizontal);bar.setMax(Math.max(1,s.planned()));bar.setProgress(s.planned()-s.grand().stages);add(c,bar);label(c,duration(s.grand().time));add(c,btn(tr("Tools"),action));}
    private void home()throws Exception{
        add(body,title(tr("Your upgrade planning companion")));label(body,tr("Offline data ready")+" · "+engine.version);
        progress(body,tr("Technology"),ts(),()->change("Technology"));progress(body,tr("Buildings"),bs(),()->change("Buildings"));
        LinearLayout c=card(body);add(c,title(tr("Achievements")));int done=0;for(JSONObject f:engine.fates)if(engine.fate(f,stages()).stage()==6)done++;label(c,done+" / "+engine.fates.size());add(c,btn(tr("Achievements"),()->change("Achievements")));
    }
    private void tools(){String[] names={"Technology","Buildings","Achievements"};String[] descriptions={"Research costs and upgrade times","Building levels, targets and resources","Fate stages, costs and bonuses"};for(int i=0;i<names.length;i++){String key=names[i];LinearLayout c=card(body);add(c,title(tr(key)));label(c,tr(descriptions[i]));add(c,btn(tr(key),()->change(key)));}}
    private interface Checked {void run()throws Exception;}
    private void safe(Checked action){String before=library.toString();try{action.run();save();int offset=scroll.getScrollY();render();scroll.post(()->scroll.scrollTo(0,offset));}catch(Exception e){try{library=new JSONObject(before);selectActive();}catch(Exception ignored){}render();new AlertDialog.Builder(this).setMessage(e.getMessage()).setPositiveButton("OK",null).show();}}
    private void filter(String search,String toggle){EditText input=new EditText(this);input.setSingleLine();input.setHint(tr(search));input.setText(query);add(body,input);LinearLayout row=new LinearLayout(this);CheckBox cb=new CheckBox(this);cb.setText(tr(toggle));cb.setChecked(hide);row.addView(cb,new LinearLayout.LayoutParams(0,-2,1));Button apply=btn(tr("Search"),()->{query=input.getText().toString();hide=cb.isChecked();render();});row.addView(apply);add(body,row);}
    private boolean matches(String value){return value.toLowerCase(Locale.ROOT).contains(query.trim().toLowerCase(Locale.ROOT));}
    private void choose(String caption,List<String> labels,java.util.function.IntConsumer handler){new AlertDialog.Builder(this).setTitle(caption).setItems(labels.toArray(new String[0]),(d,n)->handler.accept(n)).show();}
    private void technology()throws Exception{
        Engine.Snapshot s=ts();JSONObject levels=tech();total(body,tr("Remaining total"),s.grand());
        add(body,btn(tr("Research modifiers"),()->modifiers("technology")));
        if(selectedTree==null){for(JSONObject tree:engine.trees){String key=tree.getString("label");LinearLayout c=card(body);add(c,title(name(tree)));label(c,tr("Remaining upgrades")+": "+s.groups().get(key).stages);add(c,btn(tr("Level details"),()->{selectedTree=key;query="";render();}));}return;}
        add(body,btn("‹ "+tr("Research trees"),()->{selectedTree=null;query="";render();}));
        filter("Search technologies","Hide completed technologies");
        for(JSONObject tree:engine.trees)if(selectedTree.equals(tree.getString("label"))){
            List<JSONObject> items=Engine.rows(tree,"techs");items.sort(Comparator.comparingInt(a->a.optInt("layers")));
            add(body,btn(tr("Max tree levels"),()->new AlertDialog.Builder(this).setTitle(tr("Confirm progress change")).setNegativeButton(tr("Cancel"),null).setPositiveButton(tr("Save"),(d,w)->safe(()->{for(JSONObject t:items)levels.put(Engine.id(t),t.getInt("max_level"));})).show()));
            for(JSONObject t:items){int cur=engine.currentTech(levels,t),max=t.getInt("max_level");String key=Engine.id(t);if((hide&&cur==max)||!matches(name(t)))continue;
                LinearLayout c=card(body);add(c,title(name(t)));label(c,tr("Current level")+": "+cur+" / "+max+" · "+duration(s.items().get(key).time));resources(c,s.items().get(key).net);
                add(c,btn(tr("Current level"),()->{List<String> a=new ArrayList<>();for(int i=0;i<=max;i++)a.add(""+i);choose(name(t),a,n->safe(()->levels.put(key,n)));}));
            }
        }
    }
    private void buildingPick(Engine.Building b,JSONObject state,String title){
        try{List<Double> values=new ArrayList<>(Collections.singletonList(0.0));List<String> labels=new ArrayList<>(Collections.singletonList("0"));for(JSONObject l:b.levels()){double level=l.getDouble("level");if(level>0&&!values.contains(level)){values.add(level);labels.add(l.optString("level_label",String.valueOf(level)));}}
            choose(title,labels,n->safe(()->state.put(b.id(),values.get(n))));
        }catch(Exception e){fatal(e);}
    }
    private void buildings()throws Exception{
        JSONObject p=part("buildings"),levels=p.getJSONObject("levels"),targets=p.getJSONObject("targets");Engine.Snapshot s=bs();
        total(body,tr("Remaining total"),s.grand());add(body,btn(tr("Building modifiers"),()->modifiers("buildings")));filter("Search buildings","Hide completed buildings");
        for(Engine.Building b:engine.buildings){double cur=b.snap(levels.optDouble(b.id(),0)),target=b.target(targets);String n=name(b.data())+(b.slot()==1?"":" #"+b.slot());if((hide&&cur>=target)||!matches(n))continue;
            LinearLayout c=card(body);add(c,title(n));label(c,tr("Current level")+" "+cur+"  →  "+tr("Target level")+" "+target+" · "+duration(s.items().get(b.id()).time));resources(c,s.items().get(b.id()).net);
            add(c,btn(tr("Current level"),()->buildingPick(b,levels,tr("Current level"))));add(c,btn(tr("Target level"),()->buildingPick(b,targets,tr("Target level"))));}
    }
    private void achievements()throws Exception{
        JSONObject p=stages();Map<String,Long> costs=new TreeMap<>(),stats=new TreeMap<>();long power=0;
        for(JSONObject f:engine.fates){Engine.FateResult r=engine.fate(f,p);r.remaining().forEach((k,v)->Engine.merge(costs,k,v));r.stats().forEach((k,v)->Engine.merge(stats,k,v));power+=r.power();}
        LinearLayout c=card(body);add(c,title(tr("Remaining to stage VI")));resources(c,costs);label(c,tr("Power")+": "+amount(power));filter("Search achievements, Palmon or bonuses","Hide completed achievements");
        for(JSONObject f:engine.fates){Engine.FateResult r=engine.fate(f,p);String key=String.valueOf(f.getInt("group"));if((hide&&r.stage()==6)||!matches(name(f)+" "+f.optJSONArray("heroes")+" "+r.stats()))continue;
            LinearLayout item=card(body);add(item,title(name(f)));label(item,ROMAN[r.stage()]+" / VI  •  "+tr("Power")+" "+amount(r.power()));
            for(JSONObject h:Engine.rows(f,"heroes"))label(item,h.getString("name"));resources(item,r.remaining());
            for(Map.Entry<String,Long> stat:r.stats().entrySet())label(item,stat.getKey().replace("|%","")+": "+(stat.getKey().endsWith("|%")?stat.getValue()/100.0+"%":amount(stat.getValue())));
            add(item,btn(tr("Stage"),()->choose(name(f),Arrays.asList(ROMAN),n->safe(()->p.put(key,n)))));}
    }
    private void modifiers(String type){
        try{
            JSONObject m=part(type).getJSONObject("modifiers");boolean research=type.equals("technology");
            String[] keys=research?new String[]{"title","researchAid","vip","fieldlabSpeedPct1","fieldlabSpeedPct2","builderClassPct","limudroidPct","limudroidMinuteBonus","scholarlyPassionMin","guildOfficialPct","sanctumPct","allianceTechPct","desertOfficialPct","researchQueue"}:Engine.BUILD_LIMITS.keySet().toArray(new String[0]);
            LinearLayout form=vertical();form.setPadding(dp(16),0,dp(16),0);Map<String,EditText> inputs=new LinkedHashMap<>();
            for(String k:keys){label(form,k);EditText e=new EditText(this);e.setInputType(android.text.InputType.TYPE_CLASS_NUMBER|android.text.InputType.TYPE_NUMBER_FLAG_DECIMAL);e.setText(String.valueOf(m.optDouble(k,k.equals("researchQueue")?1:0)));add(form,e);inputs.put(k,e);}
            Map<String,CheckBox> flags=new LinkedHashMap<>();for(String k:research?new String[]{"lifetimePass","squad4Active"}:new String[]{"lifetimePass","monthlyPass"}){CheckBox b=new CheckBox(this);b.setText(k);b.setChecked(m.optBoolean(k));add(form,b);flags.put(k,b);}
            ScrollView view=new ScrollView(this);view.addView(form);
            new AlertDialog.Builder(this).setTitle(tr("Resource and time reductions")).setView(view).setNegativeButton(tr("Cancel"),null).setPositiveButton(tr("Save"),(d,w)->safe(()->{
                JSONObject replacement=new JSONObject();for(Map.Entry<String,EditText> e:inputs.entrySet()){String v=e.getValue().getText().toString();double n=v.isEmpty()?0:Double.parseDouble(v);if(!Double.isFinite(n))throw new IOException("Invalid value");replacement.put(e.getKey(),n);}for(Map.Entry<String,CheckBox> e:flags.entrySet())replacement.put(e.getKey(),e.getValue().isChecked());part(type).put("modifiers",replacement);
            })).show();
        }catch(Exception e){fatal(e);}
    }
    private void profiles()throws Exception{
        JSONArray a=library.getJSONArray("profiles");for(int i=0;i<a.length();i++){JSONObject p=a.getJSONObject(i);LinearLayout c=card(body);add(c,title(p.getString("name")));add(c,btn(tr("Select"),()->safe(()->{library.put("activeID",p.getString("id"));selectActive();}))); }
        add(body,btn(tr("Create profile"),()->{EditText e=new EditText(this);e.setHint(tr("Profile name"));new AlertDialog.Builder(this).setTitle(tr("Create profile")).setView(e).setPositiveButton(tr("Save"),(d,w)->safe(()->{String n=e.getText().toString().trim();if(n.isEmpty()||n.length()>80||a.length()>=100)throw new IOException("Invalid profile name");JSONObject p=newProfile(n);a.put(p);library.put("activeID",p.getString("id"));selectActive();})).setNegativeButton(tr("Cancel"),null).show();}));
    }
    private void settings(){
        add(body,title(tr("Language")));add(body,btn(LANGUAGE_NAMES[Arrays.asList(LANGS).indexOf(lang)],()->choose(tr("Language"),Arrays.asList(LANGUAGE_NAMES),n->{lang=LANGS[n];getPreferences(MODE_PRIVATE).edit().putString("lang",lang).apply();try{localize();render();}catch(Exception e){fatal(e);}})));
        LinearLayout c=card(body);add(c,title(tr("About")));label(c,"Android 0.1.0 · Build 1");label(c,tr("Independent, noncommercial community project. Not affiliated with or endorsed by the game publisher."));
        label(c,"Offline preview · no account, ads, analytics or network access.");
        add(body,btn(tr("Export backup"),()->{Intent i=new Intent(Intent.ACTION_CREATE_DOCUMENT).setType("application/json").putExtra(Intent.EXTRA_TITLE,"palmon-profiles.json");startActivityForResult(i,1);}));
        add(body,btn(tr("Restore backup"),()->startActivityForResult(new Intent(Intent.ACTION_OPEN_DOCUMENT).setType("application/json").addCategory(Intent.CATEGORY_OPENABLE),2)));
    }
    @Override protected void onActivityResult(int request,int result,Intent data){
        super.onActivityResult(request,result,data);if(result!=RESULT_OK||data==null||data.getData()==null)return;Uri uri=data.getData();
        try{
            if(request==1){try(OutputStream out=getContentResolver().openOutputStream(uri)){if(out==null)throw new IOException("Export failed");out.write(library.toString(2).getBytes(StandardCharsets.UTF_8));}}
            if(request==2){JSONObject candidate=new JSONObject(read(getContentResolver().openInputStream(uri)));validateLibrary(candidate);
                new AlertDialog.Builder(this).setTitle(tr("Restore backup")).setMessage("Replace all local profiles?").setNegativeButton(tr("Cancel"),null).setPositiveButton(tr("Save"),(d,w)->safe(()->{library=candidate;selectActive();})).show();}
        }catch(Exception e){new AlertDialog.Builder(this).setMessage(e.getMessage()).setPositiveButton("OK",null).show();}
    }
    @Override public void onBackPressed(){if(screen.equals("Technology")&&selectedTree!=null){selectedTree=null;render();}else if(!screen.equals("Home"))change("Home");else super.onBackPressed();}
}
