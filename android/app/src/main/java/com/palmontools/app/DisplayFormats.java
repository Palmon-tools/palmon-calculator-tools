package com.palmontools.app;

import java.math.BigDecimal;
import java.text.NumberFormat;
import java.util.Locale;

/** Display-only helpers. Keep original calculator resource amounts and elapsed seconds unchanged. */
final class DisplayFormats {
    private DisplayFormats() {}
    static String amount(long value, Locale region) {
        NumberFormat format = NumberFormat.getNumberInstance(region);
        format.setMaximumFractionDigits(2);
        if (value >= 1_000_000_000L) return format.format(BigDecimal.valueOf(value,9))+" B";
        if (value >= 1_000_000L) return format.format(BigDecimal.valueOf(value,6))+" M";
        return format.format(value);
    }
    static String compactTime(double seconds) {
        if (!Double.isFinite(seconds)||seconds<0||seconds>=(double)Long.MAX_VALUE) return "—";
        long s=(long)seconds,d=s/86400,h=s%86400/3600,m=s%3600/60;
        StringBuilder out=new StringBuilder();
        if(d>0) out.append(d).append("d");
        if(h>0) append(out,h+"h");
        if(d==0&&m>0) append(out,m+"m");
        if(out.length()==0) out.append(Math.round(seconds)).append("s");
        return out.toString();
    }
    static String exactTime(double seconds, Locale region) {
        if (!Double.isFinite(seconds)||seconds<0||seconds>=(double)Long.MAX_VALUE) return "—";
        long s=(long)seconds,d=s/86400,h=s%86400/3600,m=s%3600/60;
        StringBuilder out=new StringBuilder();
        if(d>0) append(out,d+"d");
        if(d>0||h>0) append(out,h+"h");
        if(d>0||h>0||m>0) append(out,m+"m");
        NumberFormat f=NumberFormat.getNumberInstance(region);f.setMaximumFractionDigits(6);
        append(out,f.format(s%60+(seconds-s))+"s");return out.toString();
    }
    private static void append(StringBuilder out,String value){if(out.length()>0)out.append(' ');out.append(value);}
    static String language(Locale locale) {
        String lang=locale.getLanguage();
        if(lang.equals("zh")) return locale.getScript().equals("Hant")||("HK".equals(locale.getCountry())||"TW".equals(locale.getCountry())||"MO".equals(locale.getCountry()))?"zh-Hant":"zh-Hans";
        return java.util.Arrays.asList("de","en","ja","ko","th").contains(lang)?lang:"en";
    }
}
