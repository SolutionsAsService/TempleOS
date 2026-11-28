//View3: a small software 3D view for HolyC games on TempleOS (lifted from The Last Frequency's first-person tower).
//World: x east, y up, z north, metres; angles in degrees clockwise from north.  One camera (position, yaw, pitch), an eye height, a focal length
//in pixels.  Everything is drawn with the painter's algorithm from convex polygons that are clipped at the near plane; the game sorts its own
//objects far to near.  Cel-shaded by convention: flat fills, a dark edge line (v3_edge, thickness v3_th), a flat cast shadow under grounded boxes.
//Verified in TempleOS V5.03 by The Last Frequency's suite (Tests/TFpv: every floor's targets are found by projecting the same boxes that are drawn).
//Depends on Gfx.HC (GxPoly, GxLine).  Prefix V3 / v3_ everywhere, so it cannot collide with a game.

#define V3_F	330.0	//focal length in pixels (about a 90 degree view across 640 pixels)
#define V3_MIDX	320	//screen centre
#define V3_MIDY	250
#define V3_NEAR	0.15	//near plane, metres
#define V3_EYE	1.6	//eye height, metres

F64 v3_x=0,v3_z=0,v3_yaw=0,v3_pit=0,v3_cosy=1,v3_siny=0,v3_cosp=1,v3_sinp=0;
F64 v3_ox,v3_oy,v3_oz;			//the last point sent through V3Cam, in camera space
F64 v3_px[12],v3_py[12],v3_pz[12];	//the polygon scratch: world coordinates of the polygon V3Poly draws
I64 v3_edge=-1,v3_th=1;			//edge colour (-1: none) and its thickness
I64 v3_ink=0;				//the colour of shadows and outlines drawn by V3Box and V3Prism
F64 v3_lampx=0,v3_lampz=0;		//where the light is, for cast shadows
I64 v3_npoly=0,v3_nline=0;		//polygons and lines drawn since the game last zeroed these: the edge budget a frame spends

F64 V3Min(F64 a,F64 b)
{
  if (a<b) return a;
  return b;
}

F64 V3Max(F64 a,F64 b)
{
  if (a>b) return a;
  return b;
}

F64 V3Deg(F64 rad)
{
  return rad*180.0/pi;
}

F64 V3Rad(F64 deg)
{
  return deg*pi/180.0;
}

U0 V3Set()
{
  v3_cosy=Cos(v3_yaw);
  v3_siny=Sin(v3_yaw);
  v3_cosp=Cos(v3_pit);
  v3_sinp=Sin(v3_pit);
}

U0 V3Cam(F64 x,F64 y,F64 z)
{//World to camera space (x right, y up, z forward).
  F64 dx=x-v3_x,dy=y-V3_EYE,dz=z-v3_z,rz;
  v3_ox=dx*v3_cosy-dz*v3_siny;
  rz=dx*v3_siny+dz*v3_cosy;
  v3_oy=dy*v3_cosp-rz*v3_sinp;
  v3_oz=dy*v3_sinp+rz*v3_cosp;
}

