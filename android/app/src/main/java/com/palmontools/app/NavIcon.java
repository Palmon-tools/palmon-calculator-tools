package com.palmontools.app;

import android.content.Context;
import android.graphics.*;
import android.view.View;

/** Small original line icons drawn with native Canvas. */
final class NavIcon extends View {
    private final String kind;private final int color;
    private final Paint p=new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Path path=new Path();
    NavIcon(Context context){this(context,"more",Color.WHITE);}
    NavIcon(Context context,String kind,int color){super(context);this.kind=kind;this.color=color;setImportantForAccessibility(IMPORTANT_FOR_ACCESSIBILITY_NO);}
    @Override protected void onDraw(Canvas c){
        super.onDraw(c);float scale=Math.min(getWidth(),getHeight())/24f;c.save();c.translate((getWidth()-24*scale)/2,(getHeight()-24*scale)/2);c.scale(scale,scale);
        p.setColor(color);p.setStrokeWidth(1.7f);p.setStrokeCap(Paint.Cap.ROUND);p.setStrokeJoin(Paint.Join.ROUND);p.setStyle(Paint.Style.STROKE);
        path.rewind();
        switch(kind){
            case "back":path.moveTo(15,4);path.lineTo(7,12);path.lineTo(15,20);c.drawPath(path,p);break;
            case "chevron":path.moveTo(9,5);path.lineTo(16,12);path.lineTo(9,19);c.drawPath(path,p);break;
            case "more":c.drawCircle(12,12,10,p);p.setStyle(Paint.Style.FILL);for(int i=7;i<=17;i+=5)c.drawCircle(i,12,1.3f,p);break;
            case "search":c.drawCircle(10,10,6,p);c.drawLine(14.5f,14.5f,20,20,p);break;
            case "check":c.drawCircle(12,12,10,p);path.moveTo(7,12);path.lineTo(11,16);path.lineTo(17,8);c.drawPath(path,p);break;
            case "info":c.drawCircle(12,12,10,p);p.setStyle(Paint.Style.FILL);c.drawCircle(12,7,1.3f,p);p.setStyle(Paint.Style.STROKE);c.drawLine(12,11,12,17,p);break;
            case "sliders":for(int i=5;i<=19;i+=7)c.drawLine(3,i,21,i,p);p.setStyle(Paint.Style.FILL);c.drawCircle(8,5,2.4f,p);c.drawCircle(16,12,2.4f,p);c.drawCircle(10,19,2.4f,p);break;
            case "export":case "import":c.drawRoundRect(4,8,20,21,3,3,p);c.drawLine(12,3,12,14,p);path.moveTo(8,kind.equals("export")?7:10);path.lineTo(12,kind.equals("export")?3:14);path.lineTo(16,kind.equals("export")?7:10);c.drawPath(path,p);break;
            case "leaf":p.setStyle(Paint.Style.FILL);path.moveTo(3,3);path.cubicTo(6,7,17,1,20,12);path.cubicTo(23,21,7,23,4,13);path.cubicTo(3,10,2,6,3,3);c.drawPath(path,p);p.setStyle(Paint.Style.STROKE);c.drawLine(16,15,23,22,p);break;
            case "Home":path.moveTo(3,10);path.lineTo(12,3);path.lineTo(21,10);path.moveTo(5,9);path.lineTo(5,21);path.lineTo(10,21);path.lineTo(10,15);path.lineTo(14,15);path.lineTo(14,21);path.lineTo(19,21);path.lineTo(19,9);c.drawPath(path,p);break;
            case "Tools":for(int y=3;y<=13;y+=10)for(int x=3;x<=13;x+=10)c.drawRoundRect(x,y,x+8,y+8,2,2,p);break;
            case "Profiles":c.drawCircle(12,8,4,p);c.drawRoundRect(4,14,20,22,4,4,p);break;
            case "Settings":
                c.drawCircle(12,12,4,p);c.drawCircle(12,12,8,p);
                for(int i=0;i<8;i++){double a=i*Math.PI/4;c.drawLine((float)(12+8*Math.cos(a)),(float)(12+8*Math.sin(a)),(float)(12+11*Math.cos(a)),(float)(12+11*Math.sin(a)),p);}break;
            case "Technology":path.moveTo(9,3);path.lineTo(15,3);path.moveTo(10,3);path.lineTo(10,9);path.lineTo(4,19);path.quadTo(3,21,6,21);path.lineTo(18,21);path.quadTo(21,21,20,19);path.lineTo(14,9);path.lineTo(14,3);path.moveTo(7,15);path.lineTo(17,15);c.drawPath(path,p);break;
            case "Buildings":c.drawRect(3,8,12,21,p);c.drawRect(12,3,21,21,p);for(int y=11;y<=18;y+=4){c.drawLine(6,y,9,y,p);}for(int y=7;y<=18;y+=4)c.drawLine(15,y,18,y,p);break;
            case "Achievements":c.drawRoundRect(7,3,17,14,4,4,p);c.drawArc(2,5,12,13,90,180,false,p);c.drawArc(12,5,22,13,-90,180,false,p);c.drawLine(12,14,12,20,p);c.drawLine(7,21,17,21,p);break;
            default:c.drawCircle(12,12,7,p);c.drawLine(12,7,12,17,p);c.drawLine(7,12,17,12,p);
        }
        c.restore();
    }
}
