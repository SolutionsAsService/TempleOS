//Gfx: the two drawing primitives the View3 module needs, with a Gx prefix so no game's own toolkit collides with them.
//gx_h is the visible height of the screen in pixels (472 for the 640x472 window games use).

I64 gx_h=472;

U0 GxLine(CDC *dc,I64 x1,I64 y1,I64 x2,I64 y2,I64 th=1)
{//A line of a given thickness.
  dc->thick=th;
  GrLine(dc,x1,y1,x2,y2);
  dc->thick=1;
}

U0 GxPoly(CDC *dc,I64 n,I64 *px,I64 *py)
{//A convex polygon, filled by scanline, in the colour already set on dc.
  I64 y,miny=py[0],maxy=py[0],i,j,x0,x1,y0,y1,xl,xr,x;
  for (i=1;i<n;i++) {
    if (py[i]<miny) miny=py[i];
    if (py[i]>maxy) maxy=py[i];
  }
  if (miny<-8) miny=-8;
  if (maxy>gx_h+8) maxy=gx_h+8;
  for (y=miny;y<=maxy;y++) {
    xl=100000;
    xr=-100000;
    for (i=0;i<n;i++) {
      j=i+1;
      if (j>=n) j=0;
      x0=px[i]; y0=py[i]; x1=px[j]; y1=py[j];
      if (y0==y1) {
	if (y==y0) {
	  xl=MinI64(xl,MinI64(x0,x1));
	  xr=MaxI64(xr,MaxI64(x0,x1));
	}
      } else if ((y>=y0 && y<=y1) || (y>=y1 && y<=y0)) {
	x=x0+(x1-x0)*(y-y0)/(y1-y0);
	if (x<xl) xl=x;
	if (x>xr) xr=x;
      }
    }
    if (xr>=xl)
      GrRect(dc,xl,y,xr-xl+1,1);
  }
}