U0 V3Poly(CDC *dc,I64 n,I64 col)
{//A convex polygon given in world coordinates (v3_px..), clipped at the near plane, projected and filled.
  F64 qx[12],qy[12],qz[12],ox[16],oy[16],oz[16],t;
  I64 i,j,m=0,px[16],py[16],any=0;
  Bool ain,bin;
  for (i=0;i<n;i++) {
    V3Cam(v3_px[i],v3_py[i],v3_pz[i]);
    qx[i]=v3_ox;
    qy[i]=v3_oy;
    qz[i]=v3_oz;
    if (v3_oz>V3_NEAR) any++;
  }
  if (!any) return;
  for (i=0;i<n;i++) {
    j=(i+1)%n;
    ain=qz[i]>=V3_NEAR;
    bin=qz[j]>=V3_NEAR;
    if (ain) { ox[m]=qx[i]; oy[m]=qy[i]; oz[m]=qz[i]; m++; }
    if (ain!=bin) {
      t=(V3_NEAR-qz[i])/(qz[j]-qz[i]);
      ox[m]=qx[i]+(qx[j]-qx[i])*t;
      oy[m]=qy[i]+(qy[j]-qy[i])*t;
      oz[m]=V3_NEAR;
      m++;
    }
  }
  if (m<3) return;
  for (i=0;i<m;i++) {
    px[i]=V3_MIDX+ToI64(ox[i]*V3_F/oz[i]);
    py[i]=V3_MIDY-ToI64(oy[i]*V3_F/oz[i]);
  }
  dc->color=col;
  v3_npoly++;
  GxPoly(dc,m,px,py);
  if (v3_edge>=0) {
    dc->color=v3_edge;
    for (i=0;i<m;i++) {
      j=(i+1)%m;
      v3_nline++;
      GxLine(dc,px[i],py[i],px[j],py[j],v3_th);
    }
  }
}

U0 V3Line(CDC *dc,I64 col,F64 x1,F64 y1,F64 z1,F64 x2,F64 y2,F64 z2)
{
  F64 ax,ay,az,bx,by,bz,t;
  V3Cam(x1,y1,z1); ax=v3_ox; ay=v3_oy; az=v3_oz;
  V3Cam(x2,y2,z2); bx=v3_ox; by=v3_oy; bz=v3_oz;
  if (az<V3_NEAR && bz<V3_NEAR) return;
  if (az<V3_NEAR) { t=(V3_NEAR-az)/(bz-az); ax=ax+(bx-ax)*t; ay=ay+(by-ay)*t; az=V3_NEAR; }
  if (bz<V3_NEAR) { t=(V3_NEAR-bz)/(az-bz); bx=bx+(ax-bx)*t; by=by+(ay-by)*t; bz=V3_NEAR; }
  dc->color=col;
  v3_nline++;
  GxLine(dc,V3_MIDX+ToI64(ax*V3_F/az),V3_MIDY-ToI64(ay*V3_F/az),V3_MIDX+ToI64(bx*V3_F/bz),V3_MIDY-ToI64(by*V3_F/bz),1);
}

//--- boxes ---------------------------------------------------------------------------------------------------------------

U0 V3Wall(CDC *dc,I64 col,F64 x0,F64 z0,F64 x1,F64 z1,F64 ya,F64 yb)
{//A vertical quad between two floor points, from height ya to yb.
  v3_px[0]=x0; v3_py[0]=ya; v3_pz[0]=z0;
  v3_px[1]=x1; v3_py[1]=ya; v3_pz[1]=z1;
  v3_px[2]=x1; v3_py[2]=yb; v3_pz[2]=z1;
  v3_px[3]=x0; v3_py[3]=yb; v3_pz[3]=z0;
  V3Poly(dc,4,col);
}

Bool V3Facing(F64 mx,F64 mz,F64 nx,F64 nz)
{//Does the face at (mx,mz) with horizontal outward normal (nx,nz) look at the camera?
  return (v3_x-mx)*nx+(v3_z-mz)*nz>0.0;
}

