package com.palmontools.app;
import java.nio.file.*;
import org.json.*;

public class CodecTest {
    static int count=0;
    static void check(boolean b,String message){if(!b)throw new AssertionError(message);count++;}
    interface Action{void run()throws Exception;}
    static void reject(Action a,String label)throws Exception{try{a.run();throw new AssertionError("Accepted "+label);}catch(JSONException expected){count++;}}
    static JSONObject part(JSONObject p,String key)throws Exception{return p.getJSONArray("profiles").getJSONObject(0).getJSONObject(key);}
    static JSONObject copy(JSONObject p){return new JSONObject(p.toString());}
    static JSONObject base()throws Exception{
        String id="6335ab72-1b7c-42d7-a352-ec6df48330d0";
        JSONObject profile=new JSONObject().put("id",id).put("name","Test 日本語");
        profile.put("technology",new JSONObject().put("schemaVersion",1).put("levels",new JSONObject()).put("modifiers",new JSONObject()));
        profile.put("buildings",new JSONObject().put("schemaVersion",1).put("levels",new JSONObject()).put("targets",new JSONObject()).put("modifiers",new JSONObject()));
        profile.put("achievements",new JSONObject().put("schemaVersion",1).put("stages",new JSONObject()));
        return new JSONObject().put("schemaVersion",1).put("activeID",id).put("profiles",new JSONArray().put(profile));
    }
    public static void main(String[] args)throws Exception{
        Path root=Path.of(args[0]);Engine e=new Engine(GoldenTest.load(root.resolve("techtrees_final.json")),GoldenTest.load(root.resolve("buildings_final.json")),GoldenTest.load(root.resolve("fates_final.json")));ProgressCodec codec=new ProgressCodec(e);
        JSONObject p=base();JSONObject tech=Engine.rows(e.trees.get(0),"techs").get(0);String key=Engine.id(tech);int max=tech.getInt("max_level");
        Engine.Building peak=e.buildings.stream().filter(b->{try{return b.levels().stream().anyMatch(l->l.optDouble("level")==30.1);}catch(Exception ex){return false;}}).findFirst().orElseThrow();
        String fate=String.valueOf(e.fates.get(0).getInt("group"));
        part(p,"technology").getJSONObject("levels").put(key,1);part(p,"buildings").getJSONObject("levels").put(peak.id(),30.1);part(p,"buildings").getJSONObject("targets").put(peak.id(),30.2);part(p,"achievements").getJSONObject("stages").put(fate,6);
        JSONObject canonical=codec.validateLibrary(p,false);
        JSONObject tm=part(canonical,"technology").getJSONObject("modifiers"),bm=part(canonical,"buildings").getJSONObject("modifiers");
        check(tm.length()==ProgressCodec.TECH_NUM.length+ProgressCodec.TECH_BOOL.length+1&&tm.getInt("researchQueue")==1&&!tm.getBoolean("squad4Active"),"Complete research fields");
        check(bm.length()==Engine.BUILD_LIMITS.size()+2&&!bm.getBoolean("monthlyPass"),"Complete building fields");
        check(canonical.similar(codec.validateLibrary(copy(canonical),false)),"Canonical roundtrip");
        check(codec.legacyImport("technology",new JSONObject().put(key,"99999tail")).getInt(key)==max,"Tech clamp");
        check(codec.legacyImport("technology",new JSONObject().put(key,-5)).getInt(key)==0,"Tech floor");
        check(codec.legacyImport("achievements",new JSONObject().put(fate,"9")).getInt(fate)==6,"Fate clamp");
        check(codec.legacyImport("buildings",new JSONObject().put(peak.id(),30.19)).getJSONObject("levels").getDouble(peak.id())==30.1,"Authored peak snap");
        for(String kind:new String[]{"technology","buildings","achievements"}){
            JSONObject exported=codec.legacyExport(kind,part(canonical,kind)),imported=codec.legacyImport(kind,exported);
            if(kind.equals("buildings"))check(imported.getJSONObject("levels").similar(part(canonical,kind).getJSONObject("levels"))&&imported.getJSONObject("targets").similar(part(canonical,kind).getJSONObject("targets")),"Building roundtrip");
            else check(imported.similar(exported),kind+" roundtrip");
        }
        check(codec.legacyImport("buildings",new JSONObject().put(peak.id(),30.1)).getJSONObject("targets").length()==0,"No obsolete targets");
        reject(()->codec.legacyImport("technology",new JSONObject().put("wrong",1)),"unknown legacy");
        reject(()->codec.validateLibrary(copy(p).put("schemaVersion",2),false),"schema");
        reject(()->codec.validateLibrary(copy(p).put("activeID","bad"),false),"UUID");
        JSONObject dup=copy(p);dup.getJSONArray("profiles").put(copy(dup.getJSONArray("profiles").getJSONObject(0)).put("id",dup.getString("activeID").toUpperCase()));reject(()->codec.validateLibrary(dup,false),"duplicate UUID");
        JSONObject bad=copy(p);part(bad,"technology").getJSONObject("levels").put(key,max+1);reject(()->codec.validateLibrary(bad,false),"out of range tech");
        JSONObject decimal=copy(p);part(decimal,"buildings").getJSONObject("levels").put(peak.id(),30.123);reject(()->codec.validateLibrary(decimal,false),"invalid decimals");
        JSONObject stage=copy(p);part(stage,"achievements").getJSONObject("stages").put(fate,7);reject(()->codec.validateLibrary(stage,false),"stage 7");
        JSONObject bool=copy(p);part(bool,"technology").getJSONObject("modifiers").put("lifetimePass","true");reject(()->codec.validateLibrary(bool,false),"wrong boolean type");
        JSONObject queue=copy(p);part(queue,"technology").getJSONObject("modifiers").put("researchQueue",3);reject(()->codec.validateLibrary(queue,false),"queue 3");check(part(codec.validateLibrary(queue,true),"technology").getJSONObject("modifiers").getInt("researchQueue")==1,"old queue migration");
        JSONObject limits=copy(p);part(limits,"buildings").getJSONObject("modifiers").put("builderClassPct",100);reject(()->codec.validateLibrary(limits,false),"invalid modifier");check(part(codec.validateLibrary(limits,true),"buildings").getJSONObject("modifiers").getDouble("builderClassPct")==5,"old modifier migration");
        System.out.println("PASS: "+count+" profile validation, migration and JSON interchange checks.");
    }
}
