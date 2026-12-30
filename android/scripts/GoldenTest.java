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
    public static void main(String[] args)throws Exception {
        Path root=Path.of(args[0]),fixtures=root.resolve("ios/Packages/PalmonCore/Tests/PalmonCoreTests/Fixtures");
        Engine engine=new Engine(load(root.resolve("techtrees_final.json")),load(root.resolve("buildings_final.json")),load(root.resolve("fates_final.json")));
        eq(engine.trees.size(),19,"trees");eq(engine.buildings.size(),65,"buildings");eq(engine.fates.size(),36,"fates");int count=0;
        for(JSONObject c:Engine.rows(load(fixtures.resolve("technology_reference.json")),"cases")){
            JSONObject levels=c.getJSONObject("levels");
            if(c.optBoolean("allMaxed"))for(JSONObject tree:engine.trees)for(JSONObject t:Engine.rows(tree,"techs"))levels.put(Engine.id(t),t.getInt("max_level"));
            Engine.Snapshot s=engine.technology(levels,c.getJSONObject("modifiers"));String n=c.getString("name");total(s.grand(),c.getJSONObject("grand"),n);
            for(String key:s.groups().keySet())total(s.groups().get(key),c.getJSONObject("trees").getJSONObject(key),n+" "+key);count++;
        }
        for(JSONObject c:Engine.rows(load(Path.of(args[1])),"cases")){
            Engine.Snapshot s=engine.building(c.getJSONObject("levels"),c.getJSONObject("targets"),c.getJSONObject("modifiers"),c.getJSONObject("tech"));String n=c.getString("name");total(s.grand(),c.getJSONObject("grand"),n);
            for(String key:s.items().keySet())total(s.items().get(key),c.getJSONObject("instances").getJSONObject(key),n+" "+key);count++;
        }
        for(JSONObject c:Engine.rows(load(fixtures.resolve("fate_reference.json")),"cases")){
            Map<String,Long> costs=new TreeMap<>(),stats=new TreeMap<>();long power=0;int active=0,done=0;
            for(JSONObject f:engine.fates){String key=String.valueOf(f.getInt("group"));Engine.FateResult r=engine.fate(f,c.getJSONObject("stages"));JSONObject e=c.getJSONObject("perFate").getJSONObject(key);eq(r.stage(),e.getInt("stage"),key+" stage");eq(r.remaining(),map(e.getJSONObject("remaining")),key+" cost");eq(r.stats(),map(e.getJSONObject("stats")),key+" stats");eq(r.power(),e.getLong("power"),key+" power");r.remaining().forEach((k,v)->Engine.merge(costs,k,v));r.stats().forEach((k,v)->Engine.merge(stats,k,v));power+=r.power();if(r.stage()>0)active++;if(r.stage()==6)done++;}
            JSONObject t=c.getJSONObject("totals");eq(costs,map(t.getJSONObject("remaining")),"fate total costs");eq(stats,map(t.getJSONObject("stats")),"fate total stats");eq(power,t.getLong("power"),"fate power");eq(active,t.getInt("active"),"fate active");eq(done,t.getInt("maxed"),"fate maxed");count++;
        }
        System.out.println("PASS: "+count+" golden scenarios (all 19 tree, 65 building slot and 36 fate subtotals).");
    }
}
