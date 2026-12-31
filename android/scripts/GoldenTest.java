package com.palmontools.app;
import java.nio.file.*;
import java.util.*;
import org.json.*;

public class GoldenTest {
    static JSONObject load(Path p)throws Exception{return new JSONObject(Files.readString(p));}
    static void eq(Object actual,Object expected,String label){if(!Objects.equals(actual,expected))throw new AssertionError(label+" actual="+actual+" expected="+expected);}
    static void close(double a,double b,String label){if(Math.abs(a-b)>0.001)throw new AssertionError(label+" "+a+" != "+b);}
    static Map<String,Long> map(JSONObject o)throws Exception {Map<String,Long> m=new TreeMap<>();Iterator<String> it=o.keys();while(it.hasNext()){String k=it.next();m.put(k,o.getLong(k));}return m;}
    static void total(Engine.Total t,JSONObject e,String key)throws Exception{
        eq(t.raw,map(e.getJSONObject("rawResources")),key+" raw");eq(t.net,map(e.getJSONObject("adjustedResources")),key+" adjusted");eq(t.rawTime,e.getLong("rawTimeSeconds"),key+" raw time");close(t.time,e.getDouble("adjustedTimeSeconds"),key+" time");
        if(e.has("stages"))eq(t.stages,e.getInt("stages"),key+" stages");
    }
    static void factors(JSONObject e,String name,Object[] a)throws Exception{for(int i=0;i<a.length;i+=2)close((Double)a[i+1],e.getDouble((String)a[i]),name+" factor "+a[i]);}
    public static void main(String[] args)throws Exception {
        Path root=Path.of(args[0]),fixtures=Path.of(args[1]);
        Engine engine=new Engine(load(root.resolve("techtrees_final.json")),load(root.resolve("buildings_final.json")),load(root.resolve("fates_final.json")));
        eq(engine.trees.size(),19,"trees");eq(engine.buildings.size(),65,"buildings");eq(engine.fates.size(),36,"fates");int count=0;
        Map<String,Engine.ResearchFactors> researchFactors=new HashMap<>();Map<String,Engine.BuildFactors> buildFactors=new HashMap<>();
        for(JSONObject c:Engine.rows(load(fixtures.resolve("technology_reference.json")),"cases")){
            JSONObject levels=c.getJSONObject("levels");
            if(c.optBoolean("allMaxed"))for(JSONObject tree:engine.trees)for(JSONObject t:Engine.rows(tree,"techs"))levels.put(Engine.id(t),t.getInt("max_level"));
            Engine.Snapshot s=engine.technology(levels,c.getJSONObject("modifiers"));String n=c.getString("name");total(s.grand(),c.getJSONObject("grand"),n);
            Engine.ResearchFactors f=engine.researchFactors(levels,c.getJSONObject("modifiers"));researchFactors.put(n,f);JSONObject x=c.getJSONObject("factors");
            factors(x,n,new Object[]{"developmentResourcePct",f.resource(),"developmentSpeedPct",f.developmentSpeed(),"guildDuelSpeedPct",f.guildSpeed(),"adeptAcademicMinutes",f.adeptMinutes(),"speedBonusPct",f.speed(),"materialFactor",f.material(),"electricityFactor",f.electricity(),"timeFactor",f.timeFactor(),"flatSeconds",f.flat()});
            for(String key:s.groups().keySet())total(s.groups().get(key),c.getJSONObject("trees").getJSONObject(key),n+" "+key);count++;
        }
        for(JSONObject c:Engine.rows(load(fixtures.resolve("building_reference.json")),"cases")){
            Engine.Snapshot s=engine.building(c.getJSONObject("levels"),c.getJSONObject("targets"),c.getJSONObject("modifiers"),c.getJSONObject("tech"));String n=c.getString("name");total(s.grand(),c.getJSONObject("grand"),n);
            Engine.BuildFactors f=engine.buildFactors(c.getJSONObject("modifiers"),c.getJSONObject("tech"));buildFactors.put(n,f);JSONObject x=c.getJSONObject("factors");
            factors(x,n,new Object[]{"developmentResourcePct",f.resource(),"developmentSpeedPct",f.developmentSpeed(),"masterMasonMinutes",f.masonMinutes(),"speedBonusPct",f.speed(),"materialFactor",f.material(),"coinFactor",f.coin(),"flatSeconds",f.flat()});
            for(String key:s.items().keySet())total(s.items().get(key),c.getJSONObject("instances").getJSONObject(key),n+" "+key);count++;
        }
        for(JSONObject c:Engine.rows(load(fixtures.resolve("fate_reference.json")),"cases")){
            Map<String,Long> costs=new TreeMap<>(),stats=new TreeMap<>();long power=0;int active=0,done=0;
            for(JSONObject f:engine.fates){String key=String.valueOf(f.getInt("group"));Engine.FateResult r=engine.fate(f,c.getJSONObject("stages"));JSONObject e=c.getJSONObject("perFate").getJSONObject(key);eq(r.stage(),e.getInt("stage"),key+" stage");eq(r.remaining(),map(e.getJSONObject("remaining")),key+" cost");eq(r.stats(),map(e.getJSONObject("stats")),key+" stats");eq(r.power(),e.getLong("power"),key+" power");r.remaining().forEach((k,v)->Engine.merge(costs,k,v));r.stats().forEach((k,v)->Engine.merge(stats,k,v));power+=r.power();if(r.stage()>0)active++;if(r.stage()==6)done++;}
            JSONObject t=c.getJSONObject("totals");eq(costs,map(t.getJSONObject("remaining")),"fate total costs");eq(stats,map(t.getJSONObject("stats")),"fate total stats");eq(power,t.getLong("power"),"fate power");eq(active,t.getInt("active"),"fate active");eq(done,t.getInt("maxed"),"fate maxed");count++;
        }
        Map<String,JSONObject> tech=new HashMap<>();for(JSONObject tree:engine.trees)for(JSONObject t:Engine.rows(tree,"techs"))tech.put(Engine.id(t),t);
        Map<String,Engine.Building> buildings=new HashMap<>();for(Engine.Building b:engine.buildings)buildings.put(b.id(),b);
        int details=0;for(JSONObject e:Engine.rows(load(fixtures.resolve("details.json")),"cases")){
            String key=e.getString("key"),name=e.getString("scenario"),kind=e.getString("kind");double lv=e.getDouble("level");
            JSONObject row=null;boolean research=kind.equals("technology");Engine.Building b=research?null:buildings.get(key);
            for(JSONObject l:research?Engine.rows(tech.get(key),"levels"):b.levels())if(l.getDouble("level")==lv){row=l;break;}
            if(row==null)throw new AssertionError("Missing level "+key+" "+lv);
            total(research?engine.researchLevel(row,researchFactors.get(name)):engine.buildingLevel(row,b.data().getInt("build_type"),buildFactors.get(name)),e,name+" "+key+" "+lv);details++;
        }
        System.out.println("PASS: "+details+" individual web level cost/time comparisons and all reference bonus factors.");
        System.out.println("PASS: "+count+" golden scenarios (all 19 tree, 65 building slot and 36 fate subtotals).");
    }
}
