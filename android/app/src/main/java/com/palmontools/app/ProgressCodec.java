package com.palmontools.app;

import org.json.*;
import java.util.*;
import java.math.BigDecimal;
import java.util.regex.*;

/** Native-independent schema, legacy interchange and cross-platform validation. */
public final class ProgressCodec {
    public static final int BACKUP_LIMIT=20*1024*1024, LEGACY_LIMIT=5*1024*1024;
    public static final String[] TECH_NUM={"title","researchAid","vip","fieldlabSpeedPct1","fieldlabSpeedPct2","builderClassPct","limudroidPct","limudroidMinuteBonus","scholarlyPassionMin","guildOfficialPct","sanctumPct","allianceTechPct","desertOfficialPct"};
    public static final String[] TECH_BOOL={"lifetimePass","squad4Active"},BUILD_BOOL={"lifetimePass","monthlyPass"};
    private final Engine engine;
    private final Map<String,Integer> techMax=new LinkedHashMap<>();
    private final Map<String,Engine.Building> slots=new LinkedHashMap<>();
    private final Set<String> fateKeys=new LinkedHashSet<>();
    public ProgressCodec(Engine engine)throws JSONException {
        this.engine=engine;for(JSONObject tree:engine.trees)for(JSONObject t:Engine.rows(tree,"techs"))techMax.put(Engine.id(t),t.getInt("max_level"));
        for(Engine.Building b:engine.buildings)slots.put(b.id(),b);
        for(JSONObject f:engine.fates)fateKeys.add(String.valueOf(f.getInt("group")));
    }
    private static JSONException invalid(String key){return new JSONException("Invalid or incompatible progress: "+key);}
    private static double number(Object n,String key)throws JSONException{
        if(!(n instanceof Number))throw invalid(key);
        double value=((Number)n).doubleValue();if(!Double.isFinite(value))throw invalid(key);return value;
    }
    private static int version(JSONObject o)throws JSONException{double n=number(o.get("schemaVersion"),"schemaVersion");if(n!=1)throw invalid("schemaVersion");return 1;}
    private static String uuid(Object input)throws JSONException{
        if(!(input instanceof String))throw invalid("UUID");
        String v=(String)input;try{String s=UUID.fromString(v).toString();if(!s.equalsIgnoreCase(v))throw invalid("UUID");return s;}catch(IllegalArgumentException ex){throw invalid("UUID");}
    }
    public static JSONObject modifiers(JSONObject src,boolean research,boolean migration)throws JSONException{
        JSONObject out=new JSONObject();Collection<String> numeric=research?Arrays.asList(TECH_NUM):Engine.BUILD_LIMITS.keySet();
        for(String k:numeric){
            double n=src.has(k)?number(src.get(k),k):0;
            double max=research?(k.equals("builderClassPct")?5:Double.MAX_VALUE):Engine.BUILD_LIMITS.get(k);
            if(!migration&&(n<0||n>max))throw invalid(k);out.put(k,Math.max(0,Math.min(max,n)));
        }
        for(String k:research?TECH_BOOL:BUILD_BOOL){Object b=src.has(k)?src.get(k):Boolean.FALSE;if(!(b instanceof Boolean))throw invalid(k);out.put(k,b);}
        if(research){double q=src.has("researchQueue")?number(src.get("researchQueue"),"researchQueue"):1;if(!migration&&q!=1&&q!=2)throw invalid("researchQueue");out.put("researchQueue",q==2?2:1);}
        return out;
    }
    private JSONObject validatedMap(JSONObject input,String type)throws JSONException{
        JSONObject out=new JSONObject();Iterator<String> it=input.keys();
        while(it.hasNext()){String k=it.next();double n=number(input.get(k),k);
            switch(type){
                case "technology":Integer max=techMax.get(k);if(max==null||n<0||n>max||n!=Math.rint(n))throw invalid(k);out.put(k,(int)n);break;
                case "buildings":Engine.Building b=slots.get(k);if(b==null||n<0||Math.abs(b.snap(n)-n)>1e-10)throw invalid(k);out.put(k,b.snap(n));break;
                case "achievements":if(!fateKeys.contains(k)||n<0||n>6||n!=Math.rint(n))throw invalid(k);out.put(k,(int)n);break;
                default:throw invalid(type);
            }
        }return out;
    }
    public JSONObject validateLibrary(JSONObject data,boolean migration)throws JSONException{
        version(data);JSONArray a=data.getJSONArray("profiles");if(a.length()<1||a.length()>100)throw invalid("profiles");
        String active=uuid(data.get("activeID"));Set<String> ids=new HashSet<>();JSONArray profiles=new JSONArray();
        for(int i=0;i<a.length();i++){
            JSONObject src=a.getJSONObject(i);String id=uuid(src.get("id"));Object rawName=src.get("name");
            if(!(rawName instanceof String)||((String)rawName).trim().isEmpty()||((String)rawName).codePointCount(0,((String)rawName).length())>80||!ids.add(id))throw invalid("profile");
            JSONObject tech=src.getJSONObject("technology"),build=src.getJSONObject("buildings"),fate=src.getJSONObject("achievements");version(tech);version(build);version(fate);
            JSONObject tl=validatedMap(tech.getJSONObject("levels"),"technology"),bl=validatedMap(build.getJSONObject("levels"),"buildings"),bt=validatedMap(build.getJSONObject("targets"),"buildings"),fs=validatedMap(fate.getJSONObject("stages"),"achievements");
            JSONObject tm=modifiers(tech.getJSONObject("modifiers"),true,migration),bm=modifiers(build.getJSONObject("modifiers"),false,migration);
            // Reject invalid or overflowing derived values instead of overwriting the user's state.
            Engine.ResearchFactors rf=engine.researchFactors(tl,tm);
            if(!Double.isFinite(rf.speed())||!Double.isFinite(rf.flat()))throw invalid("research factors");
            JSONObject p=new JSONObject().put("id",id).put("name",rawName)
                    .put("technology",new JSONObject().put("schemaVersion",1).put("levels",tl).put("modifiers",tm))
                    .put("buildings",new JSONObject().put("schemaVersion",1).put("levels",bl).put("targets",bt).put("modifiers",bm))
                    .put("achievements",new JSONObject().put("schemaVersion",1).put("stages",fs));
            profiles.put(p);
        }
        if(!ids.contains(active))throw invalid("activeID");return new JSONObject().put("schemaVersion",1).put("activeID",active).put("profiles",profiles);
    }
    private static final Pattern INTEGER=Pattern.compile("^[+-]?[0-9]+"),DECIMAL=Pattern.compile("^[+-]?(?:[0-9]+(?:\\.[0-9]*)?|\\.[0-9]+)(?:[eE][+-]?[0-9]+)?");
    private static String prefix(Object input,Pattern p){
        if(!(input instanceof Number)&&!(input instanceof String))return null;
        Matcher m=p.matcher(input.toString().trim());return m.find()?m.group():null;
    }
    private static int bounded(String prefix,int max){
        if(prefix==null)return 0;try{return new BigDecimal(prefix).max(BigDecimal.ZERO).min(BigDecimal.valueOf(max)).intValue();}catch(NumberFormatException e){return prefix.startsWith("-")?0:max;}
    }
    private JSONObject importBuildings(JSONObject source)throws JSONException{
        JSONObject out=new JSONObject();for(Engine.Building b:slots.values())if(source.has(b.id())){
            String p=prefix(source.get(b.id()),DECIMAL);double v=0;if(p!=null)try{v=new BigDecimal(p).doubleValue();if(v==Double.POSITIVE_INFINITY)v=Double.MAX_VALUE;}catch(NumberFormatException ignored){}
            out.put(b.id(),b.snap(v));
        }return out;
    }
    /** Returns a tool-specific payload. Unknown keys are ignored only in legacy files. */
    public JSONObject legacyImport(String type,JSONObject source)throws JSONException{
        JSONObject out=new JSONObject();
        if(type.equals("technology")){
            for(Map.Entry<String,Integer> e:techMax.entrySet())if(source.has(e.getKey())){
                String p=prefix(source.get(e.getKey()),INTEGER);if(p!=null)out.put(e.getKey(),bounded(p,e.getValue()));
            }
        }else if(type.equals("achievements")){
            for(String k:fateKeys)if(source.has(k))out.put(k,bounded(prefix(source.get(k),INTEGER),6));
        }else if(type.equals("buildings")){
            JSONObject levels=importBuildings(source),targets=importBuildings(Engine.obj(source,"_targets"));
            if(levels.length()==0&&targets.length()==0&&source.length()!=0)throw invalid("unknown building keys");
            return new JSONObject().put("levels",levels).put("targets",targets);
        }else throw invalid(type);
        if(out.length()==0&&source.length()!=0)throw invalid("unknown keys");return out;
    }
    public JSONObject legacyExport(String type,JSONObject part)throws JSONException{
        switch(type){
            case "technology":return validatedMap(part.getJSONObject("levels"),type);
            case "achievements":return validatedMap(part.getJSONObject("stages"),type);
            case "buildings":return validatedMap(part.getJSONObject("levels"),type).put("_targets",validatedMap(part.getJSONObject("targets"),type));
            default:throw invalid(type);
        }
    }
}
