package com.palmontools.app;

import org.json.*;
import java.util.*;
import java.math.BigDecimal;

/** Strict validation of the shared catalog structure before it reaches the calculators. */
public final class CatalogValidator {
    static void require(boolean ok,String context)throws JSONException{if(!ok)throw new JSONException("Invalid catalog: "+context);}
    static String str(JSONObject o,String k)throws JSONException{Object v=o.get(k);require(v instanceof String,k);return (String)v;}
    static String nonempty(JSONObject o,String k)throws JSONException{String v=str(o,k);require(!v.isEmpty(),k);return v;}
    static BigDecimal decimal(JSONObject o,String k)throws JSONException{Object v=o.get(k);require(v instanceof Number,k);try{return new BigDecimal(v.toString()).stripTrailingZeros();}catch(NumberFormatException e){throw new JSONException("Invalid number: "+k);}}
    static long integer(JSONObject o,String k)throws JSONException{try{return decimal(o,k).longValueExact();}catch(ArithmeticException e){throw new JSONException("Invalid integer: "+k);}}
    static void ints(JSONObject o,String...keys)throws JSONException{for(String k:keys)integer(o,k);}
    static void strings(JSONObject o,String...keys)throws JSONException{for(String k:keys)str(o,k);}
    static void array(JSONObject o,String k,boolean numbers)throws JSONException{JSONArray a=o.getJSONArray(k);for(int i=0;i<a.length();i++){if(numbers)integer(new JSONObject().put("v",a.get(i)),"v");else require(a.get(i) instanceof String,k);}}
    static void bool(JSONObject o,String k)throws JSONException{require(o.get(k) instanceof Boolean,k);}
    static <T> void unique(Set<T> s,T v,String k)throws JSONException{require(s.add(v),"duplicate "+k);}
    static void cost(JSONObject l)throws JSONException{require(integer(l,"power")>=0&&integer(l,"up_time_seconds")>=0,"negative power/time");JSONObject c=l.getJSONObject("cost");for(Iterator<String> it=c.keys();it.hasNext();){String k=it.next();require(!k.isEmpty()&&integer(c,k)>=0,"resource "+k);}}
    static void buff(JSONObject l,String k,int cols)throws JSONException{Object b=l.get(k);if(b instanceof JSONObject){require(((JSONObject)b).length()==0,k);return;}require(b instanceof JSONArray,k);JSONArray rows=(JSONArray)b;for(int i=0;i<rows.length();i++){JSONArray row=rows.getJSONArray(i);require(row.length()==cols,k);for(int j=0;j<cols;j++)integer(new JSONObject().put("v",row.get(j)),"v");}}
    static void prerequisites(JSONObject obj,String k,Map<String,Set<BigDecimal>> lookup,boolean tech)throws JSONException{
        for(JSONObject p:Engine.rows(obj,k)){String key=nonempty(p,"name_key");BigDecimal level=BigDecimal.valueOf(integer(p,"at_level")).stripTrailingZeros();require(lookup.containsKey(key)&&lookup.get(key).contains(level),"missing prerequisite "+key+" @ "+level);
            if(tech){ints(p,"tech_id","tree_type","tech_type");strings(p,"tree_label","display_name");}else{ints(p,"building_id","build_type");strings(p,"icon_sprite_path","display_name");}}
    }
    static void fateRequirement(JSONObject p,Map<String,Set<String>> lookup)throws JSONException{if(!p.has("requires_fate")||p.isNull("requires_fate"))return;JSONObject r=p.getJSONObject("requires_fate");String n=nonempty(r,"name");require(lookup.containsKey(n)&&lookup.get(n).contains(str(r,"stage")),"missing fate prerequisite "+n);}
    public static Engine validate(JSONObject tech,JSONObject buildings,JSONObject fates)throws JSONException{
        tech.getJSONObject("meta");buildings.getJSONObject("meta");fates.getJSONObject("meta");
        List<JSONObject> trees=Engine.rows(tech,"trees"),bs=Engine.rows(buildings,"buildings"),fs=Engine.rows(fates,"fates");require(!trees.isEmpty()&&!bs.isEmpty()&&!fs.isEmpty(),"empty catalog");
        Map<String,Set<BigDecimal>> tl=new HashMap<>(),bl=new HashMap<>();Map<String,Set<String>> fl=new HashMap<>();
        Set<Long> treeIndices=new HashSet<>(),levelIds=new HashSet<>(),btypes=new HashSet<>(),fgroups=new HashSet<>();Set<String> treeIds=new HashSet<>(),treeLabels=new HashSet<>();
        for(JSONObject tree:trees){
            unique(treeIndices,integer(tree,"index"),"tree index");unique(treeIds,nonempty(tree,"name_key"),"tree");unique(treeLabels,nonempty(tree,"label"),"tree label");strings(tree,"label","display_name","icon_sprite_path");ints(tree,"image_id","enter_type","open_day_after","total_levels");array(tree,"prerequisite_tech_progress",true);array(tree,"season_restriction",true);
            List<JSONObject> ts=Engine.rows(tree,"techs");require(ts.size()==integer(tree,"tech_count")&&!ts.isEmpty(),"tree count");
            for(JSONObject t:ts){String key=nonempty(t,"name_key");require(!tl.containsKey(key),"duplicate technology "+key);Set<BigDecimal> levels=new HashSet<>();tl.put(key,levels);
                strings(t,"display_name","icon_sprite_path");ints(t,"tech_type","icon_id","layers");
                List<JSONObject> ls=Engine.rows(t,"levels");require(!ls.isEmpty()&&integer(t,"max_level")==ls.size()-1,"technology max "+key);
                for(int i=0;i<ls.size();i++){JSONObject l=ls.get(i);require(integer(l,"level")==i,"technology sequence");levels.add(BigDecimal.valueOf(i).stripTrailingZeros());unique(levelIds,integer(l,"id"),"technology level id");ints(l,"next","buff_show");cost(l);array(l,"desc1_keys",false);array(l,"desc2_keys",false);buff(l,"tech_buff",2);buff(l,"queue_buff",3);}
            }
        }
        for(JSONObject b:bs){long type=integer(b,"build_type");String key=str(b,"name_key");if(key.isEmpty())key="build_type_"+type;unique(btypes,type,"building type");require(!bl.containsKey(key),"duplicate building "+key);Set<BigDecimal> levels=new HashSet<>();bl.put(key,levels);strings(b,"display_name","icon_sprite_path");BigDecimal prev=BigDecimal.ZERO;Set<String> labels=new HashSet<>();
            for(JSONObject l:Engine.rows(b,"levels")){BigDecimal n=decimal(l,"level");require(n.compareTo(prev)>0,"building sequence "+key);prev=n;levels.add(n);unique(labels,nonempty(l,"level_label"),"building level label");integer(l,"id");if(l.has("peak_level")&&!l.isNull("peak_level"))integer(l,"peak_level");cost(l);}
            require(!levels.isEmpty()&&prev.compareTo(BigDecimal.valueOf(integer(b,"max_level")))==0,"building max "+key);
        }
        String[] stages={"I","II","III","IV","V","VI"};
        for(JSONObject f:fs){unique(fgroups,integer(f,"group"),"fate group");String name=nonempty(f,"name");require(!fl.containsKey(name),"duplicate fate name");fl.put(name,new HashSet<>(Arrays.asList(stages)));ints(f,"rank","open_day","base_level");array(f,"season_day",true);bool(f,"hidden");for(JSONObject h:Engine.rows(f,"heroes")){ints(h,"id","evo");str(h,"name");}
            List<JSONObject> ls=Engine.rows(f,"levels");require(ls.size()==6,"fate stage count");
            for(int i=0;i<6;i++){JSONObject l=ls.get(i);require(stages[i].equals(str(l,"stage"))&&integer(l,"quality")==i+1&&integer(l,"power")>=0,"fate stage/power");for(JSONObject s:Engine.rows(l,"stats")){nonempty(s,"name");integer(s,"value");bool(s,"pct");}
                if(l.has("upgrade_cost")&&!l.isNull("upgrade_cost")){JSONObject c=l.getJSONObject("upgrade_cost");nonempty(c,"item");require(integer(c,"count")>=0,"fate cost");}}
        }
        for(JSONObject tree:trees){prerequisites(tree,"unlock_buildings_any_of",bl,false);for(JSONObject t:Engine.rows(tree,"techs"))for(JSONObject l:Engine.rows(t,"levels")){prerequisites(l,"prerequisite_techs",tl,true);prerequisites(l,"prerequisite_buildings",bl,false);}}
        for(JSONObject b:bs)for(JSONObject l:Engine.rows(b,"levels"))prerequisites(l,"prerequisite_buildings",bl,false);
        for(JSONObject f:fs){fateRequirement(f,fl);for(JSONObject l:Engine.rows(f,"levels"))fateRequirement(l,fl);}
        require(treeLabels.contains("Guild Duel")&&treeLabels.contains("Squad 4"),"missing calculator-specific tree");
        for(String k:new String[]{"tech_name_new_101200_12_title","tech_name_new_100400_4_title","tech_name_new_101900_19_title","tech_name_new_102600_26_title","tech_name_new_103300_33_title","new_tech_name_000015_name","tech_name_new_100900_9_title","tech_name_new_100100_1_title","tech_name_new_101600_16_title","tech_name_new_102300_23_title","tech_name_new_103000_30_title","new_tech_name_000014_name"})require(tl.containsKey(k)&&tl.get(k).size()==6,"calculator bonus node changed: "+k);
        Engine engine=new Engine(tech,buildings,fates);
        // Exercise totals too, so structurally valid but overflowing counts never activate.
        engine.technology(new JSONObject(),new JSONObject().put("squad4Active",true));JSONObject targets=new JSONObject();for(Engine.Building b:engine.buildings)targets.put(b.id(),b.max());engine.building(new JSONObject(),targets,new JSONObject(),new JSONObject());
        Map<String,Long> totals=new HashMap<>(),statMax=new HashMap<>(),statMin=new HashMap<>();long power=0;
        for(JSONObject f:engine.fates){long maxPower=0;Map<String,Long> max=new HashMap<>(),min=new HashMap<>();for(int i=0;i<=6;i++){Engine.FateResult r=engine.fate(f,new JSONObject().put(String.valueOf(f.getInt("group")),i));if(i==0)r.remaining().forEach((k,v)->Engine.merge(totals,k,v));maxPower=Math.max(maxPower,r.power());r.stats().forEach((k,v)->{max.merge(k,Math.max(0L,v),Math::max);min.merge(k,Math.min(0L,v),Math::min);});}power=Math.addExact(power,maxPower);max.forEach((k,v)->Engine.merge(statMax,k,v));min.forEach((k,v)->Engine.merge(statMin,k,v));}
        return engine;
    }
}