U0 V3Box(CDC *dc,F64 bx,F64 bz,F64 rot,F64 w,F64 d,F64 y0,F64 h,I64 c0,I64 c1,I64 c2)
{//A box standing on y0, centred on (bx,bz), turned by rot (radians); local +z is its front.  Top c0, front c1, sides c2.
  F64 ux=Cos(rot),uz=-Sin(rot),fx=Sin(rot),fz=Cos(rot),hw=w/2,hd=d/2,y1=y0+h,ax[4],az[4];
  I64 k;
  ax[0]=bx-ux*hw-fx*hd; az[0]=bz-uz*hw-fz*hd;
  ax[1]=bx+ux*hw-fx*hd; az[1]=bz+uz*hw-fz*hd;
  ax[2]=bx+ux*hw+fx*hd; az[2]=bz+uz*hw+fz*hd;
  ax[3]=bx-ux*hw+fx*hd; az[3]=bz-uz*hw+fz*hd;
  v3_th=2;
  if (y0<0.05 && h>0.06) {	//a cast shadow: the footprint swept away from the lamp, one flat dark shape
    F64 dx=bx-v3_lampx,dz=bz-v3_lampz,l=Sqrt(dx*dx+dz*dz)+0.001,len=V3Min(h,2.0)*0.3,sx=dx/l*len,sz=dz/l*len;
    v3_edge=-1;
    for (k=0;k<4;k++) {
      v3_px[0]=ax[k]; v3_pz[0]=az[k]; v3_px[1]=ax[(k+1)%4]; v3_pz[1]=az[(k+1)%4];
      v3_px[2]=ax[(k+1)%4]+sx; v3_pz[2]=az[(k+1)%4]+sz; v3_px[3]=ax[k]+sx; v3_pz[3]=az[k]+sz;
      v3_py[0]=v3_py[1]=v3_py[2]=v3_py[3]=0.006;
      V3Poly(dc,4,v3_ink);
    }
    for (k=0;k<4;k++) { v3_px[k]=ax[k]+sx; v3_pz[k]=az[k]+sz; v3_py[k]=0.006; }
    V3Poly(dc,4,v3_ink);
  }
  v3_edge=v3_ink;
  if (V3Facing((ax[0]+ax[1])/2,(az[0]+az[1])/2,-fx,-fz)) V3Wall(dc,c2,ax[0],az[0],ax[1],az[1],y0,y1);
  if (V3Facing((ax[1]+ax[2])/2,(az[1]+az[2])/2,ux,uz)) V3Wall(dc,c2,ax[1],az[1],ax[2],az[2],y0,y1);
  if (V3Facing((ax[0]+ax[3])/2,(az[0]+az[3])/2,-ux,-uz)) V3Wall(dc,c2,ax[0],az[0],ax[3],az[3],y0,y1);
  if (V3Facing((ax[2]+ax[3])/2,(az[2]+az[3])/2,fx,fz)) V3Wall(dc,c1,ax[3],az[3],ax[2],az[2],y0,y1);
  if (V3_EYE>y1) {
    for (k=0;k<4;k++) { v3_px[k]=ax[k]; v3_py[k]=y1; v3_pz[k]=az[k]; }
    V3Poly(dc,4,c0);
  }
  v3_edge=-1;
  v3_th=1;
}

U0 V3Prism(CDC *dc,F64 bx,F64 bz,F64 r,F64 y0,F64 h,I64 c0,I64 c1,I64 c2,Bool bands)
{//An eight-sided column (a lens, a pedestal): the facets that face the camera, optionally in bands of two colours.
  I64 j,k,k2;
  F64 a0,a1,x0,z0,x1,z1,mx,mz,nb=6.0,ya,yb;
  v3_edge=v3_ink;
  for (j=0;j<8;j++) {
    a0=V3Rad(j*45.0+22.5); a1=V3Rad(j*45.0+67.5);
    x0=bx+r*Sin(a0); z0=bz+r*Cos(a0); x1=bx+r*Sin(a1); z1=bz+r*Cos(a1);
    mx=(x0+x1)/2; mz=(z0+z1)/2;
    if (V3Facing(mx,mz,Sin(V3Rad(j*45.0+45.0)),Cos(V3Rad(j*45.0+45.0)))) {
      if (bands) {
	for (k=0;k<6;k++) {
	  ya=y0+h*k/nb; yb=y0+h*(k+1)/nb;
	  k2=c1;
	  if (k%2==1) k2=c2;
	  V3Wall(dc,k2,x0,z0,x1,z1,ya,yb);
	}
      } else V3Wall(dc,c1,x0,z0,x1,z1,y0,y0+h);
    }
  }
  if (V3_EYE>y0+h) {
    for (j=0;j<8;j++) { v3_px[j]=bx+r*Sin(V3Rad(j*45.0+22.5)); v3_py[j]=y0+h; v3_pz[j]=bz+r*Cos(V3Rad(j*45.0+22.5)); }
    V3Poly(dc,8,c0);
  }
  v3_edge=-1;
}

