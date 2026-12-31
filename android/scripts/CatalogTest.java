package com.palmontools.app;
import java.io.*;
import java.nio.file.*;
import java.util.*;
import org.json.*;

public class CatalogTest {
    static int checks=0;
    interface Action{void run()throws Exception;}
    static void pass(boolean ok,String label){if(!ok)throw new AssertionError(label);checks++;}
    static void reject(Action a,String label)throws Exception{boolean failed=false;try{a.run();}catch(Exception e){failed=true;}pass(failed,label);}
    static CatalogUpdates.Manifest release(CatalogUpdates.Snapshot base,int release)throws Exception{
        JSONObject j=CatalogUpdates.json(base.manifest().raw());j.put("release",release);return CatalogUpdates.parse(j.toString().getBytes(java.nio.charset.StandardCharsets.UTF_8));
    }
    static CatalogUpdates.Snapshot changed(CatalogUpdates.Snapshot base,int release,String key,JSONObject value)throws Exception{
        Map<String,byte[]> f=new HashMap<>(base.files());f.put(key,value.toString().getBytes(java.nio.charset.StandardCharsets.UTF_8));
        JSONObject j=CatalogUpdates.json(base.manifest().raw()).put("release",release);
        for(JSONObject entry:Engine.rows(j,"files")){byte[] b=f.get(entry.getString("name"));entry.put("bytes",b.length).put("sha256",CatalogUpdates.digest(b));}
        return new CatalogUpdates.Snapshot(CatalogUpdates.parse(j.toString().getBytes(java.nio.charset.StandardCharsets.UTF_8)),f);
    }
    static JSONObject firstTech(JSONObject d)throws Exception{return d.getJSONArray("trees").getJSONObject(0).getJSONArray("techs").getJSONObject(0);}
    static JSONObject unrelatedTech(JSONObject d)throws Exception{return d.getJSONArray("trees").getJSONObject(0).getJSONArray("techs").getJSONObject(1);}
    static JSONObject firstLevel(JSONObject d)throws Exception{return firstTech(d).getJSONArray("levels").getJSONObject(0);}
    public static void main(String[] args)throws Exception{
        Path root=Path.of(args[0]);CatalogUpdates.Snapshot bundled=CatalogUpdates.bundled((n,l)->CatalogUpdates.read(Files.newInputStream(root.resolve(n)),l));
        Engine baseline=bundled.validated();pass(baseline.trees.size()==19&&baseline.buildings.size()==65&&baseline.fates.size()==36,"canonical validation");
        int v=bundled.manifest().release();CatalogUpdates.Snapshot future=new CatalogUpdates.Snapshot(release(bundled,v+1),bundled.files());
        CatalogUpdates.State initial=new CatalogUpdates.State(bundled,null,v),installed=initial.install(future,false);
        pass(installed.current().manifest().release()==v+1&&installed.previous()==bundled,"install");
        reject(()->initial.install(bundled,true),"same release");
        CatalogUpdates.State rolled=installed.rollback();pass(rolled.current()==bundled&&rolled.highest()==v+1&&rolled.previous()==null,"rollback");
        reject(()->rolled.install(future,false),"no automatic reinstall");pass(rolled.install(future,true).current()==future,"manual retry");
        reject(()->initial.rollback(),"no previous");
        JSONObject manifest=CatalogUpdates.json(bundled.manifest().raw());
        reject(()->CatalogUpdates.parse(new byte[CatalogUpdates.MAX_MANIFEST+1]),"manifest size");
        reject(()->CatalogUpdates.parse(new JSONObject(manifest.toString()).put("schema",2).toString().getBytes()),"manifest schema");
        reject(()->CatalogUpdates.parse(new JSONObject(manifest.toString()).put("release",0).toString().getBytes()),"manifest release");
        reject(()->CatalogUpdates.parse(new JSONObject(manifest.toString()).put("sourceCommit","../main").toString().getBytes()),"immutable commit");
        JSONObject badName=new JSONObject(manifest.toString());badName.getJSONArray("files").getJSONObject(0).put("name","../profile.json");reject(()->CatalogUpdates.parse(badName.toString().getBytes()),"path traversal");
        JSONObject dup=new JSONObject(manifest.toString());dup.getJSONArray("files").getJSONObject(1).put("name",dup.getJSONArray("files").getJSONObject(0).getString("name"));reject(()->CatalogUpdates.parse(dup.toString().getBytes()),"duplicate filename");
        JSONObject oversized=new JSONObject(manifest.toString());oversized.getJSONArray("files").getJSONObject(0).put("bytes",CatalogUpdates.MAX_RELEASE);reject(()->CatalogUpdates.parse(oversized.toString().getBytes()),"total size");
        reject(()->CatalogUpdates.read(new ByteArrayInputStream(new byte[1025]),1024),"stream limit");
        reject(()->CatalogUpdates.snapshot(future.manifest(),(n,l)->new byte[l-1]),"partial download");
        Map<String,byte[]> bad=new HashMap<>(future.files());byte[] tampered=bad.get(CatalogUpdates.NAMES.get(0)).clone();tampered[50]^=1;bad.put(CatalogUpdates.NAMES.get(0),tampered);CatalogUpdates.Snapshot corrupt=new CatalogUpdates.Snapshot(future.manifest(),bad);reject(()->corrupt.validated(),"same size wrong hash");
        String t=CatalogUpdates.NAMES.get(0),b=CatalogUpdates.NAMES.get(1),f=CatalogUpdates.NAMES.get(2);
        JSONObject negative=CatalogUpdates.json(bundled.files().get(t));firstLevel(negative).put("up_time_seconds",-1);reject(()->changed(bundled,v+1,t,negative).validated(),"negative time even valid hash");
        JSONObject sequence=CatalogUpdates.json(bundled.files().get(t));firstLevel(sequence).put("level",1);reject(()->changed(bundled,v+1,t,sequence).validated(),"tech sequence");
        JSONObject prereq=CatalogUpdates.json(bundled.files().get(t));firstLevel(prereq).getJSONArray("prerequisite_techs").getJSONObject(0).put("name_key","missing");reject(()->changed(bundled,v+1,t,prereq).validated(),"unknown prerequisite");
        JSONObject buff=CatalogUpdates.json(bundled.files().get(t));firstLevel(buff).put("tech_buff",new JSONArray().put(new JSONArray().put(1)));reject(()->changed(bundled,v+1,t,buff).validated(),"buff layout");
        JSONObject building=CatalogUpdates.json(bundled.files().get(b));building.getJSONArray("buildings").getJSONObject(0).getJSONArray("levels").getJSONObject(1).put("level",1);reject(()->changed(bundled,v+1,b,building).validated(),"building sequence");
        JSONObject fate=CatalogUpdates.json(bundled.files().get(f));fate.getJSONArray("fates").getJSONObject(0).getJSONArray("levels").getJSONObject(0).put("stage","VI");reject(()->changed(bundled,v+1,f,fate).validated(),"fate sequence");
        Path dir=Files.createTempDirectory("palmon-catalog-test");
        try{
            CatalogUpdates.Store store=new CatalogUpdates.Store(dir.toFile());pass(store.startup(bundled,e->{}).state().current().manifest().release()==v,"fresh offline");
            store.save(installed);CatalogUpdates.Startup start=store.startup(bundled,e->{});pass(start.state().current().manifest().release()==v+1&&!start.recovered(),"persist and restart");
            store.save(installed);CatalogUpdates.Startup fallback=store.startup(bundled,e->{});pass(fallback.state().previous().manifest().release()==v,"previous preserved");
            store.save(new CatalogUpdates.State(corrupt,bundled,v+1));CatalogUpdates.Startup recovered=store.startup(bundled,e->{});pass(recovered.recovered()&&recovered.state().current().manifest().release()==v&&recovered.state().highest()==v+1,"corrupt current falls back, retain high water");
            store.save(new CatalogUpdates.State(future,corrupt,v+1));CatalogUpdates.Startup clean=store.startup(bundled,e->{});pass(clean.state().previous()==null&&clean.state().current().manifest().release()==v+1,"invalid rollback removed");
            store.save(installed);int[] attempts={0};CatalogUpdates.Startup incompatible=store.startup(bundled,e->{if(attempts[0]++==0)throw new IOException("incompatible progress");});pass(incompatible.recovered()&&incompatible.state().current().manifest().release()==v,"profile compatibility fallback");
            store.save(rolled);pass(store.startup(bundled,e->{}).state().highest()==v+1,"high water persisted after rollback");
            Files.write(dir.resolve("catalog-updates-v1.bin"),new byte[]{1,2,3});pass(store.startup(bundled,e->{}).recovered(),"truncated cache uses bundled");
            reject(()->store.startup(bundled,e->{throw new IOException("bad saved profile");}),"incompatible even with bundled must not erase profile");
        }finally{try(var files=Files.list(dir)){for(Path p:files.toList())Files.deleteIfExists(p);}Files.deleteIfExists(dir);}
        // A real profile with a valid level must fail compatibility if that stable key disappears.
        JSONObject p=CodecTest.base();String key=Engine.id(Engine.rows(baseline.trees.get(0),"techs").get(1));CodecTest.part(p,"technology").getJSONObject("levels").put(key,1);new ProgressCodec(baseline).validateLibrary(p,false);
        JSONObject renamed=CatalogUpdates.json(bundled.files().get(t));for(JSONObject tree:Engine.rows(renamed,"trees"))for(JSONObject node:Engine.rows(tree,"techs"))for(JSONObject l:Engine.rows(node,"levels"))for(JSONObject req:Engine.rows(l,"prerequisite_techs"))if(req.getString("name_key").equals(key))req.put("name_key",key+"_new");unrelatedTech(renamed).put("name_key",key+"_new");Engine newer=changed(bundled,v+1,t,renamed).validated();reject(()->new ProgressCodec(newer).validateLibrary(p,false),"actual saved profile incompatible");
        System.out.println("PASS: "+checks+" catalog integrity, lifecycle, compatibility and recovery checks.");
    }
}
