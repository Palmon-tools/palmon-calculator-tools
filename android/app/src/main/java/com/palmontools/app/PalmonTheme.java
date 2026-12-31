package com.palmontools.app;

import android.content.Context;
import android.content.res.Configuration;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.graphics.drawable.RippleDrawable;
import android.content.res.ColorStateList;
import android.view.View;

/** Same semantic colors as the accepted iOS Premium Design. */
final class PalmonTheme {
    final boolean dark;
    final int canvas,surface,inset,ink,muted,line,mint,amber,gold,blue,violet,success,dock,dockSelected;
    PalmonTheme(Context context,String preference){
        dark="dark".equals(preference)||("system".equals(preference)&&(context.getResources().getConfiguration().uiMode&Configuration.UI_MODE_NIGHT_MASK)==Configuration.UI_MODE_NIGHT_YES);
        canvas=color(0xF1F5F5,0x101E2A);surface=color(0xFFFFFF,0x192A36);inset=color(0xE8F0F0,0x263B48);dock=color(0xFAFCFC,0x2B4251);dockSelected=color(0xE0EEED,0x152B3D);
        ink=color(0x152D3E,0xF4F7F9);muted=color(0x52636D,0xA6B0BA);line=color(0xCFDBDD,0x3D5361);
        mint=color(0x007A70,0x94E1CC);amber=color(0x9B5900,0xFFC47B);gold=color(0x895D00,0xF5D17A);
        blue=color(0x286D94,0x91CEFF);violet=color(0x7450A3,0xD6B2FF);success=color(0x166534,0x86EFAC);
    }
    private int color(int light,int midnight){return 0xff000000|(dark?midnight:light);}
    static int alpha(int c,int a){return (c&0xffffff)|(a<<24);}
    int tool(String type){return "Buildings".equals(type)?amber:"Achievements".equals(type)?gold:mint;}
    static GradientDrawable shape(int color,float radius,int border,int stroke){
        GradientDrawable d=new GradientDrawable();d.setColor(color);d.setCornerRadius(radius);if(stroke>0)d.setStroke(stroke,border);return d;
    }
    static void click(View view,int fill,int accent,float radius,int stroke,Runnable action){
        view.setBackground(new RippleDrawable(ColorStateList.valueOf(alpha(accent,40)),shape(fill,radius,accent,stroke),null));
        view.setClickable(true);view.setFocusable(true);view.setOnClickListener(v->action.run());
    }
}
