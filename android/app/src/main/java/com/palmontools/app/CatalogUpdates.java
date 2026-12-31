package com.palmontools.app;

import org.json.*;
import java.io.*;
import java.net.*;
import javax.net.ssl.HttpsURLConnection;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.security.*;
import java.util.*;

/** Public, versioned data only. No account data or profile data crosses the network. */
public final class CatalogUpdates {
    static final String BASE="https://raw.githubusercontent.com/Palmon-tools/palmon-calculator-tools/";
    static final String MANIFEST="catalog_manifest.json";
    static final List<String> NAMES=Arrays.asList("techtrees_final.json","buildings_final.json","fates_final.json");
    static final int MAX_MANIFEST=16*1024,MAX_RELEASE=16*1024*1024,MAX_CACHE=34*1024*1024;
    public record Entry(String name,int bytes,String sha256){}
    public record Manifest(int release,String commit,List<Entry> files,byte[] raw){}
    public record Snapshot(Manifest manifest,Map<String,byte[]> files){
        public Engine validated()throws Exception{
            CatalogValidator.require(files.keySet().equals(new HashSet<>(NAMES)),"file set");
            Map<String,JSONObject> parsed=new HashMap<>();
            for(Entry entry:manifest.files){byte[] b=files.get(entry.name);verify(entry,b);parsed.put(entry.name,json(b));}
            return CatalogValidator.validate(parsed.get(NAMES.get(0)),parsed.get(NAMES.get(1)),parsed.get(NAMES.get(2)));
        }
    }
    public record State(Snapshot current,Snapshot previous,int highest){
        public State install(Snapshot candidate,boolean manual)throws IOException{
            if(candidate.manifest.release<=current.manifest.release||(!manual&&candidate.manifest.release<=highest))throw new IOException("Catalog release is not newer");
            return new State(candidate,current,Math.max(highest,candidate.manifest.release));
        }
        public State rollback()throws IOException{
            if(previous==null||previous.manifest.release>=current.manifest.release)throw new IOException("No previous catalog");
            return new State(previous,null,highest);
        }
    }
    public record Startup(State state,Engine engine,boolean recovered){}
    @FunctionalInterface public interface Source{byte[] get(String name,int limit)throws Exception;}
    @FunctionalInterface public interface Compatibility{void check(Engine e)throws Exception;}
    static JSONObject json(byte[] b)throws JSONException{return new JSONObject(new String(b,StandardCharsets.UTF_8));}
    static Manifest parse(byte[] raw)throws Exception{
        CatalogValidator.require(raw.length<=MAX_MANIFEST,"manifest size");JSONObject j=json(raw);long release=CatalogValidator.integer(j,"release");String commit=CatalogValidator.str(j,"sourceCommit");
        CatalogValidator.require(CatalogValidator.integer(j,"schema")==1&&release>0&&release<Integer.MAX_VALUE&&commit.matches("[0-9a-f]{40}"),"manifest schema/release/commit");
        List<Entry> files=new ArrayList<>();Set<String> seen=new HashSet<>();long total=0;
        for(JSONObject f:Engine.rows(j,"files")){String name=CatalogValidator.str(f,"name"),hash=CatalogValidator.str(f,"sha256");long n=CatalogValidator.integer(f,"bytes");CatalogValidator.require(NAMES.contains(name)&&seen.add(name)&&n>0&&n<=MAX_RELEASE&&hash.matches("[0-9a-f]{64}"),"manifest entry");total+=n;files.add(new Entry(name,(int)n,hash));}
        CatalogValidator.require(seen.size()==NAMES.size()&&total<=MAX_RELEASE,"manifest files/size");return new Manifest((int)release,commit,Collections.unmodifiableList(files),raw);
    }
    static String digest(byte[] raw)throws Exception{StringBuilder out=new StringBuilder();for(byte b:MessageDigest.getInstance("SHA-256").digest(raw))out.append(String.format(Locale.ROOT,"%02x",b&255));return out.toString();}
    static void verify(Entry f,byte[] data)throws Exception{if(data==null||data.length!=f.bytes||!digest(data).equals(f.sha256))throw new IOException("Catalog integrity check failed: "+f.name);}
    static byte[] read(InputStream is,int limit)throws IOException{return read(is,limit,Long.MAX_VALUE);}
    static byte[] read(InputStream is,int limit,long deadline)throws IOException{try(InputStream in=is;ByteArrayOutputStream out=new ByteArrayOutputStream()){byte[] b=new byte[8192];int n;while((n=in.read(b))!=-1){if(System.nanoTime()>deadline)throw new IOException("Catalog request timed out");if(out.size()+n>limit)throw new IOException("Catalog download exceeds permitted size");out.write(b,0,n);}return out.toByteArray();}}
    static Snapshot snapshot(Manifest m,Source source)throws Exception{Map<String,byte[]> files=new LinkedHashMap<>();for(Entry e:m.files){byte[] b=source.get(e.name,e.bytes);verify(e,b);files.put(e.name,b);}return new Snapshot(m,files);}
    public static Snapshot bundled(Source source)throws Exception{return snapshot(parse(source.get(MANIFEST,MAX_MANIFEST)),source);}
    public static Manifest remoteManifest()throws Exception{return parse(fetch("main/"+MANIFEST,MAX_MANIFEST));}
    public static Snapshot download(Manifest m)throws Exception{return snapshot(m,(name,limit)->fetch(m.commit+"/"+name,limit));}
    static byte[] fetch(String path,int limit)throws Exception{
        long deadline=System.nanoTime()+60_000_000_000L;URL url=new URL(BASE+path);HttpsURLConnection c=(HttpsURLConnection)url.openConnection();
        c.setInstanceFollowRedirects(false);c.setUseCaches(false);c.setConnectTimeout(15000);c.setReadTimeout(15000);c.setRequestMethod("GET");c.setRequestProperty("Accept","application/json");c.setRequestProperty("Accept-Encoding","identity");
        try{int status=c.getResponseCode();if(status!=200||!url.equals(c.getURL())||c.getContentLengthLong()>limit)throw new IOException("Invalid catalog response ("+status+")");return read(c.getInputStream(),limit,deadline);}finally{c.disconnect();}
    }
    // A single atomic file; length-prefixed snapshots permit previous-catalog recovery
    // even if the current snapshot fails its hash or schema check.
    public static final class Store {
        private final Path file;
        public Store(File dir){file=dir.toPath().resolve("catalog-updates-v1.bin");}
        static void writeBytes(DataOutputStream out,byte[] b)throws IOException{out.writeInt(b.length);out.write(b);}
        static byte[] readBytes(DataInputStream in,int max)throws IOException{int len=in.readInt();if(len<0||len>max)throw new IOException("Invalid cache length");byte[] b=new byte[len];in.readFully(b);return b;}
        static byte[] encode(Snapshot s)throws IOException{ByteArrayOutputStream buffer=new ByteArrayOutputStream();try(DataOutputStream o=new DataOutputStream(buffer)){writeBytes(o,s.manifest.raw);for(String n:NAMES)writeBytes(o,s.files.get(n));}return buffer.toByteArray();}
        static Snapshot decode(byte[] bytes)throws Exception{try(DataInputStream in=new DataInputStream(new ByteArrayInputStream(bytes))){Manifest m=parse(readBytes(in,MAX_MANIFEST));Map<String,byte[]> files=new HashMap<>();int total=0;for(String n:NAMES){byte[] b=readBytes(in,MAX_RELEASE);total+=b.length;if(total>MAX_RELEASE)throw new IOException("Oversized cache");files.put(n,b);}if(in.read()!=-1)throw new IOException("Invalid cache");return new Snapshot(m,files);}}
        static Snapshot decodeSafe(byte[] b){try{return decode(b);}catch(Exception e){return null;}}
        State read()throws Exception{
            if(!Files.exists(file))return null;if(Files.size(file)>MAX_CACHE)throw new IOException("Oversized cache");
            try(DataInputStream in=new DataInputStream(new BufferedInputStream(Files.newInputStream(file)))){
                if(in.readInt()!=0x50414c35)throw new IOException("Invalid cache schema");int highest=in.readInt();if(highest<1)throw new IOException("Invalid high water mark");
                Snapshot current=decodeSafe(readBytes(in,MAX_RELEASE+MAX_MANIFEST+32));byte[] old=readBytes(in,MAX_RELEASE+MAX_MANIFEST+32);if(in.read()!=-1)throw new IOException("Trailing cache data");Snapshot previous=old.length==0?null:decodeSafe(old);return new State(current,previous,highest);
            }
        }
        public void save(State state)throws Exception{
            Files.createDirectories(file.getParent());Path tmp=Files.createTempFile(file.getParent(),"catalog-",".tmp");
            try{try(FileOutputStream stream=new FileOutputStream(tmp.toFile());DataOutputStream out=new DataOutputStream(new BufferedOutputStream(stream))){
                out.writeInt(0x50414c35);out.writeInt(state.highest);writeBytes(out,encode(state.current));writeBytes(out,state.previous==null?new byte[0]:encode(state.previous));out.flush();stream.getFD().sync();
            }if(Files.size(tmp)>MAX_CACHE)throw new IOException("Oversized cache");Files.move(tmp,file,StandardCopyOption.ATOMIC_MOVE,StandardCopyOption.REPLACE_EXISTING);}
            finally{Files.deleteIfExists(tmp);}
        }
        public Startup startup(Snapshot bundled,Compatibility compatibility)throws Exception{
            State cached=null;boolean recovered=false;try{cached=read();}catch(Exception e){recovered=true;}
            int highest=bundled.manifest.release;
            if(cached!=null){highest=Math.max(highest,cached.highest);
                for(Snapshot s:new Snapshot[]{cached.current,cached.previous}){
                    if(s==null||s.manifest.release<bundled.manifest.release)continue;
                    try{Engine engine=s.validated();compatibility.check(engine);highest=Math.max(highest,s.manifest.release);Snapshot old=null;
                        if(s==cached.current&&cached.previous!=null&&cached.previous.manifest.release<s.manifest.release&&cached.previous.manifest.release>=bundled.manifest.release){try{cached.previous.validated();old=cached.previous;}catch(Exception ignored){recovered=true;}}
                        return new Startup(new State(s,old,highest),engine,recovered||s!=cached.current);
                    }catch(Exception ignored){recovered=true;}
                }
                recovered=true;
            }
            Engine e=bundled.validated();compatibility.check(e);return new Startup(new State(bundled,null,highest),e,recovered);
        }
    }
}
