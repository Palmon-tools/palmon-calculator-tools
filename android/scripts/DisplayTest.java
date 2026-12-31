package com.palmontools.app;
import java.util.Locale;
public class DisplayTest {
    private static int count;
    static void same(String actual,String expected){if(!actual.equals(expected))throw new AssertionError(actual+" != "+expected);count++;}
    public static void main(String[] args){
        for(Locale l:new Locale[]{Locale.US,Locale.GERMANY,Locale.JAPAN,Locale.KOREA,Locale.SIMPLIFIED_CHINESE,Locale.TRADITIONAL_CHINESE,Locale.forLanguageTag("th-TH")}){
            String decimal=l.equals(Locale.GERMANY)?",":".";
            same(DisplayFormats.amount(1_234_000_000L,l),"1"+decimal+"23 B");
            same(DisplayFormats.amount(1_250_000L,l),"1"+decimal+"25 M");
            same(DisplayFormats.amount(1_000_000L,l),"1 M");
            same(DisplayFormats.amount(999_999L,l),l.equals(Locale.GERMANY)?"999.999":"999,999");
            same(DisplayFormats.exactTime(3661.125,l),"1h 1m 1"+decimal+"125s");
        }
        double[] seconds={0,0.5,59.9,60,3599,3600,3660,86400,86460,90000,172801,-1,Double.NaN,Double.POSITIVE_INFINITY,(double)Long.MAX_VALUE};
        String[] result={"0s","1s","60s","1m","59m","1h","1h 1m","1d","1d","1d 1h","2d","—","—","—","—"};
        for(int i=0;i<seconds.length;i++)same(DisplayFormats.compactTime(seconds[i]),result[i]);
        same(DisplayFormats.exactTime(86400,Locale.US),"1d 0h 0m 0s");
        same(DisplayFormats.exactTime(0,Locale.US),"0s");
        for(String tag:new String[]{"en-US","de-DE","ja-JP","ko-KR","th-TH","zh-CN","zh-Hant","zh-TW","zh-HK","zh-MO","fr-FR"}){
            String expected=tag.startsWith("zh")?(tag.equals("zh-CN")?"zh-Hans":"zh-Hant"):tag.equals("fr-FR")?"en":tag.substring(0,2);
            same(DisplayFormats.language(Locale.forLanguageTag(tag)),expected);
        }
        System.out.println("PASS: "+count+" display-format and locale-selection checks.");
    }
}
