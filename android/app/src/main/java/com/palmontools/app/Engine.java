package com.palmontools.app;

import org.json.*;
import java.util.*;

/** Framework-independent calculation port of the accepted Swift PalmonCore. */
public final class Engine {
    public final List<JSONObject> trees, fates;
    public final List<Building> buildings = new ArrayList<>();
    public final String version;
    public static List<JSONObject> rows(JSONObject o,String k) throws JSONException {
        ArrayList<JSONObject> r=new ArrayList<>(); JSONArray a=o.getJSONArray(k);
        for(int i=0;i<a.length();i++) r.add(a.getJSONObject(i)); return r;
    }
    public static JSONObject obj(JSONObject o,String k) {JSONObject value=o.optJSONObject(k);return value==null?new JSONObject():value;}
    public static String id(JSONObject o) throws JSONException {return o.getString("name_key");}
    public record Building(JSONObject data,String id,int slot) {
        public String title(){return data.optString("display_name")+(slot==1?"":" #"+slot);}
        public List<JSONObject> levels() throws JSONException {return rows(data,"levels");}
        public double snap(double value) throws JSONException {
            if(!Double.isFinite(value)||value<=0)return 0;
            double n=0; for(JSONObject l:levels()){double v=l.getDouble("level"); if(v<=value+1e-9)n=Math.max(n,v);} return n;
        }
        public double target(JSONObject p) throws JSONException {return snap(p.optDouble(id,Math.min(35,data.getInt("max_level"))));}
        public double max() throws JSONException {return snap(Double.MAX_VALUE);}
    }
    public Engine(JSONObject tech,JSONObject b,JSONObject f) throws JSONException {
        trees=rows(tech,"trees");version=obj(tech,"meta").optString("version");
        Set<String> excluded=new HashSet<>(Arrays.asList("Generator","Brick Kiln","Super Brick Kiln","Holy Tower","Mithril Workshop","Super Mithril Workshop","Storehouse","Guild Hall"));
        Map<Integer,Integer> slots=new HashMap<>(); for(int k:new int[]{3,9,12,13,14,58,59,69})slots.put(k,4);slots.put(8,7);
        Set<String> ids=new HashSet<>();
        for(JSONObject t:trees)for(JSONObject x:rows(t,"techs")){
            if(!ids.add(id(x)))throw new JSONException("Duplicate technology");
            validateLevels(rows(x,"levels"));
        }
        ids.clear();
        for(JSONObject item:rows(b,"buildings")){
            validateLevels(rows(item,"levels"));
            if(excluded.contains(item.optString("display_name")))continue;
            int type=item.getInt("build_type");String key=item.optString("name_key");
            if(key.isEmpty())key="build_type_"+type;
            for(int i=1;i<=slots.getOrDefault(type,1);i++){
                String slot=key+(i==1?"":"#"+i);if(!ids.add(slot))throw new JSONException("Duplicate building slot");
                buildings.add(new Building(item,slot,i));
            }
        }
        fates=new ArrayList<>();
        Set<Integer> groups=new HashSet<>();
        for(JSONObject item:rows(f,"fates")){
            int group=item.getInt("group");if(!groups.add(group))throw new JSONException("Duplicate achievement");
            if(!item.optBoolean("hidden")&&group>3)fates.add(item);
        }
        fates.sort(Comparator.comparingInt((JSONObject a)->a.optInt("rank")).thenComparingInt(a->a.optInt("group")));
        if(trees.isEmpty()||buildings.isEmpty()||fates.isEmpty())throw new JSONException("Empty catalog");
    }
    private static void validateLevels(List<JSONObject> list) throws JSONException {
        if(list.isEmpty())throw new JSONException("Empty levels");
        for(JSONObject l:list){
            if(l.getLong("up_time_seconds")<0)throw new JSONException("Negative time");
            JSONObject c=l.getJSONObject("cost");Iterator<String> it=c.keys();
            while(it.hasNext())if(c.getLong(it.next())<0)throw new JSONException("Negative resource");
        }
    }
    public static final class Total {
        public final Map<String,Long> raw=new TreeMap<>(),net=new TreeMap<>();
        public long rawTime; public double time; public int stages;
        public void add(Total x){
            x.raw.forEach((k,v)->merge(raw,k,v)); x.net.forEach((k,v)->merge(net,k,v));
            rawTime=Math.addExact(rawTime,x.rawTime);time+=x.time;stages+=x.stages;
        }
    }
    public record Snapshot(Total grand,Map<String,Total> items,Map<String,Total> groups,int planned) {}
    static void merge(Map<String,Long> m,String k,long v){m.merge(k,v,Math::addExact);}
    static double mod(JSONObject m,String k,double limit){double x=m.optDouble(k,0);return Double.isFinite(x)?Math.max(0,Math.min(x,limit)):0;}
    static double mod(JSONObject m,String k){return mod(m,k,Double.MAX_VALUE);}
    static double sum(JSONObject m,String...keys){double n=0;for(String k:keys)n+=mod(m,k);return n;}
    static int lv(JSONObject p,String k,int max){return Math.max(0,Math.min(max,p.optInt(k,0)));}
    public int currentTech(JSONObject p,JSONObject t)throws JSONException{return lv(p,id(t),t.getInt("max_level"));}
    public record ResearchFactors(double resource,double developmentSpeed,double guildSpeed,double adeptMinutes,double speed,double flat,double material,double electricity,double timeFactor){}
    public ResearchFactors researchFactors(JSONObject levels,JSONObject m)throws JSONException {
        double resource=lv(levels,"tech_name_new_101200_12_title",5)*0.5;
        double speed=sum(levels,"tech_name_new_100400_4_title","tech_name_new_101900_19_title","tech_name_new_102600_26_title","tech_name_new_103300_33_title");
        double developmentSpeed=speed,guildSpeed=0;
        for(JSONObject tree:trees)if("Guild Duel".equals(tree.optString("label"))){
            boolean maxed=true;for(JSONObject t:rows(tree,"techs"))maxed&=currentTech(levels,t)==t.getInt("max_level");
            if(maxed){speed+=10;guildSpeed=10;}
        }
        speed+=sum(m,"vip","title","researchAid")+(m.optBoolean("lifetimePass")?30:0)+mod(m,m.optInt("researchQueue")==2?"fieldlabSpeedPct2":"fieldlabSpeedPct1")+sum(m,"limudroidPct","guildOfficialPct","sanctumPct","allianceTechPct","desertOfficialPct");
        double flat=(sum(m,"limudroidMinuteBonus","scholarlyPassionMin")+lv(levels,"new_tech_name_000015_name",5)*2)*60;
        double builder=mod(m,"builderClassPct",5),material=1-(resource+builder)/100,electricity=1-builder/100,tf=1/(1+speed/100);
        return new ResearchFactors(resource,developmentSpeed,guildSpeed,lv(levels,"new_tech_name_000015_name",5)*2,speed,flat,material,electricity,tf);
    }
    public Total researchLevel(JSONObject level,ResearchFactors f)throws JSONException{
        Total t=new Total();JSONObject c=level.getJSONObject("cost");Iterator<String> it=c.keys();while(it.hasNext()){String k=it.next();merge(t.raw,k,c.getLong(k));}
        t.rawTime=level.getLong("up_time_seconds");t.time=Math.max(0,Math.floor(t.rawTime*f.timeFactor)-f.flat);t.stages=1;finishResearch(t,f.material,f.electricity);return t;
    }
    public Snapshot technology(JSONObject levels,JSONObject m)throws JSONException {
        ResearchFactors f=researchFactors(levels,m);
        double material=f.material,electricity=f.electricity;
        Total grand=new Total();Map<String,Total> per=new LinkedHashMap<>(),groups=new LinkedHashMap<>();int planned=0;
        for(JSONObject tree:trees){
            Total group=new Total();boolean include=!"Squad 4".equals(tree.optString("label"))||m.optBoolean("squad4Active");
            List<JSONObject> ts=rows(tree,"techs");ts.sort(Comparator.comparingInt((JSONObject t)->t.optInt("layers")).thenComparingInt(t->t.optInt("tech_type")));
            for(JSONObject t:ts){
                Total total=new Total();int current=currentTech(levels,t);if(include)planned+=t.getInt("max_level");
                for(JSONObject l:rows(t,"levels"))if(l.getInt("level")>current){
                    total.add(researchLevel(l,f));
                }
                finishResearch(total,material,electricity);per.put(id(t),total);group.add(total);if(include)grand.add(total);
            }
            finishResearch(group,material,electricity);groups.put(tree.getString("label"),group);
        }
        finishResearch(grand,material,electricity);return new Snapshot(grand,per,groups,planned);
    }
    static void finishResearch(Total t,double material,double electricity){
        t.net.clear();t.raw.forEach((k,v)->t.net.put(k,Math.round(v*(k.startsWith("TriumphBadge")?1:k.startsWith("Electricity")?electricity:material))));
    }
    public static final Map<String,Double> BUILD_LIMITS;
    static {
        LinkedHashMap<String,Double> x=new LinkedHashMap<>();
        String[] keys={"title","constructionAid","vip","builderClassPct","masterBuilderPct","builderPassionMin","palmonBuildMin","guildOfficialPct","sanctumPct","allianceTechPct","desertAdvEng","desertAdvEng2","desertAdvEng3","desertExpansion","desertExpansion2","desertExpansion3","desertSandcraft","desertProspect","desertOracle","desertColossus","desertBarracks","desertCalculus"};
        double[] limits={60,20,50,5,25,180,100000000,2,22,10,5,5,5,5,5,5,5,5,5,5,5,2.5};
        for(int i=0;i<keys.length;i++)x.put(keys[i],limits[i]);BUILD_LIMITS=Collections.unmodifiableMap(x);
    }
    public record BuildFactors(double resource,double developmentSpeed,double masonMinutes,double speed,double material,double coin,double flat,JSONObject modifiers){}
    public BuildFactors buildFactors(JSONObject input,JSONObject tech)throws JSONException {
        JSONObject m=new JSONObject();for(Map.Entry<String,Double> e:BUILD_LIMITS.entrySet())m.put(e.getKey(),mod(input,e.getKey(),e.getValue()));
        double resource=lv(tech,"tech_name_new_100900_9_title",5)*0.5,speed=0;
        for(String k:new String[]{"tech_name_new_100100_1_title","tech_name_new_101600_16_title","tech_name_new_102300_23_title","tech_name_new_103000_30_title"})speed+=lv(tech,k,5);
        double developmentSpeed=speed;
        speed+=sum(m,"title","constructionAid","vip","guildOfficialPct","sanctumPct","allianceTechPct","masterBuilderPct")+(input.optBoolean("lifetimePass")?30:0)+(input.optBoolean("monthlyPass")?10:0);
        double material=1-Math.round((resource+mod(m,"builderClassPct"))*100)/10000.0,coin=1-Math.round(mod(m,"desertCalculus")*100)/10000.0;
        double flat=Math.round((sum(m,"builderPassionMin","palmonBuildMin")+lv(tech,"new_tech_name_000014_name",5)*2)*60);

        return new BuildFactors(resource,developmentSpeed,lv(tech,"new_tech_name_000014_name",5)*2,speed,material,coin,flat,m);
    }
    public double buildingSpeed(BuildFactors f,int type){
        String[] desert={"desertSandcraft","desertProspect","desertOracle","desertColossus","desertBarracks"};
        return f.speed+(type>=71&&type<=75?sum(f.modifiers,"desertAdvEng","desertAdvEng2","desertAdvEng3","desertExpansion","desertExpansion2","desertExpansion3",desert[type-71]):0);
    }
    public Total buildingLevel(JSONObject l,int type,BuildFactors f)throws JSONException{
        Total total=new Total();JSONObject c=l.getJSONObject("cost");Iterator<String> it=c.keys();
        while(it.hasNext()){String k=it.next();long v=c.getLong(k);double factor=k.startsWith("Gold")||k.startsWith("Lumber")||k.startsWith("Steel")?f.material:k.equals("resource_42")?f.coin:1;merge(total.raw,k,v);merge(total.net,k,(long)Math.ceil(v*factor));}
        total.rawTime=l.getLong("up_time_seconds");total.time=Math.max(0,Math.floor(total.rawTime*(1/(1+buildingSpeed(f,type)/100)))-f.flat);total.stages=1;return total;
    }
    public Snapshot building(JSONObject levels,JSONObject targets,JSONObject input,JSONObject tech)throws JSONException {
        BuildFactors f=buildFactors(input,tech);
        Total grand=new Total();Map<String,Total> per=new LinkedHashMap<>();int planned=0;
        for(Building b:buildings){
            Total total=new Total();double cur=b.snap(levels.optDouble(b.id,0)),target=b.target(targets);int type=b.data.getInt("build_type");
            for(JSONObject l:b.levels()){
                double level=l.getDouble("level");if(level>0&&level<=target)planned++;
                if(level<=cur||level>target||level==0)continue;
                total.add(buildingLevel(l,type,f));
            }
            per.put(b.id,total);grand.add(total);
        }
        return new Snapshot(grand,per,Collections.emptyMap(),planned);
    }
    public record FateResult(int stage,Map<String,Long> remaining,Map<String,Long> stats,long power){}
    public FateResult fate(JSONObject f,JSONObject progress)throws JSONException {
        int stage=lv(progress,String.valueOf(f.getInt("group")),6);
        Map<String,Long> costs=new TreeMap<>(),stats=new TreeMap<>();long power=0;
        for(JSONObject l:rows(f,"levels")){
            int q=l.getInt("quality");JSONObject cost=l.optJSONObject("upgrade_cost");
            if(q>=Math.max(1,stage)&&cost!=null)merge(costs,cost.getString("item"),cost.getLong("count"));
            if(q==stage){power=l.getLong("power");for(JSONObject s:rows(l,"stats"))merge(stats,s.getString("name")+(s.optBoolean("pct")?"|%":""),s.getLong("value"));}
        }
        return new FateResult(stage,costs,stats,power);
    }
}
