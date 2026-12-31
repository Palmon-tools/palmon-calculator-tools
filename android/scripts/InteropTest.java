package com.palmontools.app;
import java.nio.file.*;
import org.json.*;
public class InteropTest {
    static JSONObject load(Path p)throws Exception{return new JSONObject(Files.readString(p));}
    static void equal(JSONObject a,JSONObject b,String label){if(!a.similar(b))throw new AssertionError(label+": "+a+" != "+b);}
    public static void main(String[] args)throws Exception{
        Path root=Path.of(args[0]),dir=Path.of(args[1]);
        Engine e=new Engine(load(root.resolve("techtrees_final.json")),load(root.resolve("buildings_final.json")),load(root.resolve("fates_final.json")));
        ProgressCodec c=new ProgressCodec(e);
        if(args.length>2 && args[2].equals("verify")){
            JSONObject a=c.validateLibrary(load(dir.resolve("android-backup.json")),false);
            equal(a,c.validateLibrary(load(dir.resolve("swift-backup.json")),false),"Swift re-encoded backup");
            System.out.println("PASS: Swift/Android full profile roundtrip.");
            return;
        }
        if(args.length>2 && args[2].equals("web")){
            for(String type:new String[]{"technology","buildings","achievements"}){
                equal(c.legacyImport(type,load(dir.resolve(type+"-android.json"))),c.legacyImport(type,load(dir.resolve(type+"-web.json"))),type+" website roundtrip");
            }
            System.out.println("PASS: 3 website-to-Android data roundtrips.");
            return;
        }
        JSONObject backup=CodecTest.base(),p=backup.getJSONArray("profiles").getJSONObject(0);
        JSONObject t=p.getJSONObject("technology"),b=p.getJSONObject("buildings"),f=p.getJSONObject("achievements");
        int i=0;
        for(JSONObject tree:e.trees)for(JSONObject node:Engine.rows(tree,"techs"))if(i++%7==0)t.getJSONObject("levels").put(Engine.id(node),Math.min(3,node.getInt("max_level")));
        for(Engine.Building slot:e.buildings){if(i++%3==0){b.getJSONObject("levels").put(slot.id(),slot.snap(30.1));b.getJSONObject("targets").put(slot.id(),slot.max());}}
        for(JSONObject fate:e.fates)f.getJSONObject("stages").put(""+fate.getInt("group"),i++%7);
        t.getJSONObject("modifiers").put("researchQueue",2).put("lifetimePass",true).put("fieldlabSpeedPct1",12.5);
        b.getJSONObject("modifiers").put("monthlyPass",true).put("builderClassPct",2);
        JSONObject p2=CodecTest.base().getJSONArray("profiles").getJSONObject(0).put("id","9f4f6e45-3d25-405e-abf6-2a68354a5d05").put("name","MewLuy – 한국어 ไทย");
        backup.getJSONArray("profiles").put(p2);backup=c.validateLibrary(backup,false);
        Files.writeString(dir.resolve("android-backup.json"),backup.toString(2));
        for(String type:new String[]{"technology","buildings","achievements"})Files.writeString(dir.resolve(type+"-android.json"),c.legacyExport(type,backup.getJSONArray("profiles").getJSONObject(0).getJSONObject(type)).toString(2));
        System.out.println("PASS: mixed-level, targets, modifiers and multilingual two-profile interchange fixture created.");
    }
}