U0 V3Cyl(CDC *dc,F64 bx,F64 bz,F64 r,F64 y0,F64 h,I64 c0,I64 c1,I64 cm,I64 c2,I64 n)
{//A smooth column of n facets (16 reads as round).  Cel-shaded by the angle to the lamp (v3_lampx, v3_lampz): a lit tone c1, a mid tone cm, a shade tone c2,
 //with hard terminators; no seams between facets of one tone; ink only on the silhouette, on each terminator and round the top (c0).
  I64 j,tone,prev=-1,pv,nv;
  F64 a0,a1,am,x0,z0,x1,z1,mx,mz,nx,nz,dx,dz,l,dot;
  Bool vis[40];
  if (n>40) n=40;
  for (j=0;j<n;j++) {
    am=2.0*pi*(j+0.5)/n;
    mx=bx+r*Sin(am); mz=bz+r*Cos(am);
    vis[j]=V3Facing(mx,mz,Sin(am),Cos(am));
  }
  v3_edge=-1;
  for (j=0;j<n;j++)
    if (vis[j]) {
      a0=2.0*pi*j/n; a1=2.0*pi*(j+1)/n; am=(a0+a1)/2.0;
      x0=bx+r*Sin(a0); z0=bz+r*Cos(a0); x1=bx+r*Sin(a1); z1=bz+r*Cos(a1);
      nx=Sin(am); nz=Cos(am);
      mx=bx+r*nx; mz=bz+r*nz;
      dx=v3_lampx-mx; dz=v3_lampz-mz; l=Sqrt(dx*dx+dz*dz)+0.001;
      dot=(dx*nx+dz*nz)/l;
      tone=c2;
      if (dot>0.55) tone=c1;
      else if (dot>-0.1) tone=cm;
      V3Wall(dc,tone,x0,z0,x1,z1,y0,y0+h);
      pv=(j+n-1)%n; nv=(j+1)%n;
      if (!vis[pv] || tone!=prev) V3Line(dc,v3_ink,x0,y0,z0,x0,y0+h,z0);
      if (!vis[nv]) V3Line(dc,v3_ink,x1,y0,z1,x1,y0+h,z1);
      prev=tone;
    } else prev=-1;
  if (V3_EYE>y0+h) {
    for (j=0;j<n && j<12;j++) { v3_px[j]=bx+r*Sin(2.0*pi*j/12.0); v3_py[j]=y0+h; v3_pz[j]=bz+r*Cos(2.0*pi*j/12.0); }
    v3_edge=v3_ink; V3Poly(dc,12,c0); v3_edge=-1;
  }
}

U0 V3Wall4(CDC *dc,I64 col,F64 x0,F64 y0,F64 z0,F64 x1,F64 y1,F64 z1,F64 x2,F64 y2,F64 z2,F64 x3,F64 y3,F64 z3)
{//Any convex quad given by four world points (reveals, openings, skewed panels).
  v3_px[0]=x0; v3_py[0]=y0; v3_pz[0]=z0;
  v3_px[1]=x1; v3_py[1]=y1; v3_pz[1]=z1;
  v3_px[2]=x2; v3_py[2]=y2; v3_pz[2]=z2;
  v3_px[3]=x3; v3_py[3]=y3; v3_pz[3]=z3;
  V3Poly(dc,4,col);
}

U0 V3Tri(CDC *dc,I64 col,F64 x0,F64 y0,F64 z0,F64 x1,F64 y1,F64 z1,F64 x2,F64 y2,F64 z2)
{
  v3_px[0]=x0; v3_py[0]=y0; v3_pz[0]=z0;
  v3_px[1]=x1; v3_py[1]=y1; v3_pz[1]=z1;
  v3_px[2]=x2; v3_py[2]=y2; v3_pz[2]=z2;
  V3Poly(dc,3,col);
}
