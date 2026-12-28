/* Çaylak'ın 3B motoru: WebGL2, kütüphane yok.
   Saha koordinatı (x,y) dünyada (X=x-20, Z=y), yükseklik Y'dir. Kale y=6 çizgisinde, kamera hep kaleye doğru bakar.
   Sahneler her karede v.adam / v.top / v.huni ... çağırır; motor bunları örnekli (instanced) çizer. */
(()=>{
const {sin,cos,abs,min,max,PI,sqrt,hypot,floor,ceil,random}=Math;
const add=(a,b,s=1)=>[a[0]+b[0]*s,a[1]+b[1]*s,a[2]+b[2]*s],sub=(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]],dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],crs=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],nor=a=>{const l=hypot(...a)||1;return[a[0]/l,a[1]/l,a[2]/l]},cl=(v,a,b)=>max(a,min(b,v)),mix=(a,b,t)=>a+(b-a)*t;
const mul=(a,b)=>{const o=new Float32Array(16);for(let c=0;c<4;c++)for(let r=0;r<4;r++)o[c*4+r]=a[r]*b[c*4]+a[4+r]*b[c*4+1]+a[8+r]*b[c*4+2]+a[12+r]*b[c*4+3];return o};
const HX={};const hx=h=>HX[h]||(HX[h]=[1,3,5].map(i=>Math.pow(parseInt(h.slice(i,i+2),16)/255,2.2)));
let seed=11;const rs=()=>(seed=(seed*16807)%2147483647)/2147483647,tohum=s=>seed=s;

const ORTAK=`#version 300 es
precision highp float;precision highp int;precision highp sampler2DShadow;
uniform mat4 VP,SVP;uniform vec3 EYE,SUN,SUNC,SKYC,GRC,FOGC;uniform float TIME,JUMP,FOGD,NIGHT;`;
const VSON=`gl_Position=GOLGE>0?SVP*vec4(w,1.):VP*vec4(w,1.);vW=w;vS=(SVP*vec4(w+n*.06,1.)).xyz*.5+.5;}`;
const VMESH=ORTAK+`uniform int GOLGE;layout(location=0)in vec3 p;layout(location=1)in vec3 nn;layout(location=2)in vec2 uv;layout(location=3)in mat4 M;layout(location=7)in vec4 c;layout(location=8)in vec4 d;
out vec3 vW,vN,vS,vO;out vec2 vU;out float vF;flat out vec4 vC,vD;
void main(){vF=0.;vec3 w=(M*vec4(p,1.)).xyz;vec3 n=normalize(mat3(M)*(nn/vec3(dot(M[0].xyz,M[0].xyz),dot(M[1].xyz,M[1].xyz),dot(M[2].xyz,M[2].xyz))));
if(c.w>6.5&&c.w<7.5){float h=fract(sin(dot(M[3].xz,vec2(12.9,78.2)))*43758.5);w.y+=(abs(sin(TIME*(6.+h*4.)+h*20.))*.7*JUMP)+sin(TIME*1.3+h*30.)*.02;w.x+=sin(TIME*.7+h*40.)*.04;}
vN=n;vO=p;vU=uv;vC=c;vD=d;`+VSON;
const VLIMB=ORTAK+`uniform int GOLGE;layout(location=0)in vec3 p;layout(location=3)in vec4 A;layout(location=4)in vec4 B;layout(location=5)in vec4 K;
out vec3 vW,vN,vS,vO;out vec2 vU;out float vF;flat out vec4 vC,vD;
void main(){vF=0.;vec3 ax=B.xyz-A.xyz;float l=length(ax);ax=l>1e-4?ax/l:vec3(0,1,0);vec3 s=normalize(cross(ax,abs(ax.y)<.95?vec3(0,1,0):vec3(1,0,0))),t=cross(s,ax);
vec3 n=s*p.x+ax*p.y+t*p.z;bool e=p.y>0.;vec3 w=(e?B.xyz:A.xyz)+n*(e?B.w:A.w);vN=n;vO=p;vU=vec2(0);vC=vec4(K.rgb,K.w);vD=vec4(0);`+VSON;
const VKISI=ORTAK+`uniform int GOLGE;layout(location=0)in vec3 p;layout(location=1)in float re;layout(location=2)in vec3 nn;layout(location=3)in vec3 bi;layout(location=4)in vec3 bw;layout(location=5)in vec2 ex;uniform vec4 K[48];uniform vec3 RE[9];uniform vec4 YK;
out vec3 vW,vN,vS,vO;out vec2 vU;out float vF;flat out vec4 vC,vD;
void main(){vF=nn.z;vec4 q=vec4(p/8000.,1.);vec3 w=vec3(0),n=vec3(0);for(int i=0;i<3;i++){int b=int(bi[i]+.5)*3;vec4 a=K[b],c=K[b+1],d=K[b+2];w+=bw[i]*vec3(dot(a,q),dot(c,q),dot(d,q));n+=bw[i]*vec3(dot(a.xyz,nn),dot(c.xyz,nn),dot(d.xyz,nn));}n=normalize(n);
int r=int(re+.5);vO=q.xyz;vU=ex;vN=n;vC=vec4(RE[r],r<3?11.:float(r)+9.);vD=r==0?vec4(RE[7]*.8,0.):YK;`+VSON;
const FMAIN=ORTAK+`in vec3 vW,vN,vS,vO;in vec2 vU;in float vF;uniform sampler2D DOK;uniform vec4 R1,R2;uniform vec3 R1C,R2C;flat in vec4 vC,vD;uniform sampler2DShadow SH;uniform sampler2D NOI,ATL;uniform int MODE;uniform float KAY,CIM;uniform vec3 GA,GB;out vec4 o;
float ln(float d,float w){float a=fwidth(d)*.8+.004;return 1.-smoothstep(w-a,w+a,abs(d));}
float bx(vec2 p,vec2 c,vec2 h){vec2 q=abs(p-c)-h;return length(max(q,0.))+min(max(q.x,q.y),0.);}
float h1(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void main(){vec3 N=normalize(vN),V=normalize(EYE-vW),C=vC.rgb;float k=vC.w,em=0.,sp=.04,gl=18.,ao=1.,kms=0.,ten=0.,al=1.;
if(k>10.5){vec3 q=vO;float ax=abs(q.x);ao=vU.x;bool ic=dot(N,V)<-.12;if(ic){N=-N;ao*=k>11.5&&k<12.5?.8:.5;}
 vec3 px=dFdx(vW),py=dFdy(vW);vec2 dx=dFdx(q.xy),dy=dFdy(q.xy);vec3 pa=cross(py,N),pb=cross(N,px),Tq=pa*dx.x+pb*dy.x,Bq=pa*dx.y+pb*dy.y;float iv=inversesqrt(max(max(dot(Tq,Tq),dot(Bq,Bq)),1e-14));Tq*=iv;Bq*=iv;float on=vF>0.?0.:1.,yz=smoothstep(.10,.42,abs(vF))*(ic?0.:1.),fq=fwidth(q.x)+fwidth(q.y);
 if(k<11.5){sp=.20;gl=22.;ten=1.;if(q.y>1.552&&vF>0.&&ax<.104){vec3 t=texture(DOK,vec2((q.x+.105)/.42,.5+(1.76-q.y)/.42)).rgb;N=normalize(N+(Tq*(t.r-.5)+Bq*(t.g-.5))*2.1*yz);ao*=mix(1.,clamp(t.b*1.5+.25,.45,1.15),yz);}
  if(q.y>1.54&&q.z>.03){vec2 e=vec2(ax-.035,q.y-1.682);
   float by=e.y-.0215+.30*max(0.,e.x-.004)*step(0.,e.x)*.7+max(0.,-e.x)*.06,bt=mix(.0042,.0022,smoothstep(-.012,.02,e.x));C=mix(C,vD.rgb,.88*smoothstep(bt,bt*.45,abs(by))*smoothstep(-.021,-.016,e.x)*smoothstep(.023,.016,e.x)*(.75+.25*texture(NOI,q.xy*vec2(9.,3.)).b));
   float el=length(e*vec2(1.,1.7));C*=1.-.30*smoothstep(.0175,.0135,el)*step(-.002,e.y)-.12*smoothstep(.024,.014,el);
   vec2 m=vec2(ax,q.y-1.6052);float mw=smoothstep(.031,.024,ax),ul=smoothstep(.0085,.006,m.y)*step(0.,m.y),ll=smoothstep(-.0115,-.008,m.y)*step(m.y,0.);C=mix(C,C*vec3(.86,.55,.52),mw*max(ul,ll)*.8);C*=1.-.55*mw*smoothstep(.0016,.0006,abs(m.y));
   float sb=smoothstep(1.635,1.60,q.y+ax*.12)*(1.-mw*max(ul,ll));C=mix(C,C*vec3(.80,.78,.80),sb*.5*texture(NOI,q.xy*14.).b);}
  C=mix(C,vD.rgb,smoothstep(1.698,1.708,q.y)*smoothstep(.062,.07,ax)*smoothstep(.058,.05,q.z)*.94);
  C*=.96+.08*texture(NOI,q.xy*1.7).g;}
 else if(k<12.5){bool kol=ax>.184+(1.45-q.y)*.05&&q.y>1.16;float fl=vD.w,ad=step(999.,fl);fl-=ad*1000.;float cz=step(99.,fl),no=fl-cz*100.;vec3 A=C,B=vD.rgb;
  vec3 t=texture(DOK,vec2((q.x+.36)/1.44+on*.5,(1.56-q.y)/1.44)).rgb;N=normalize(N+(Tq*(t.r-.5)+Bq*(t.g-.5))*2.3*yz);ao*=mix(1.,clamp(t.b*.9+.55,.62,1.08),yz);
  float w=max(fq*.7,.0007);
  if(cz>.5){if(!kol)C=mix(A,B,smoothstep(-w*52.,w*52.,sin(q.x*52.+1.57)));}
  else{float kn=.112+.075*smoothstep(1.02,1.36,q.y);if(!kol){float s=ax-kn;C=mix(C,B,smoothstep(-w,w,s));C=mix(C,vec3(.9),smoothstep(w+.0022,.0022-w,abs(s)));}
   float ck=fract((q.y*1.15+ax*.75)*13.),cw=fwidth((q.y*1.15+ax*.75)*13.);C*=1.-.13*smoothstep(1.02,1.30,q.y)*smoothstep(.5-cw,.5+cw,ck)*(1.-smoothstep(.97-cw,1.,ck));}
  C=mix(B,C,smoothstep(.29-w*18.,.29+w*18.,vU.y));if(vU.y<.29)C*=.86+.14*step(.35,fract((abs(q.x)>.19?q.z*1.+q.x:atan(q.x,q.z)*.1)*130.));
  vec3 Y=cz>.5?vec3(.02,.03,.06):B;
  if(on>.5&&!kol){vec2 u=vec2(.5-q.x/.235,(q.y-1.085)/.245);if(no>.5&&u.x>0.&&u.x<1.&&u.y>0.&&u.y<1.)C=mix(C,Y,texture(ATL,vec2((no-1.+u.x)/8.,(1.-u.y)*.125)).a);
   if(ad>.5){vec2 z=vec2(.5-q.x/.25,(q.y-1.345)/.0625);if(z.x>0.&&z.x<1.&&z.y>0.&&z.y<1.)C=mix(C,Y,texture(ATL,vec2(z.x*.5,1.-z.y*.125)).a);}}
  if(on<.5&&!kol&&cz<.5){vec2 z=vec2((q.x+.105)/.21,(q.y-1.205)/.0525);if(z.x>0.&&z.x<1.&&z.y>0.&&z.y<1.)C=mix(C,Y,texture(ATL,vec2(.5+z.x*.5,1.-z.y*.125)).a);}
  if(on<.5&&!kol){vec2 e=(q.xy-vec2(.078,1.352));float g=max(abs(e.x)-.021+max(0.,-e.y)*.55,abs(e.y)-.026);C=mix(C,vec3(.95),smoothstep(w,-w,g));C=mix(C,cz>.5?A*.6:B,smoothstep(w,-w,g+.0035));C=mix(C,cz>.5?B:A,smoothstep(w,-w,abs(e.x+e.y*.5)-.005)*step(g,-.0045));}
  float f=1.-smoothstep(.0009,.0032,fq);C*=1.-.16*f*smoothstep(.1,.9,sin(q.x*1500.)*sin(q.y*1250.)+.35);sp=.07;gl=14.;kms=1.;}
 else if(k<13.5){vec3 t=texture(DOK,vec2((q.x+.26)/2.08+.5+on*.25,.5+(1.02-q.y)/2.08)).rgb;N=normalize(N+(Tq*(t.r-.5)+Bq*(t.g-.5))*2.2*yz);ao*=mix(1.,clamp(t.b*.9+.55,.62,1.08),yz);float w=max(fq*.7,.0007);
  float s=abs(q.z-.008)-.016;if(ax>.13&&abs(vF)<.75){C=mix(C,vD.rgb,smoothstep(w,-w,s));}if(q.y<.585)C*=.88;
  if(on<.5){vec2 u=vec2((q.x-.165)/.075+.5,(q.y-.625)/.08);float no=mod(vD.w,100.);if(no>.5&&u.x>0.&&u.x<1.&&u.y>0.&&u.y<1.)C=mix(C,vD.rgb,texture(ATL,vec2((no-1.+u.x)/8.,(1.-u.y)*.125)).a);}
  float f=1.-smoothstep(.0009,.0032,fq);C*=1.-.12*f*smoothstep(.1,.9,sin(q.x*1500.)*sin(q.y*1250.)+.35);sp=.06;gl=12.;kms=1.;}
 else if(k<14.5){C*=1.-.10*(1.-smoothstep(.001,.004,fq))*step(.5,fract(atan(q.z+.02,ax-.15)*9.));kms=.7;if(abs(q.y-.435)<.007||abs(q.y-.413)<.0035)C=vD.rgb;sp=.02;}
 else if(k<15.5){if(q.y<.013)C=vec3(.72);else if(abs(ax-.204-q.z*.27)<.013&&q.z>-.005&&q.z<.052&&q.y>.045)C=mix(C,vec3(.85),step(.5,fract(q.z*75.)));sp=.45;gl=36.;}
 else if(k<16.5){float w=texture(NOI,vec2(q.x*7.,q.z*1.6+q.y)).b,w2=texture(NOI,vec2(q.x*15.,q.z*3.)).b;N=normalize(N+vec3(w-.5,0.,w2-.5)*.8);C*=.6+.8*w;sp=.10;gl=12.;}
 else{vec3 c0=vec3(sign(q.x)*.035,1.682,.1298),d=normalize(q-c0);float a=length(d.xy-vec2(0.,.02));C=vec3(.74,.71,.68);C=mix(C,vC.rgb,smoothstep(.50,.46,a));C=mix(C,vC.rgb*.35,smoothstep(.40,.50,a)*step(a,.5));C=mix(C,vec3(.012),smoothstep(.24,.20,a));C*=.62+.38*smoothstep(.75,.2,d.y);sp=.9;gl=90.;ao=max(ao,.72);}
}else if(k<.5){}else if(k<1.5){ // forma
 vec2 u=vec2(vO.x,vO.y);float st=vD.w;
 if(st>=100.){C=mix(C,vD.rgb,smoothstep(.0,.04,sin(vO.x*21.)*.5));st-=100.;}
 if(vO.y>.9)C=mix(C,vD.rgb,.9);
 if(st>0.&&vO.z<0.){vec2 q=vec2(.5-vO.x*2.1,(vO.y-.34)/.46);if(q.x>0.&&q.x<1.&&q.y>0.&&q.y<1.){float a=texture(ATL,vec2((st-1.+q.x)/8.,(1.-q.y)*.125)).a;vec3 nk=vD.w>=100.?vec3(1):vD.rgb;C=mix(C,nk,a);}}
 float kr=texture(NOI,vec2(vO.x*.9+vD.w,vO.y*.35)).r;C*=.86+kr*.28;
}else if(k<2.5){ // top: 12 beşgen, 20 altıgen, dikişler panel sınırından
 vec3 a=abs(normalize(vO));const float f=1.618034,n5=.525731,n6=.577350;
 float p5=max(dot(a,vec3(0,1,f)),max(dot(a,vec3(1,f,0)),dot(a,vec3(f,0,1))))*n5/2.32744;
 float H[7];H[0]=a.x+a.y+a.z;H[1]=f*a.x+a.y/f;H[2]=f*a.y+a.z/f;H[3]=f*a.z+a.x/f;H[4]=H[1]-2.*a.y/f;H[5]=H[2]-2.*a.z/f;H[6]=H[3]-2.*a.x/f;
 float h1_=0.,h2_=0.;int hi=0;for(int i=0;i<7;i++){float v=H[i]*n6/2.26728;if(v>h1_){h2_=h1_;h1_=v;hi=i;}else if(v>h2_)h2_=v;}
 float bes=(p5-h1_)*4.2,dik=p5>h1_?bes:min(h1_-p5,h1_-h2_)*4.2,w=max(fwidth(bes),.002);
 vec3 beyaz=hi==0?vec3(.90,.91,.90):vec3(.96,.96,.94);C=mix(beyaz,vec3(.012,.055,.07),smoothstep(-w,w,bes));
 C=mix(C,vec3(1.,.56,.03),smoothstep(w,-w,abs(bes-.115)-.026));
 C*=1.-.62*smoothstep(.022+w,.004,dik)*(1.-smoothstep(.05,.14,w));sp=.38;gl=46.;ao=mix(.55,1.,smoothstep(-1.,.35,N.y));
}else if(k<3.5){ // bina
 if(abs(N.y)<.5){float s=abs(N.x)>.5?vW.z:vW.x;vec2 g=vec2(s/2.3,vW.y/2.7),i=floor(g),f=fract(g);float w=step(.27,f.x)*step(f.x,.73)*step(.3,f.y)*step(f.y,.78);float h=h1(i+floor(vD.x*31.));vec3 cm=mix(vec3(.12,.17,.2),vec3(.5,.36,.22),1.-NIGHT);if(h>.62-NIGHT*.1){cm=vec3(1.,.72,.34)*(1.+NIGHT);em=w*.8;}C=mix(C*(.92+.08*step(.06,f.y)),cm,w);C*=1.-.35*step(.0,f.y)*step(f.y,.05);}
}else if(k<5.5){ // zemin
 vec2 P=vec2(vW.x,vW.z),Q=P-vec2(0,KAY);float n1=texture(NOI,Q*.017).r,n2=texture(NOI,Q*.083+.3).g,n3=texture(NOI,Q*.46).b,n4=texture(NOI,mat2(.8,.6,-.6,.8)*Q*.21).a*.6+texture(NOI,Q*.093).a*.4;
 float d=distance(EYE,vW),fd=1.-smoothstep(18.,70.,d);
 if(CIM>.5){float s=smoothstep(-.03,.03,sin(Q.y*PIB/5.5));C=mix(GA,GB,s);C*=.8+n1*.28+n2*.16;C*=1.+(n4-.5)*.75*fd+(n3-.5)*.3;C=mix(C,vec3(.24,.17,.07),smoothstep(.62,.8,n2*.6+n1*.5)*.35);}
 else{C=mix(GA,GB,smoothstep(.3,.7,n1));C=mix(C,GA*.62,smoothstep(.52,.75,n2)*.5);C*=1.+(n4-.5)*.6*fd+(n3-.5)*.35;float t=texture(NOI,mat2(.6,-.8,.8,.6)*Q*.34+.7).a;C=mix(C,vec3(.6,.4,.28),smoothstep(.72,.86,t)*.2*fd);C=mix(C,vec3(.2,.075,.03),smoothstep(.27,.17,t)*.4*fd);float ot=smoothstep(17.5,24.,abs(P.x)+n2*5.);if(MODE!=2)C=mix(C,vec3(.12,.17,.035)*(.6+n3),ot*.8*step(.45,n4*.5+n3*.5));}
 float L=0.,w=.13;
 if(MODE==0){float sah=step(6.-w,P.y);L=max(ln(bx(P,vec2(0,14.5),vec2(15,8.5)),w),ln(bx(P,vec2(0,9),vec2(8,3)),w))*sah;L=max(L,ln(P.y-6.,w)*step(abs(P.x),23.));L=max(L,ln(length(P-vec2(0,18))-6.4,w)*step(23.,P.y));L=max(L,1.-smoothstep(.2,.26,length(P-vec2(0,18))));L=max(L,ln(abs(P.x)-23.,w)*sah);L=max(L,max(ln(P.y-58.,w)*step(abs(P.x),23.),ln(length(P-vec2(0,58))-9.,w)));}
 else if(MODE==1){L=max(ln(P.y-30.,w)*step(abs(P.x),23.),ln(length(P-vec2(0,30))-9.,w));L=max(L,1.-smoothstep(.2,.26,length(P-vec2(0,30))));L=max(L,ln(abs(P.x)-23.,w));}
 else if(MODE==3){L=ln(P.y-21.2,w);L=max(L,ln(length(P-vec2(0,21.2))-7.,w));}
 else{L=ln(abs(P.x)-19.5,w);float r=mod(Q.y,26.)-13.;L=max(L,ln(r,w)*step(abs(P.x),19.5));}
 L*=CIM>.5?.92:smoothstep(.16,.5,n3*.6+n4*.55);C=mix(C,vec3(.88,.86,.8),L*.93);sp=0.;
}else if(k<6.5&&vD.w>99.){float a=vD.w>199.?texture(ATL,vec2((vD.w-200.+vU.x)/8.,(1.-vU.y)*.125)).a:texture(ATL,vec2(vU.x*.5+(vD.w>100.5?.5:0.),1.-vU.y*.125)).a;al=clamp((a-.5)/max(fwidth(a),.001)+.5,0.,1.);if(al<.03)discard;C=mix(C*.55,C,vU.y);em=.62;}
else if(k<6.5){vec4 t=texture(ATL,vec2(vU.x*.5+(vD.w>7.?.5:0.),.125+(mod(vD.w,8.)+1.-vU.y)*.09375));C=mix(C,vD.rgb,t.a);}
else if(k<7.5){}
else if(k<8.5){em=1.;} // ışıklı
else if(k<9.5){vec2 g=vU*vec2(3.,3.);vec2 c=abs(vU-.5);float r=length(vU-.5);C=mix(vC.rgb,vD.rgb,step(.17,r)*step(r,.3));C=mix(C,vD.rgb,step(.46,max(c.x,c.y)));em=.55;}
else{float r=smoothstep(.0,.1,sin(vO.y*28.));C=mix(C,vD.rgb,r);}
if(k>7.5&&k<8.5){o=vec4(pow(C,vec3(.4545)),1.);return;}
float nl=dot(N,SUN),sh=1.;vec3 s=vS;if(s.x>.01&&s.x<.99&&s.y>.01&&s.y<.99&&s.z<1.){float b=.0016;sh=0.;vec2 e=vec2(.75)/vec2(textureSize(SH,0));sh+=texture(SH,vec3(s.xy+e*vec2(-1,-.4),s.z-b));sh+=texture(SH,vec3(s.xy+e*vec2(1,.4),s.z-b));sh+=texture(SH,vec3(s.xy+e*vec2(-.4,1),s.z-b));sh+=texture(SH,vec3(s.xy+e*vec2(.4,-1),s.z-b));sh*=.25;vec2 q=min(s.xy,1.-s.xy);sh=mix(1.,sh,smoothstep(.01,.06,min(q.x,q.y)));}
float df=max(0.,nl)*sh;vec3 dfc=vec3(df);if(ten>.5)dfc=vec3(max(0.,nl*.82+.18),max(0.,nl*.93+.07),max(0.,nl))*mix(sh,1.,.12);vec3 amb=mix(GRC,SKYC,N.y*.5+.5);vec3 H=normalize(SUN+V);float fr=pow(1.-max(0.,dot(N,V)),3.);
vec3 c=C*(amb*ao+SUNC*dfc*mix(1.,ao,.45))+SUNC*sh*sp*pow(max(0.,dot(N,H)),gl)*step(0.,nl);if(k<2.5||k>10.5)c+=fr*SKYC*.22*(.4+.6*sh)*ao;if(k>10.5){float nv=1.-max(0.,dot(N,V)),f2=nv*nv;c+=R1C*max(0.,dot(N,R1.xyz)*.9+.1)*(C*.9+.05+f2*.35)*ao*R1.w+R2C*max(0.,dot(N,R2.xyz)*.9+.1)*(C*.9+.05+f2*.35)*ao*R2.w;c+=kms*C*pow(nv,2.6)*.55*(SKYC+SUNC*.18*sh)*ao;}c=mix(c,C*1.5,em);
float fg=1.-exp(-max(0.,distance(EYE,vW)-52.)*FOGD);c=mix(c,FOGC,fg);
c=c*(2.51*c+.03)/(c*(2.43*c+.59)+.14);o=vec4(pow(clamp(c,0.,1.),vec3(.4545)),al);}`.replace(/PIB/g,'3.14159');
const VSKY=`#version 300 es
out vec2 q;void main(){q=vec2((gl_VertexID<<1)&2,gl_VertexID&2)*2.-1.;gl_Position=vec4(q,.99999,1);}`,FSKY=ORTAK+`in vec2 q;uniform vec3 CF,CR,CU,S1,S2,S3;out vec4 o;void main(){vec3 d=normalize(CF+CR*q.x+CU*q.y);float h=d.y;vec3 c=mix(S1,S2,smoothstep(-.02,.22,h));c=mix(c,S3,smoothstep(.16,.7,h));float s=max(0.,dot(d,normalize(vec3(.42,.2,-1.))));if(NIGHT<.5)c+=vec3(1.,.75,.42)*(pow(s,900.)*3.+pow(s,14.)*.28);
float n=fract(sin(dot(floor(gl_FragCoord.xy/2.),vec2(12.9,78.2)))*43758.5);if(NIGHT>.5)c+=step(.9985,n)*smoothstep(.1,.4,h)*.6;o=vec4(pow(c,vec3(.4545)),1);}`;
const VTRI=`#version 300 es
layout(location=0)in vec3 p;layout(location=1)in vec4 c;uniform mat4 VP;out vec4 v;void main(){v=c;gl_Position=VP*vec4(p,1);}`,FTRI=`#version 300 es
precision mediump float;in vec4 v;out vec4 o;void main(){o=v;}`,FBOS=`#version 300 es
precision mediump float;void main(){}`;

let gl,cv,PR={},ME={},TX={},FB,T0=0,TEMA=null,OK=false;const SZ=1536;
function prog(v,f){const p=gl.createProgram();for(const[t,s]of[[gl.VERTEX_SHADER,v],[gl.FRAGMENT_SHADER,f]]){const h=gl.createShader(t);gl.shaderSource(h,s);gl.compileShader(h);if(!gl.getShaderParameter(h,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(h));gl.attachShader(p,h)}gl.linkProgram(p);if(!gl.getProgramParameter(p,gl.LINK_STATUS))throw Error(gl.getProgramInfoLog(p));const u={};const n=gl.getProgramParameter(p,gl.ACTIVE_UNIFORMS);for(let i=0;i<n;i++){const a=gl.getActiveUniform(p,i).name;u[a]=gl.getUniformLocation(p,a)}return{p,u}}
/* geometri: [x,y,z,nx,ny,nz,u,v] */
const surf=(nu,nv,f)=>{const v=[],i=[];for(let b=0;b<=nv;b++)for(let a=0;a<=nu;a++)v.push(...f(a/nu,b/nv));for(let b=0;b<nv;b++)for(let a=0;a<nu;a++){const q=b*(nu+1)+a;i.push(q,q+nu+1,q+1,q+1,q+nu+1,q+nu+2)}return{v,i}};
const lathe=(pr,n=16)=>surf(n,pr.length-1,(u,w)=>{const k=Math.round(w*(pr.length-1)),[r,y]=pr[k],a=pr[max(0,k-1)],b=pr[min(pr.length-1,k+1)],t=u*2*PI,m=hypot(b[0]-a[0],b[1]-a[1])||1,nr=(b[1]-a[1])/m,ny=-(b[0]-a[0])/m;return[sin(t)*r,y,cos(t)*r,sin(t)*nr,ny,cos(t)*nr,u,w]});
const kutu=()=>{const v=[],i=[];for(const[n,a,b]of[[[1,0,0],[0,0,-1],[0,1,0]],[[-1,0,0],[0,0,1],[0,1,0]],[[0,1,0],[1,0,0],[0,0,-1]],[[0,-1,0],[1,0,0],[0,0,1]],[[0,0,1],[1,0,0],[0,1,0]],[[0,0,-1],[-1,0,0],[0,1,0]]]){const q=v.length/8;for(const[s,t]of[[-1,-1],[1,-1],[1,1],[-1,1]])v.push(...[0,1,2].map(k=>(n[k]+a[k]*s+b[k]*t)/2),...n,(s+1)/2,(t+1)/2);i.push(q,q+1,q+2,q,q+2,q+3)}return{v,i}};
const GEO=()=>({limb:surf(12,11,(u,w)=>{const k=Math.round(w*11),f=(k<6?k/5*.5:.5+(k-6)/5*.5)*PI,t=u*2*PI,y=-cos(f)+(k===5?-1e-4:k===6?1e-4:0),r=sin(f);return[sin(t)*r,y,cos(t)*r,sin(t)*r,y,cos(t)*r,u,w]}),
 kure:surf(20,14,(u,w)=>{const t=u*2*PI,f=w*PI,r=sin(f),y=-cos(f);return[sin(t)*r,y,cos(t)*r,sin(t)*r,y,cos(t)*r,u,w]}),
 topm:surf(36,24,(u,w)=>{const t=u*2*PI,f=w*PI,r=sin(f),y=-cos(f);return[sin(t)*r,y,cos(t)*r,sin(t)*r,y,cos(t)*r,u,w]}),
 govde:lathe([[.001,0],[.17,0],[.182,.03],[.176,.2],[.186,.42],[.205,.66],[.212,.8],[.19,.9],[.13,.965],[.075,1.0],[.001,1.0]],20),
 kureL:surf(8,5,(u,w)=>{const t=u*2*PI,f=w*PI,q=sin(f),y=-cos(f);return[sin(t)*q,y,cos(t)*q,sin(t)*q,y,cos(t)*q,u,w]}),govdeL:lathe([[.17,0],[.18,.4],[.21,.8],[.13,.97],[.001,1]],8),
 koni:lathe([[.001,0],[.5,0],[.48,.04],[.34,.08],[.07,1],[.001,1]],16),agac:lathe([[.001,0],[.4,.08],[.5,.28],[.42,.55],[.22,.85],[.001,1]],9),
 kutu:kutu(),duz:{v:[-.5,0,.5,0,1,0,0,0,.5,0,.5,0,1,0,1,0,.5,0,-.5,0,1,0,1,1,-.5,0,-.5,0,1,0,0,1],i:[0,1,2,0,2,3]},levha:{v:[-.5,0,0,0,0,1,0,0,.5,0,0,0,0,1,1,0,.5,1,0,0,0,1,1,1,-.5,1,0,0,0,1,0,1],i:[0,1,2,0,2,3]}});
const YZ=['ÇINAR ÇAY OCAĞI','USTA BERBER','RIFKI KÖFTE','PIRILTI HALI YIKAMA','MERKEZ LASTİK','GÜNEŞ FIRINI','HÜNER KIRTASİYE','EFE TESİSAT'],NUM=['18','4','7','9','10','5','1','3'];
let ISIM='ÇAYLAK';
function atlas(){const c=document.createElement('canvas');c.width=c.height=2048;const x=c.getContext('2d');x.fillStyle='#fff';x.textAlign='center';x.textBaseline='middle';const F='"Sofia Sans Extra Condensed","Arial Narrow",Arial,sans-serif';NUM.forEach((n,i)=>{x.font='900 262px '+F;x.fillText(n,i*256+128,140,236)});YZ.forEach((y,i)=>{x.font='800 144px '+F;x.fillText(y,512,256+i*192+100,960)});x.font='900 236px '+F;const w=x.measureText(ISIM).width;x.save();x.translate(512,1932);x.scale(Math.min(1.75,1000/w),1);x.fillText(ISIM,0,0);x.restore();x.font='italic 900 200px '+F;x.fillText('MERKEZ LASTİK',1536,1930,980);return c}
function isim(t){t=t||'ÇAYLAK';if(t!==ISIM){ISIM=t;atlasYukle()}}
function gurultu(){const n=256,d=new Uint8Array(n*n*4);for(let ch=0;ch<4;ch++){tohum(77+ch*991);const a=new Float32Array(n*n);let am=1,tot=0;for(let f=[4,8,16,64][ch];f<=128;f*=2){const g=Array.from({length:f*f},rs),s=f/n;for(let y=0;y<n;y++)for(let x=0;x<n;x++){const u=x*s,v=y*s,i=floor(u),j=floor(v);let p=u-i,q=v-j;p=p*p*(3-2*p);q=q*q*(3-2*q);const G=(a,b)=>g[(b%f)*f+a%f];a[y*n+x]+=am*mix(mix(G(i,j),G(i+1,j),p),mix(G(i,j+1),G(i+1,j+1),p),q)}tot+=am;am*=.55}for(let i=0;i<n*n;i++)d[i*4+ch]=cl((a[i]/tot-.5)*1.9+.5,0,1)*255}return d}
function atlasYukle(){if(!gl)return;gl.bindTexture(gl.TEXTURE_2D,TX.a);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,atlas());gl.generateMipmap(gl.TEXTURE_2D);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR)}
function kur(canvas){cv=canvas;gl=cv.getContext('webgl2',{antialias:true,alpha:false,powerPreference:'high-performance'});if(!gl)return false;
 PR={m:prog(VMESH,FMAIN),l:prog(VLIMB,FMAIN),h:prog(VKISI,FMAIN),sh:prog(VKISI,FBOS),sm:prog(VMESH,FBOS),sl:prog(VLIMB,FBOS),k:prog(VSKY,FSKY),t:prog(VTRI,FTRI)};
 const G=GEO();ME={};for(const k in G){const vb=gl.createBuffer(),ib=gl.createBuffer();gl.bindVertexArray(null);gl.bindBuffer(gl.ARRAY_BUFFER,vb);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(G[k].v),gl.STATIC_DRAW);gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,ib);gl.bufferData(gl.ELEMENT_ARRAY_BUFFER,new Uint16Array(G[k].i),gl.STATIC_DRAW);const L=k==='limb';ME[k]={vb,ib,n:G[k].i.length,L,st:L?12:24,d:yigin(vb,ib,L),s:yigin(vb,ib,L)}}
 kadroKur();
 TX.n=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,TX.n);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,256,256,0,gl.RGBA,gl.UNSIGNED_BYTE,gurultu());gl.generateMipmap(gl.TEXTURE_2D);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR);
 const an=gl.getExtension('EXT_texture_filter_anisotropic');if(an)gl.texParameterf(gl.TEXTURE_2D,an.TEXTURE_MAX_ANISOTROPY_EXT,8);
 TX.a=gl.createTexture();atlasYukle();
 TX.d=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,TX.d);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,1,1,0,gl.RGBA,gl.UNSIGNED_BYTE,new Uint8Array([128,128,128,255]));{const im=new Image,g0=gl;im.onload=()=>{gl=g0;gl.activeTexture(gl.TEXTURE3);gl.bindTexture(gl.TEXTURE_2D,TX.d);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,im);gl.generateMipmap(gl.TEXTURE_2D);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR);const e=gl.getExtension('EXT_texture_filter_anisotropic');if(e)gl.texParameterf(gl.TEXTURE_2D,e.TEXTURE_MAX_ANISOTROPY_EXT,4);gl.activeTexture(gl.TEXTURE0);V.hazir=true;window.G3&&G3.yuklendi&&G3.yuklendi()};im.src='data:image/jpeg;base64,'+KADRO.d}
 TX.s=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,TX.s);gl.texStorage2D(gl.TEXTURE_2D,1,gl.DEPTH_COMPONENT24,SZ,SZ);for(const[a,b]of[[gl.TEXTURE_MIN_FILTER,gl.LINEAR],[gl.TEXTURE_MAG_FILTER,gl.LINEAR],[gl.TEXTURE_COMPARE_MODE,gl.COMPARE_REF_TO_TEXTURE],[gl.TEXTURE_COMPARE_FUNC,gl.LEQUAL],[gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE],[gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE]])gl.texParameteri(gl.TEXTURE_2D,a,b);
 FB=gl.createFramebuffer();gl.bindFramebuffer(gl.FRAMEBUFFER,FB);gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.DEPTH_ATTACHMENT,gl.TEXTURE_2D,TX.s,0);gl.drawBuffers([gl.NONE]);gl.readBuffer(gl.NONE);gl.bindFramebuffer(gl.FRAMEBUFFER,null);
 TR.va=gl.createVertexArray();TR.b=gl.createBuffer();gl.bindVertexArray(TR.va);gl.bindBuffer(gl.ARRAY_BUFFER,TR.b);gl.enableVertexAttribArray(0);gl.vertexAttribPointer(0,3,gl.FLOAT,false,28,0);gl.enableVertexAttribArray(1);gl.vertexAttribPointer(1,4,gl.FLOAT,false,28,12);BOS=gl.createVertexArray();gl.bindVertexArray(null);TEMA=null;OK=true;return true}
/* ---- Oyuncular: tek parça gövde, 16 kemik, mocap klipleri (kadro.js) ---- */
const b64=t=>{const b=atob(t),u=new Uint8Array(b.length);for(let i=0;i<b.length;i++)u[i]=b.charCodeAt(i);return u.buffer};
const RP=KADRO.rp,PA=KADRO.pa,KL={},CZ=[];let HM=[];for(const a in KADRO.k)KL[a]={...KADRO.k[a],d:new Int16Array(b64(KADRO.k[a].d))};
function kadroKur(){HM=KADRO.m.map(l=>l.map(m=>{const va=gl.createVertexArray(),vb=gl.createBuffer(),ib=gl.createBuffer(),I=b64(m.i);gl.bindVertexArray(va);gl.bindBuffer(gl.ARRAY_BUFFER,vb);gl.bufferData(gl.ARRAY_BUFFER,b64(m.v),gl.STATIC_DRAW);gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,ib);gl.bufferData(gl.ELEMENT_ARRAY_BUFFER,I,gl.STATIC_DRAW);
 [[3,gl.SHORT,false,0],[1,gl.UNSIGNED_BYTE,false,6],[3,gl.BYTE,true,7],[3,gl.UNSIGNED_BYTE,false,10],[3,gl.UNSIGNED_BYTE,true,13],[2,gl.UNSIGNED_BYTE,true,16]].forEach(([n,t,z,o],i)=>{gl.enableVertexAttribArray(i);gl.vertexAttribPointer(i,n,t,z,20,o)});gl.bindVertexArray(null);return{va,n:I.byteLength/2}}))}
const AY=[0,1,2,3,7,8,9,4,5,6,13,14,15,10,11,12];
/* klibin t anındaki pozu: 16 dünya-yönlü kuaterniyon + kalça */
function ornek(ad,t,Q,ayna){const c=KL[ad],m=c.n-1;let f=t/c.sure*m;f=c.dongu?((f%m)+m)%m:cl(f,0,m);const i=min(m-1,floor(f)),u=f-i,a=i*67,b=a+67,D=c.d;
 for(let k=0;k<16;k++){const s=ayna?AY[k]:k,x=a+s*4,y=b+s*4;for(let j=0;j<4;j++){let v=(D[x+j]*(1-u)+D[y+j]*u)/32000;if(ayna&&(j===1||j===2))v=-v;Q[k*4+j]=v}}
 for(let j=0;j<3;j++){let v=(D[a+64+j]*(1-u)+D[b+64+j]*u)/4000;Q[64+j]=ayna&&j===0?-v:v}return Q}
function karis(A,B,w){for(let k=0;k<16;k++){const i=k*4;let d=A[i]*B[i]+A[i+1]*B[i+1]+A[i+2]*B[i+2]+A[i+3]*B[i+3],s=d<0?-w:w,l=0;for(let j=0;j<4;j++){A[i+j]=A[i+j]*(1-w)+B[i+j]*s;l+=A[i+j]**2}l=1/sqrt(l);for(let j=0;j<4;j++)A[i+j]*=l}for(let j=64;j<67;j++)A[j]+=(B[j]-A[j])*w}
const Qa=new Float32Array(67),Qb=new Float32Array(67),AN=new WeakMap();
const don=(a,b)=>{let d=(b-a)%(2*PI);if(d>PI)d-=2*PI;if(d<-PI)d+=2*PI;return d};
const klipYer=(ad,t)=>{ornek(ad,t,Qb);return[Qb[64],Qb[66]]};
function canlan(p,o,s,dt){let A=AN.get(o.kim||p);const ilk=!A;if(ilk)AN.set(o.kim||p,A={Q:new Float32Array(67),E:new Float32Array(67),w:0,f:o.i*.37%1,yo:PI/2-(p.a??-PI/2),x:p.x,y:p.y,v:0,ad:'',t:0,yh:0,bk:0,iv:0});
 // hız yer değiştirmeden okunur, adım boyu ona uyar: ayak kaymaz
 let hv=o.hiz??(dt>0&&!ilk?hypot(p.x-A.x,p.y-A.y)/dt/s:(p.hr||0)*4.6);if(hv>14)hv=0;const ks=ilk?1:1-Math.exp(-dt*9),ov=A.v;A.v+=(hv-A.v)*ks;const yurur=A.v>.3;let hy=PI/2-(p.a??-PI/2);if(o.hiz==null&&yurur&&dt>0&&hv>.4&&!ilk)hy=Math.atan2(p.x-A.x,p.y-A.y);if(o.yon!=null)hy=o.yon;
 const dx2=p.x-A.x,dz2=p.y-A.y,dy=don(A.yo,hy)*(ilk?1:1-Math.exp(-dt*(o.klip==='sut'||o.klip==='pas'?22:9)));A.yo+=dy;A.yh+=((dt>0?dy/dt:0)-A.yh)*ks;A.iv+=((dt>0?(A.v-ov)/dt:0)-A.iv)*ks;A.x=p.x;A.y=p.y;
 const ad=o.klip||'yer',ay=!!o.ayna;if(ad!==A.ad){if(!ilk){A.E.set(A.Q);A.w=1}A.ad=ad;A.t=0;A.gs=o.gecis||(ad==='sut'||ad==='pas'?.22:ad==='dalis'||ad==='kayma'?.09:.26)}else A.t+=dt*1;
 if(ad==='yer'){const v=A.v,Y=KL.yuru,T=KL.tempo,H=KL.kos,N=KL.yan,u=cl(v/1.1,0,1),wt=cl((v-1.6)/.9,0,1),wk=cl((v-2.7)/.9,0,1),adim=mix(mix(Y.hiz*Y.sure*mix(.6,1,u),T.hiz*T.sure,wt),H.hiz*H.sure*(1+.42*cl((v-3.5)/4,0,1)),wk);if(ilk&&p.f!=null)A.f=p.f*1.43;
  // bakış sabitken hareket yana ya da geriye olabilir
  let yl=0,gr=1;if(o.yon!=null&&dx2+dz2>1e-9){const q=don(A.yo,Math.atan2(dx2,dz2));yl=sin(q)*cl(v/.35,0,1);if(cos(q)<-.35)gr=-1}A.yl=(A.yl||0)+(yl-(A.yl||0))*ks;const wy=cl((abs(A.yl)-.3)/.35,0,1);
  A.f+=gr*min(v/adim,2.5)*dt;A.f2=(A.f2||0)+min(v/(N.hiz*N.sure*mix(.4,1,cl(v/2.2,0,1))),2.8)*dt;const F=A.f-floor(A.f);ornek('yuru',F*Y.sure,A.Q);if(wt>0){ornek('tempo',F*T.sure,Qa);karis(A.Q,Qa,wt)}if(wk>0){ornek('kos',F*H.sure,Qa);karis(A.Q,Qa,wk)}
  if(wy>0){ornek('yan',(A.f2-floor(A.f2))*N.sure,Qa,A.yl<0);karis(A.Q,Qa,wy)}
  const us=wy>0?cl(v/1.9,0,1):u;if(us<1){ornek(o.dur||'dur',V.t*(o.dur?.9+o.i%3*.08:1)+o.i*1.31,Qa,o.i&1);karis(A.Q,Qa,1-us*us*(3-2*us))}}
 else if(ad==='ucak'||ad==='yumruk'){A.f+=min(A.v/2.4,1.7)*dt;ornek(ad,(A.f-floor(A.f))*KL[ad].sure,A.Q)}
 else ornek(ad,o.an!=null?o.an:A.t,A.Q,ay);
 if(A.w>0){A.w=max(0,A.w-dt/A.gs);const w=A.w;karis(A.Q,A.E,w*w*(3-2*w))}return A}
/* a yönünü b yönüne taşıyan en kısa dönüş, M'ye uygulanır (3x3 satır düzeni) */
const m3=(M,v)=>[M[0]*v[0]+M[1]*v[1]+M[2]*v[2],M[3]*v[0]+M[4]*v[1]+M[5]*v[2],M[6]*v[0]+M[7]*v[1]+M[8]*v[2]];
function cevir(M,a,b){a=nor(a);b=nor(b);const v=crs(a,b),c=dot(a,b);if(c<-.999)return M;const k=1/(1+c),[x,y,z]=v,Q=[c+x*x*k,x*y*k-z,x*z*k+y,x*y*k+z,c+y*y*k,y*z*k-x,x*z*k-y,y*z*k+x,c+z*z*k],o=[];for(let i=0;i<3;i++)for(let j=0;j<3;j++)o.push(Q[i*3]*M[j]+Q[i*3+1]*M[3+j]+Q[i*3+2]*M[6+j]);return o}
function kemik(A,px,py,s,o,bak){const Q=A.Q,cy=cos(A.yo),sy=sin(A.yo),K=new Float32Array(192),J=[],yk0=o.yk||0;
 // viraj ve ivme yatışı: ayak tabanı etrafında
 const yt=o.klip?0:cl(-A.yh*A.v*.022,-.3,.3),eg=o.klip?0:cl(A.iv*.018,-.14,.2),cz=cos(yt),sz=sin(yt),cx=cos(eg),sx=sin(eg);
 let bk=0;if(bak&&!o.klip||bak&&(o.klip==='hazir')){const d=don(A.yo,Math.atan2(bak[0]-px,bak[1]-py));bk=cl(d,-1.05,1.05)*(abs(d)>2.4?0:1)}A.bk+=(bk-A.bk)*.12;
 const G=(x,y,z)=>{const y1=y*cx-z*sx,z1=y*sx+z*cx,x2=x*cz-y1*sz,y2=x*sz+y1*cz;return[(x2*cy+z1*sy)*s,y2*s,(-x2*sy+z1*cy)*s]};
 for(let b=0;b<16;b++){const i=b*4,x=Q[i],y=Q[i+1],z=Q[i+2],w=Q[i+3];let R=[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w),2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w),2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)];
  if(b===3||b===2){let a=A.bk*.28;if(b===3){a=A.bk*.9;if(bak&&!o.klip)a=cl(A.bk*.95-Math.atan2(R[2],R[8]),-1.2,1.2)}const c=cos(a),q=sin(a);R=[c*R[0]+q*R[6],c*R[1]+q*R[7],c*R[2]+q*R[8],R[3],R[4],R[5],-q*R[0]+c*R[6],-q*R[1]+c*R[7],-q*R[2]+c*R[8]]}
  let j;if(b===0)j=[0,Q[65],0];else{const p=J[PA[b]],r=RP[b],e=RP[PA[b]],a=r[0]-e[0],c=r[1]-e[1],d=r[2]-e[2],T=p.R;j=[p.j[0]+T[0]*a+T[1]*c+T[2]*d,p.j[1]+T[3]*a+T[4]*c+T[5]*d,p.j[2]+T[6]*a+T[7]*c+T[8]*d]}J.push({R,j});
  // eller topa: omuz-dirsek-bilek iki kemikli çözüm
  if(o.el&&(b===4||b===7)){const T=o.el,w=T[3],dx=(T[0]-X(px))/s,dy_=(T[1]-(o.yk||0))/s,dz=(T[2]-py)/s,hd=[dx*cy-dz*sy,dy_,dx*sy+dz*cy],gR=J[2].R,yn=b===4?1:-1,yx=m3(gR,[1,0,0]),F1=sub(RP[b+1],RP[b]),F2=sub(RP[b+2],RP[b+1]),fr=q=>{const i=q*4,x=Q[i],y=Q[i+1],z=Q[i+2],w=Q[i+3];return[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w),2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w),2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]},R5=fr(b+1),c1=add(j,m3(R,F1)),L1=hypot(...F1),L2=hypot(...F2)+.07,c2=add(c1,m3(R5,nor(F2)),L2),tg=add(hd,yx,yn*(T[4]??.1)),H=add([c2[0]*(1-w),c2[1]*(1-w),c2[2]*(1-w)],tg,w);
   let d=sub(H,j),l=hypot(...d);l=cl(l,.30,(L1+L2)*.985);const u=nor(d),k=(L1*L1-L2*L2+l*l)/(2*l),hh=sqrt(max(0,L1*L1-k*k)),ku=add(add(m3(gR,[yn*.7,-.7,-.15]),[0,0,0]),sub(c1,j),2.2*(1-w)+(T[5]||0)),pl=nor(add(ku,u,-dot(ku,u))),el=add([u[0]*k,u[1]*k,u[2]*k],pl,hh),en=[u[0]*l,u[1]*l,u[2]*l];
   R=cevir(gR,m3(gR,F1),el);A.ik=A.ik||{};A.ik[b+1]=cevir(R,m3(R,F2),sub(en,el));A.ik[b+2]=A.ik[b+1]}
  else if(o.el&&A.ik&&A.ik[b]&&b>4&&b<10&&b!==7)R=A.ik[b];
  J[b].R=R;if(b===2)A.gz=null;
  const X0=G(R[0],R[3],R[6]),Y0=G(R[1],R[4],R[7]),Z0=G(R[2],R[5],R[8]),t=G(...j),r=RP[b];for(let k=0;k<3;k++){const o=b*12+k*4;K[o]=X0[k];K[o+1]=Y0[k];K[o+2]=Z0[k];K[o+3]=t[k]+(k===0?X(px):k===2?py:yk0)-X0[k]*r[0]-Y0[k]*r[1]-Z0[k]*r[2]}}
 {const c=J[2],p=add(c.j,m3(c.R,[0,.04,.30])),t=G(...p);A.gz=[t[0]+X(px),t[1]+yk0,t[2]+py]}return K}
/* Ağ: her düğümü ayrı hesaplanan ip örgü (Verlet). Çevre direklere bağlı, içi serbest; top iter, dalga yayılır, rüzgârda salınır */
let sars=null;const NU=37,NV=10;
function agKur(){const w=5.3,h=3.54,n=NU*NV,N=n+27*3,p=new Float32Array(N*3),s=new Uint8Array(N),b=[],bag=(i,j,l)=>{const d=hypot(p[i*3]-p[j*3],p[i*3+1]-p[j*3+1],p[i*3+2]-p[j*3+2]);b.push([i,j,d*1.055,l])};
 // yan-arka-yan tek kumaş: u çevre, v yükseklik; sonra üst örtü
 for(let v=0;v<NV;v++)for(let u=0;u<NU;u++){const f=v/(NV-1),D=.9+1.7*f,i=v*NU+u;let x,z;if(u<6){x=-w;z=6-D*u/5}else if(u>30){x=w;z=6-D*(36-u)/5}else{x=-w+2*w*(u-5)/26;z=6-D}p[i*3]=x;p[i*3+1]=h*(1-f);p[i*3+2]=z;s[i]=u===0||u===36||v===NV-1||(v===0&&(u<6||u>30||u===5||u===31))?1:0}
 for(let v=0;v<3;v++)for(let u=0;u<27;u++){const i=n+v*27+u;p[i*3]=-w+2*w*u/26;p[i*3+1]=h;p[i*3+2]=6-.9*v/2;s[i]=v===0||u===0||u===26?1:0}
 for(let v=0;v<NV;v++)for(let u=0;u<NU;u++){const i=v*NU+u;if(u<NU-1)bag(i,i+1,1);if(v<NV-1)bag(i,i+NU,1)}
 for(let v=0;v<3;v++)for(let u=0;u<27;u++){const i=n+v*27+u;if(u<26)bag(i,i+1,2);if(v<2)bag(i,i+27,2)}
 for(let u=0;u<27;u++)b.push([n+54+u,u+5,0,0]);
 const g={p,o:p.slice(),r:p.slice(),s,b,N,t:9,w:0,top:null};for(let i=0;i<90;i++)agCoz(g,.02,0,0);return g}
function agCoz(g,h,ox,oy){const{p,o,s,b,N,r}=g;g.w+=h;const rz=(.55+.45*sin(g.w*.7))*1.5,s1=1-1.5*h;
 for(let i=0;i<N;i++){const k=i*3;if(s[i]){const f=r[k+1]/3.54;p[k]=r[k]+ox*f;p[k+1]=r[k+1]+oy*f;continue}for(let j=0;j<3;j++){const v=(p[k+j]-o[k+j])*s1;o[k+j]=p[k+j];p[k+j]+=v+(j===1?-7:j===2?-rz*(1+sin(g.w*2.3+r[k]*.9+r[k+1]*1.7)):sin(g.w*1.9+r[k+2]*2+r[k+1])*.6)*h*h}}
 const T=g.top;for(let q=0;q<6;q++){for(const[i,j,L]of b){const a=i*3,c=j*3,x=p[c]-p[a],y=p[c+1]-p[a+1],z=p[c+2]-p[a+2],d=sqrt(x*x+y*y+z*z)||1e-6;if(d<=L&&L)continue;const e=(d-L)/d,wi=s[i]?0:s[j]?1:.5,wj=s[j]?0:s[i]?1:.5;p[a]+=x*e*wi;p[a+1]+=y*e*wi;p[a+2]+=z*e*wi;p[c]-=x*e*wj;p[c+1]-=y*e*wj;p[c+2]-=z*e*wj}
  if(T)for(let i=0;i<N;i++){if(s[i])continue;const k=i*3,x=p[k]-T[0],y=p[k+1]-T[1],R=.55;const u=i%NU,sd=i<NU*NV&&(u<6||u>30);if(sd){const q2=y*y+(p[k+2]-T[2])**2;if(q2<R*R){const sg=u<6?-1:1,e=T[0]+sg*sqrt(R*R-q2);if((p[k]-e)*sg<0)p[k]=e}}else if(i<NU*NV){const q2=x*x+y*y;if(q2<R*R){const e=T[2]-sqrt(R*R-q2);if(p[k+2]>e)p[k+2]=e}}else{const q2=x*x+(p[k+2]-T[2])**2;if(q2<R*R){const e=T[1]+sqrt(R*R-q2);if(p[k+1]<e)p[k+1]=e}}}}
 for(let i=0;i<N;i++)if(p[i*3+1]<.03)p[i*3+1]=.03}
function agAdim(dt,ox,oy){if(dt<=0)return;const n=max(1,ceil(dt/.0125));for(let i=0;i<n;i++)agCoz(ag,dt/n,ox,oy);ag.t+=dt;if(ag.t>.06)ag.top=null}
let BOS;const TR={a:[]};
function yigin(vb,ib,L){const va=gl.createVertexArray(),b=gl.createBuffer();gl.bindVertexArray(va);gl.bindBuffer(gl.ARRAY_BUFFER,vb);for(const[i,n,o]of[[0,3,0],[1,3,12],[2,2,24]]){gl.enableVertexAttribArray(i);gl.vertexAttribPointer(i,n,gl.FLOAT,false,32,o)}gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,ib);gl.bindBuffer(gl.ARRAY_BUFFER,b);const n=L?3:6,s=L?48:96;for(let i=0;i<n;i++){gl.enableVertexAttribArray(3+i);gl.vertexAttribPointer(3+i,4,gl.FLOAT,false,s,i*16);gl.vertexAttribDivisor(3+i,1)}gl.bindVertexArray(null);return{va,b,a:[],c:0}}
let hedef='d';
const mesh=(k,X,Y,Z,P,c,kind=0,d=[0,0,0],e=0)=>ME[k][hedef].a.push(X[0],X[1],X[2],0,Y[0],Y[1],Y[2],0,Z[0],Z[1],Z[2],0,P[0],P[1],P[2],1,c[0],c[1],c[2],kind,d[0],d[1],d[2],e);
const obj=(k,x,y,z,sx,sy,sz,c,kind,d,e,yw=0)=>{const a=cos(yw),b=sin(yw);mesh(k,[a*sx,0,-b*sx],[0,sy,0],[b*sz,0,a*sz],[x,y,z],c,kind,d,e)};
const limb=(A,ra,B,rb,c,k=0)=>ME.limb[hedef].a.push(A[0],A[1],A[2],ra,B[0],B[1],B[2],rb,c[0],c[1],c[2],k);

/* ---- Çevre ---- */
const PAL={aksam:{S1:'#ffc98a',S2:'#ff9f63',S3:'#5f86a8',sun:[-.5,.62,.42],sc:[2.0,1.5,1.02],sky:[.40,.46,.62],gr:[.36,.25,.19],fog:'#d99a72',fd:.0032},gece:{S1:'#2b4668',S2:'#142845',S3:'#070f22',sun:[-.32,.86,.38],sc:[1.9,2.0,2.15],sky:[.36,.44,.62],gr:[.13,.2,.16],fog:'#1c3152',fd:.007,r1:[-.7,.45,-.6,.9],r1c:[1.1,1.25,1.5],r2:[.8,.35,-.5,.8],r2c:[1.1,1.2,1.4]},
 idman:{S1:'#1c335f',S2:'#0e1c42',S3:'#060c20',sun:[-.32,.86,.38],sc:[1.25,1.3,1.32],sky:[.20,.26,.42],gr:[.07,.11,.10],fog:'#122447',fd:.013,r1:[-.7,.45,-.6,1],r1c:[1.0,1.15,1.4],r2:[.8,.35,-.5,.9],r2c:[1.0,1.1,1.3]},
 sahne:{S1:'#1a2f63',S2:'#0b1636',S3:'#050a1c',sun:[.5,.62,.75],sc:[1.55,1.45,1.35],sky:[.15,.20,.34],gr:[.05,.07,.10],fog:'#0f1d42',fd:.03,r1:[-.9,.25,-.42,1.1],r1c:[2.1,1.35,.3],r2:[.92,.3,-.4,1.2],r2c:[.5,1.0,2.3]}};
function cevre(t){if(TEMA===t)return;TEMA=t;for(const k in ME)ME[k].s.a=[];hedef='s';tohum(4242);const[z,l]=t.split('|'),lig=+l,kb=z==='toprak',c=hx;
 obj('duz',0,0,60,900,1,900,[1,1,1],5);
 if(z==='sahne'){for(let i=-4;i<=4;i++){const x=i*9.5,Z=-26-abs(i)*-1.6,Y=15+rs()*1.5;limb([x,0,Z],.16,[x,Y,Z],.12,hx('#0d1a33'));for(let a=0;a<4;a++)for(let b=0;b<3;b++)obj('kutu',x+(a-1.5)*.95,Y+b*.85,Z,.72,.6,.2,[1,.97,.9],8)}hedef='d';for(const k in ME){const s=ME[k].s;s.c=s.a.length/ME[k].st;gl.bindBuffer(gl.ARRAY_BUFFER,s.b);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(s.a),gl.STATIC_DRAW);s.a=[]}return}
 // reklam panoları
 const rk=[['#0d3a42','#ffd034'],['#ffd034','#0d3a42'],['#f4efe6','#b5381c'],['#b5381c','#fff6ec'],['#1f5fa8','#ffffff'],['#f4efe6','#0c6b4a']];
 for(let i=0;i<9;i++){const x=(i-4)*7.6;if(kb&&(i===2||i===7))continue;const[r,y]=rk[i%6];obj('kutu',x,.8,-3.2,7.3,1.5,.12,c('#5b4a3c'),0);obj('levha',x,.08,-3.12,7.2,1.42,1,c(r),6,c(y),i%8)}
 if(kb){ // tel örgü, taş tribün, mahalle
  for(let i=-9;i<=9;i++){limb([i*4,0,-4.6],.07,[i*4,4.4,-4.6],.07,c('#6c7a78'));}for(const h of[1.5,2.9,4.4])limb([-36,h,-4.6],.04,[36,h,-4.6],.04,c('#7d8b88'));
  for(let i=0;i<4;i++)obj('kutu',0,.35+i*.35,-7.2-i*1.25,46,.7+i*.7,1.25,c(i&1?'#a9a093':'#b9b0a1'),0);
  for(let i=0;i<74;i++){const r=floor(rs()*4);seyirci((rs()-.5)*44,.72+r*.7,-7.1-r*1.25,1)}
  const bc=['#d9a779','#c9785a','#e3c79a','#b9c4b6','#d98e6c','#e8d6b8','#a9b7bd','#cf9b86'];let x=-74;while(x<74){const w=7+rs()*7,h=9+floor(rs()*5)*2.7,d=rs();obj('kutu',x+w/2,h/2,-29-d*7,w-.25,h,9,c(bc[floor(rs()*8)]),3,[rs(),0,0]);obj('kutu',x+w/2,h+.2,-29-d*7,w+.2,.4,9.4,c('#8a5a44'),0);if(rs()<.6)obj('kutu',x+w*.3,h+1,-27-d*7,1.6,1.5,1.6,c('#d8d2c6'),0);if(rs()<.5)limb([x+w*.7,h,-26-d*7],.05,[x+w*.7,h+2.4,-26-d*7],.05,c('#444444'));x+=w}
  for(const s of[-1,1])for(let i=0;i<5;i++){const zz=2+i*13+rs()*4;agac(s*(31+rs()*5),zz,1+rs()*.5)}for(let i=0;i<9;i++)agac(-40+i*10+rs()*4,-15-rs()*4,.75+rs()*.5);
  for(const s of[-1,1]){direk(s*27,-1,13,2)}
  // yedek kulübesi
  obj('kutu',-28,1.1,24,1.2,2.2,7,c('#e9e2d3'),0);obj('kutu',-27.3,2.3,24,3,.15,7.4,c('#0d3a42'),0)}
 else{const R0=[0,7,11,14,17][lig]||8;for(let i=0;i<R0;i++){obj('kutu',0,.6+i*.42,-7.5-i*1.1,64,1.2+i*.84,1.1,c(lig===7?(i&1?'#243356':'#2c3d66'):'#8e98a3'),0)}
  for(let i=0;i<R0;i++)for(let x=-31;x<31;x+=.95)if(rs()<.78&&lig<5)seyirci(x+rs()*.3,1.2+i*.84,-7.45-i*1.1,0);
  for(const s of[-1,1])for(let i=0;i<min(6,R0);i++){obj('kutu',s*(34+i*1.1),.6+i*.42,22,1.1,1.2+i*.84,64,c(lig===7?(i&1?'#243356':'#2c3d66'):'#8e98a3'),0);for(let z=-8;z<30;z+=1.05)if(rs()<.7&&lig<5)seyirci(s*(33.95+i*1.1),1.2+i*.84,z,0)}
  const ty=1.6+R0*.84+5,tz=-8-R0*1.1;obj('kutu',0,ty,tz+3,66,.35,9,c('#e9edf0'),0);obj('kutu',0,ty-.6,tz+7.5,66,.9,.2,c('#0d3a42'),0);for(let i=-3;i<=3;i++)limb([i*10,0,tz-.6],.22,[i*10,ty,tz-.6],.22,c('#cfd6da'));
  for(const s of[-1,1]){direk(s*37,-9,24,4);direk(s*37,40,24,4)}
  let x=-90;while(x<90){const w=9+rs()*9,h=14+floor(rs()*7)*2.7;obj('kutu',x+w/2,h/2,-58-rs()*8,w-.5,h,9,c(['#8896a5','#a08d85','#b7a796'][floor(rs()*3)]),3,[rs(),0,0]);x+=w}}
 hedef='d';for(const k in ME){const s=ME[k].s;s.c=s.a.length/ME[k].st;gl.bindBuffer(gl.ARRAY_BUFFER,s.b);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(s.a),gl.STATIC_DRAW);s.a=[]}}
const TEN=['#e2ac86','#c98d66','#d9a07a','#a86f4c','#e8b893'],SAC=['#241610','#1a1210','#40291c','#6a4427','#151214'];
function seyirci(x,y,z,k){const r=['#ffd034','#0d3a42','#ffd034','#e8e2d6','#a83c1c','#3b4a63','#5d6b4c','#ffd034'][floor(rs()*8)];obj('govdeL',x,y-.1,z,2.2,1.25,1.7,hx(r),7);if(rs()<.3){const q=rs()<.5?1:-1;obj('govdeL',x+q*.42,y+.75,z+.05,.62,1.05,.62,hx(r),7)}obj('kureL',x,y+1.42,z,.23,.28,.24,hx(TEN[floor(rs()*5)]),7);obj('kureL',x,y+1.5,z-.05,.265,.27,.27,hx(SAC[floor(rs()*5)]),7)}
function agac(x,z,s){const c=['#4d6b2c','#5d7a30','#3f5c2a'][floor(rs()*3)];limb([x,0,z],.28*s,[x,3*s,z],.2*s,hx('#5a3b26'));for(let i=0;i<5;i++){const a=i*1.3+rs(),r=i?1.35*s:0;obj('kure',x+cos(a)*r,(4.1+(i%3)*.75)*s,z+sin(a)*r,1.75*s,1.5*s,1.7*s,hx(c),0)}}
function direk(x,z,h,n){limb([x,0,z],.2,[x,h,z],.13,hx('#4b5a60'));for(let i=0;i<n;i++)for(let j=0;j<2;j++){const X=x+(i-(n-1)/2)*1.1,Y=h+j*.95;obj('kutu',X,Y,z,.95,.8,.3,hx('#38454a'),0);obj('kutu',X,Y,z+.17,.76,.62,.08,[1,.95,.78],8)}}

/* ---- Görünüm: kare başına çizim komutları ---- */
const kam={p:[0,20,60],t:[0,0,20],f:46,hazir:false};let C=null,VW=1,VH=1,sarsinti=0,JP=0,ag=null,par=[];
const X=x=>x-20,ZS=1.2;
const tri=(a,b,c,k,ka=k,kb=k)=>{TR.a.push(...a,...k,...b,...ka,...c,...kb)};
const seg=(a,b,w,k,duz)=>{const d=sub(b,a),s=duz?nor([d[2],0,-d[0]]):nor(crs(d,sub(C.e,a))),h=[s[0]*w/2,s[1]*w/2,s[2]*w/2],p=add(a,h),q=sub(a,h),r=add(b,h),t=sub(b,h);TR.a.push(...p,...k,...q,...k,...r,...k,...r,...k,...q,...k,...t,...k)};
const rk=(h,a=1)=>[parseInt(h.slice(1,3),16)/255,parseInt(h.slice(3,5),16)/255,parseInt(h.slice(5,7),16)/255,a];
const leke=(x,z,r,a,y=.03)=>{const k=[.05,.02,.02,a],o=[.05,.02,.02,0];for(let i=0;i<12;i++){const p=i/12*2*PI,q=(i+1)/12*2*PI;tri([x,y,z],[x+cos(p)*r,y,z+sin(p)*r],[x+cos(q)*r,y,z+sin(q)*r],k,o,o)}};
const V={t:0,
 halka(x,y,r,h,w=.16,a=1){const k=rk(h,a),n=36;for(let i=0;i<n;i++){const p=i/n*2*PI,q=(i+1)/n*2*PI;seg([X(x)+cos(p)*r,.06,y+sin(p)*r],[X(x)+cos(q)*r,.06,y+sin(q)*r],w,k,1)}},
 yay(x,y,r,h,w=.14,a=1){const k=rk(h,a);for(let i=0;i<24;i++){const p=PI+i/24*PI,q=PI+(i+1)/24*PI;seg([X(x)+cos(p)*r,.06,y+sin(p)*r],[X(x)+cos(q)*r,.06,y+sin(q)*r],w,k,1)}},
 cizgi(x,y,x2,y2,h,w=.14,a=1,kes=0){const k=rk(h,a),L=hypot(x2-x,y2-y);if(!kes)return seg([X(x),.055,y],[X(x2),.055,y2],w,k,1);for(let s=0;s<L;s+=kes*2){const u=s/L,q=min(1,(s+kes)/L);seg([X(x+(x2-x)*u),.055,y+(y2-y)*u],[X(x+(x2-x)*q),.055,y+(y2-y)*q],w,k,1)}},
 ok(x,y,x2,y2,h,a=1){this.cizgi(x,y,x2,y2,h,.16,a,.6);const d=nor([x2-x,0,y2-y]),s=[d[2],0,-d[0]],k=rk(h,a),e=[X(x2),.06,y2];tri(add(e,d,.9),add(e,s,.55),add(e,s,-.55),k)},
 /* yol: [x,y,z] noktaları; havadaysa yerdeki izi de çizilir */
 /* top bu dairenin içinde bir yere gider; dar ise yeşile, genişse beyaza döner */
 sapma(x,h,r,k){const n=40,z=6.02,cy=h*ZS+.22,c=r<.62?[.36,.95,.55,1]:[1,1,1,.95];for(let i=0;i<n;i++){const p=i/n*2*PI,q=(i+1)/n*2*PI,A=[X(x)+cos(p)*r,cy+sin(p)*r*.86,z],B=[X(x)+cos(q)*r,cy+sin(q)*r*.86,z];if(A[1]<.03&&B[1]<.03)continue;A[1]=Math.max(.03,A[1]);B[1]=Math.max(.03,B[1]);seg(A,B,.17,[.03,.05,.12,.8]);seg(A,B,.1,c)}},
 yol(P,hv,m){const W=.3,n=P.length-1,rn=i=>{const u=(i+.5)/n;if(m&&m.k)return m.k;if(!m)return[1,.8,.12,1];if(abs(u-m.c)<m.y)return m.v>=m.c-m.y?[.2,.95,.4,1]:[.2,.8,.38,.95];return u<m.v?[1,.8,.12,1]:[1,1,1,.55]};for(let k=0;k<2;k++)for(let i=0;i<n;i++){const a=P[i],b=P[i+1],w=W*mix(.7,1.1,i/n);if(hv){if(!k){if(i&1)seg([X(a[0]),.05,a[1]],[X(b[0]),.05,b[1]],.16,[.03,.1,.12,.5],1)}else seg([X(a[0]),.35+a[2]*ZS,a[1]],[X(b[0]),.35+b[2]*ZS,b[1]],w*.8,rn(i))}else if(!k)seg([X(a[0]),.05,a[1]],[X(b[0]),.05,b[1]],w+.12,[.03,.1,.12,1],1);else seg([X(a[0]),.065+(a[2]||0)*ZS,a[1]],[X(b[0]),.065+(b[2]||0)*ZS,b[1]],w,rn(i),1)}const e=P[n];if(m&&m.hed!=null){if(m.nr)this.sapma(e[0],m.hed,m.nr,m.k);return this.nisan(e[0],m.hed,m.nr)}if(m&&m.nr)this.halka(e[0],e[1],m.nr,'#ffffff',.22);else this.halka(e[0],e[1],.8,'#ffd034',.2);this.halka(e[0],e[1],.25,'#ffffff',.2)},
 /* kale düzleminde nişangâh */
 nisan(x,h,nr){const y=.22+h*ZS,z=6.12,n=28,R=(r,w,k)=>{for(let i=0;i<n;i++){const p=i/n*2*PI,q=(i+1)/n*2*PI;seg([X(x)+cos(p)*r,y+sin(p)*r,z],[X(x)+cos(q)*r,y+sin(q)*r,z],w,k)}};if(nr)return R(.11,.2,[1,.82,.12,1]);R(.62,.26,[.03,.1,.12,.75]);R(.62,.14,[1,.8,.12,1]);R(.1,.16,[1,1,1,1]);for(let i=0;i<4;i++){const a=i*PI/2,c=cos(a),s=sin(a);seg([X(x)+c*.62,y+s*.62,z],[X(x)+c*.95,y+s*.95,z],.12,[1,.8,.12,1])}},
 huni(x,y){obj('koni',X(x),0,y,.95,1.05,.95,hx('#ff5a1f'),10,[.95,.95,.92]);leke(X(x)+.1,y,.7,.4)},
 yazi3(x,y,h,w,H,slot,renk){obj('levha',X(x),h,y,w,H,1,hx(renk),6,[0,0,0],100+slot)},
 huzme(){for(let i=-4;i<=4;i++){const x=i*9.5,Z=-26+abs(i)*1.6,Y=16.5,s=sin(V.t*.25+i*1.7)*2.2,k=[.72,.84,1,.045],o=[.6,.75,1,0];for(let r=0;r<2;r++){const R=r?5.5:3.1,a=[.85,.92,1,r?.16:.38],b=[.8,.9,1,0];for(let q=0;q<18;q++){const p=q/18*2*PI,t=(q+1)/18*2*PI;tri([x,Y,Z+.4],[x+cos(p)*R,Y+sin(p)*R,Z+.4],[x+cos(t)*R,Y+sin(t)*R,Z+.4],a,b,b)}}tri([x-.6,Y,Z+1],[x+.6,Y,Z+1],[x*.35+s-5.5,0,20],k,k,o);tri([x+.6,Y,Z+1],[x*.35+s+5.5,0,20],[x*.35+s-5.5,0,20],k,o,o)}
  for(let i=0;i<46;i++){const a=i*2.399,x=((i*7.13+V.t*(.12+(i%5)*.04))%16)-8,y=((i*3.77+V.t*(.10+(i%3)*.05))%6),z=20+((i*5.3)%11),r=.012+(i%4)*.007,k=[1,.93,.75,.34],o=[1,.93,.75,0];for(let q=0;q<6;q++){const p=q/6*2*PI,t=(q+1)/6*2*PI,c=add(add([x,y,z],C.r,cos(p)*r),C.u,sin(p)*r),d=add(add([x,y,z],C.r,cos(t)*r),C.u,sin(t)*r);tri([x,y,z],c,d,k,o,o)}}},
 fon(x,y,h){obj('levha',X(x),0,y,16,12,1,hx(h),0)},
 /* cam hedef: neon çerçeve, içinde ışık süzülür */
 camHedef(x,y,r){const z=6.1,cx=X(x),n=40,P=(a,q)=>[cx+cos(a)*q,y+sin(a)*q,z],nb=.5+.5*sin(this.t*3.2);
  for(let i=0;i<n;i++){const a=i/n*2*PI,b=(i+1)/n*2*PI,g=u=>{const s=cos(u-this.t*.9);return[.62+.3*max(0,s),.86,1,.20+.22*max(0,s)**3]};tri([cx,y,z-.02],P(a,r),P(b,r),[.03,.10,.26,.62],[.03,.12,.32,.5],[.03,.12,.32,.5]);tri([cx,y,z],P(a,r),P(b,r),[.45,.8,1,.10],g(a),g(b))}
  const sw=((this.t*.45)%1.9-.45)*2*r;for(const[o,w]of[[0,.16],[.26,.06]]){const u=sw-r+o,v=u+w,H=q=>sqrt(max(0,r*r-q*q))*.97;if(abs(u)<r&&abs(v)<r){const k=[1,1,1,.5];tri([cx+u,y-H(u),z+.01],[cx+v,y-H(v),z+.01],[cx+u,y+H(u),z+.01],k);tri([cx+v,y-H(v),z+.01],[cx+v,y+H(v),z+.01],[cx+u,y+H(u),z+.01],k)}}
  const H=(q,w,k)=>{for(let i=0;i<n;i++)seg(P(i/n*2*PI,q),P((i+1)/n*2*PI,q),w,k)};H(r,.42,[1,.78,.1,.13+.07*nb]);H(r,.24,[1,.8,.12,.28]);H(r,.12,[1,.86,.2,1]);H(r,.045,[1,1,.85,1]);H(r*.58,.045,[1,1,1,.75]);H(r*.24,.09,[1,.8,.12,.95]);
  for(let i=0;i<4;i++){const a=i*PI/2+this.t*.5;seg(P(a,r*.68),P(a,r*.9),.05,[1,1,1,.85])}},
 /* çarpma noktasından ışınsal çatlak: her parça kendi hızı ve dönüşüyle uçar */
 camKir(x,y,r,hx_,hy_,v){const cx=X(x),h=[X(hx_)-cx,hy_-y],n=17,R=[.0,.17,.42,.72,1],an=[];for(let i=0;i<n;i++)an.push((i+random()*.62)/n*2*PI);const rim=a=>{const dx=cos(a),dy=sin(a),b=h[0]*dx+h[1]*dy;return-b+sqrt(max(0,b*b+r*r-h[0]**2-h[1]**2))},jt=R.map(()=>an.map(()=>1+(random()-.5)*.24));
  const nk=(i,q)=>{const a=an[i%n],l=rim(a)*(q===0?0:q===4?1:R[q]*jt[q][i%n]);return[cx+h[0]+cos(a)*l,y+h[1]+sin(a)*l]};this.kirik=this.kirik||[];
  for(let q=0;q<4;q++)for(let i=0;i<n;i++){const V4=q?[nk(i,q),nk(i+1,q),nk(i+1,q+1),nk(i,q+1)]:[nk(i,0),nk(i+1,1),nk(i,1)],c=[V4.reduce((a,p)=>a+p[0],0)/V4.length,V4.reduce((a,p)=>a+p[1],0)/V4.length],d=hypot(c[0]-cx-h[0],c[1]-y-h[1]),g=Math.exp(-d*1.5),u=nor([c[0]-cx-h[0],c[1]-y-h[1],.001]);
   this.kirik.push({p:[c[0],c[1],6.1],w:V4.map(p=>[p[0]-c[0],p[1]-c[1],0]),v:[u[0]*(1.2+4.6*g)*(.5+random()),u[1]*(1.2+4*g)*(.5+random())+1.1*random(),-(1+min(12,v*.42)*g)*(.4+random()*.8)+(random()<.28?3.4*random():0)],ek:nor([random()-.5,random()-.5,random()-.5]),a:0,h:(random()-.5)*(5+16*g),t:0,o:2.6+random()*.9,g:.02+d*.035})}
  this.halk={x:cx+h[0],y:y+h[1],t:0};for(let i=0;i<46;i++){const a=random()*2*PI,s=2+random()*7;par.push({p:[cx+h[0],y+h[1],6.15],v:[cos(a)*s,sin(a)*s+1,(random()-.35)*5],o:.5+random()*.6,t:0,r:.035+random()*.05,k:random()<.35?[1,.85,.3]:[.85,.96,1],kf:1,f:random()*6})}sarsinti=.22},
 camCiz(dt){const K=this.kirik;if(this.halk){const q=this.halk;q.t+=dt;const u=q.t/.32;if(u<1){for(const[w,a]of[[.5,.25],[.16,.9]])for(let i=0;i<32;i++){const p=i/32*2*PI,t=(i+1)/32*2*PI,R=.2+2.6*u**.6;seg([q.x+cos(p)*R,q.y+sin(p)*R,6.2],[q.x+cos(t)*R,q.y+sin(t)*R,6.2],w*(1-u),[1,.95,.7,a*(1-u)])}for(let i=0;i<10;i++){const p=i/10*2*PI,t=(i+1)/10*2*PI,R=1.5*(1-u);tri([q.x,q.y,6.25],[q.x+cos(p)*R,q.y+sin(p)*R,6.25],[q.x+cos(t)*R,q.y+sin(t)*R,6.25],[1,1,1,.9*(1-u)],[1,.95,.6,0],[1,.95,.6,0])}}else this.halk=null}
  if(!K||!K.length)return;const L=nor([.4,.75,.6]);for(const s of K){s.t+=dt;if(s.t>s.g){s.v[1]-=9.8*1.45*dt;s.p=add(s.p,s.v,dt);s.a+=s.h*dt;if(s.p[1]<.05&&s.v[1]<0){s.p[1]=.05;s.v[1]*=-.24;s.v[0]*=.55;s.v[2]*=.55;s.h*=.4;if(abs(s.v[1])<.5){s.v[1]=0;s.h=0}}if(s.p[2]<3.7&&s.v[2]<0){s.p[2]=3.7;s.v[2]*=-.15;s.v[0]*=.6}}
   const c=cos(s.a),q=sin(s.a),e=s.ek,D=v=>{const d=dot(e,v),r=crs(e,v);return[v[0]*c+r[0]*q+e[0]*d*(1-c),v[1]*c+r[1]*q+e[1]*d*(1-c),v[2]*c+r[2]*q+e[2]*d*(1-c)]},W=s.w.map(v=>add(s.p,D(v))),N=D([0,0,1]),pr=abs(dot(N,L))**10,f=min(1,(s.o-s.t)*1.8);if(f<=0)continue;const k=[mix(.55,1,pr),mix(.82,1,pr),1,(.30+.65*pr)*f],k2=[mix(.75,1,pr),mix(.93,1,pr),1,(.16+.5*pr)*f];
   for(let i=1;i<W.length-1;i++)tri(W[0],W[i],W[i+1],k,k2,k);for(let i=0;i<W.length;i++)seg(W[i],W[(i+1)%W.length],.018,[.95,1,1,.8*f])}
  this.kirik=K.filter(s=>s.t<s.o)},
 panel(x,w,y){obj('levha',X(x),.12,y,w,3.2,1,hx('#ffd034'),9,hx('#b5281c'))},
 top(b){const r=.135*(this.os||1.5),x=X(b.x),y=r+(b.z||0)*ZS,z=b.y,B=this.B||(this.B={x,z,X:[1,0,0],Y:[0,1,0],Z:[0,0,1]});let dx=x-B.x,dz=z-B.z,l=hypot(dx,dz);if(l>6)l=0;if(l>1e-3){const a=[dz/l,0,-dx/l],t=l/r,c=cos(t),s=sin(t);for(const k of['X','Y','Z']){const v=B[k],q=dot(a,v),r=crs(a,v);B[k]=nor([v[0]*c+r[0]*s+a[0]*q*(1-c),v[1]*c+r[1]*s+a[1]*q*(1-c),v[2]*c+r[2]*s+a[2]*q*(1-c)])}}B.x=x;B.z=z;const S=v=>[v[0]*r,v[1]*r,v[2]*r];mesh('topm',S(B.X),S(B.Y),S(B.Z),[x,y,z],[1,1,1],2);leke(x,z,r*1.5,.55);
  this.iz=this.iz||[];this.iz.push([x,y,z]);if(this.iz.length>13)this.iz.shift();if(l>.22)for(let i=1;i<this.iz.length;i++){const a=this.iz[i-1],b=this.iz[i];if(hypot(...sub(a,b))<3)seg(a,b,r*1.5*i/13,[...(this.izr||[1,1,1]),(this.izr?.75:.4)*i/13])}},
 isaret(x,y,yk=(this.os||1.5)*1.95+.55){const q=yk+sin(this.t*4)*.14,z=y;tri([X(x)-.27,q+.4,z],[X(x)+.27,q+.4,z],[X(x),q,z],[1,.82,.2,1]);this.halka(x,y,1.05,'#ffd034',.13,.95)},
 toz(x,y,n=9,r){for(let i=0;i<n;i++){const a=random()*2*PI,s=1+random()*2.6;par.push({p:[X(x),.1,y],v:[cos(a)*s,.8+random()*1.9,sin(a)*s],o:.5+random()*.35,t:0,r:.25+random()*.35,k:r||(TEMA&&TEMA[0]==='t'?[.86,.55,.36]:[.35,.55,.2])})}},
 konfeti(){const R=[[1,.82,.2],[.05,.35,.4],[1,1,1],[.85,.3,.15]];for(let i=0;i<90;i++)par.push({p:[(random()-.5)*20,6+random()*5,4+random()*6],v:[(random()-.5)*4,random()*3,(random()-.5)*4],o:2+random()*1.2,t:0,r:.17,k:R[i%4],kf:1,f:random()*6})},
 file(x,y,z){ag=ag||agKur();ag.top=[X(x),y,z];ag.t=0},agVur(x,y,z,k){ag=ag||agKur();const p=ag.p,o=ag.o;x=X(x);for(let i=0;i<ag.N;i++){if(ag.s[i])continue;const j=i*3,e=Math.exp(-((p[j]-x)**2+(p[j+1]-y)**2+(p[j+2]-z)**2*.6)/1.6);o[j+2]+=k*.0011*e;o[j+1]-=k*.0003*e}},direkVur(g,ust){sars={t:0,g,ust}},golOldu(){sarsinti=.35;JP=2.6;this.konfeti()},
 kale(){const w=5.3,h=3.54,d=2.6,y=6,b=hx('#f6f6f2'),r=.09;let ox=0,oy=0;if(sars){sars.t+=V.dt||0;const k=Math.exp(-sars.t*4.5)*sin(sars.t*62);ox=sars.ust?0:k*.07*sars.g;oy=sars.ust?k*.09:0;if(sars.t>1.4)sars=null}
  limb([-w,0,y],r,[-w+ox,h+oy,y],r,b);limb([w,0,y],r,[w+ox,h+oy,y],r,b);limb([-w+ox,h+oy,y],r,[w+ox,h+oy,y],r,b);const g=hx('#9aa3a4');for(const s of[-1,1]){limb([s*w+ox,h+oy,y],.045,[s*w+ox,h+oy,y-.9],.045,g);limb([s*w+ox,h+oy,y-.9],.045,[s*w,0,y-d],.045,g)}limb([-w,.03,y-d],.045,[w,.03,y-d],.045,g);
  ag=ag||agKur();agAdim(min(.034,V.dt||0),ox,oy);const P=ag.p,k=[1,1,1,.62],kk=[1,1,1,.5];for(const[i,j,,l]of ag.b)if(l)seg([P[i*3],P[i*3+1],P[i*3+2]],[P[j*3],P[j*3+1],P[j*3+2]],.03,l>1?kk:k)},
 agac(x,y,s){const o=[x*7.3%1];tohum(floor(abs(x*31))+7);agac(x-20,y,s)},
 /* Oyuncu. o: klip (yoksa yer hareketi), an (klip saniyesi), ayna, hiz (m/sn), yon, i (yüz/saç), no, kim (kimlik) */
 adam(p,k,o={}){o={i:0,...o};const s=(o.s||V.os||1.5)*(1+((o.i*7)%5-2)*.012),A=canlan(p,o,s,V.dt||0),K=kemik(A,p.x,p.y,s,o,V.bak),i=o.i,uz=hypot(X(p.x)-C.e[0],s-C.e[1],p.y-C.e[2]);
  CZ.push({K,l:uz>24*(46/kam.f)?1:0,sac:[0,1,0,2,1][i%5],re:new Float32Array([...hx(TEN[i%5]),...hx(k.kl?k.f:TEN[i%5]),...hx(k.kl?'#f2f2ee':TEN[i%5]),...hx(k.f),...hx(k.s),...hx(k.c||k.f),...hx(k.k||'#1b1b1e'),...hx(SAC[(i*3+(o.no||0))%5]),...hx(['#4a2c17','#2f4a3a','#3a2413','#5b6f86','#2a1a10'][i%5])]),yk:new Float32Array([...hx(k.y||k.s),(k.ad?1000:0)+(k.cz?100:0)+(o.no||0)])});
  leke(X(p.x),p.y,.95*s/1.5,.42);return A}
};
/* ---- Kamera ---- */
let PT=0,PB=0;const TAN=()=>Math.tan(kam.f*PI/360);
function baz(e,t){const f=nor(sub(t,e)),r=nor(crs(f,[0,1,0])),u=crs(r,f);return{e,f,r,u}}
/* noktaları [x,y,h] kadraja sığdırır */
function sigdir(P,egim,o={}){const a=egim*PI/180,f=[0,-sin(a),-cos(a)],r=[1,0,0],u=[0,cos(a),-sin(a)],ty=TAN(),tx=ty*VW/VH,mt=PT+(o.ust??.1)*(PT?.55:1),mb=PB+(o.alt??.1)*(PB?.7:1),my=o.yan??.1;const Q=P.map(p=>{const w=[X(p[0]),p[2]||0,p[1]];return[dot(w,r),dot(w,u),dot(w,f)]});let cx=0,cy=0,D=40;
 /* dikeyde izinli bant [-1+2mb, 1-2mt]; bant ortası ekran ortasından kayıksa düzlem kaydırılır */
 const or=mb-mt,ha=ty*Math.max(.08,1-mt-mb),ax=tx*(1-my*2),M=f=>max(...Q.map(f)),qy=q=>q[1]-or*ty*q[2],A=M(q=>q[0]/ax-q[2]),B=M(q=>-q[0]/ax-q[2]),E=M(q=>qy(q)/ha-q[2]),G=M(q=>-qy(q)/ha-q[2]);
 D=max((A+B)/2,(E+G)/2,o.enaz||0);cx=(B<A?1:1)*ax*(A-B)/2;cy=ha*(E-G)/2-or*ty*D;
 const e=[r[0]*cx+u[0]*cy-f[0]*D,u[1]*cy-f[1]*D,u[2]*cy-f[2]*D];return{e,t:add(e,f,10),D}}
function kamera(h,dt,hiz=5){if(!kam.hazir||hiz>90){kam.p=h.e;kam.t=h.t;kam.hazir=true}else{const k=1-Math.exp(-hiz*dt);kam.p=kam.p.map((v,i)=>mix(v,h.e[i],k));kam.t=kam.t.map((v,i)=>mix(v,h.t[i],k))}C=baz(kam.p,kam.t);V.os=V.kaleVar?1.45:1.45+cl(((h.D||24)-28)/28,0,1)*.3}
function yere(cx,cy){const ty=TAN(),x=(cx/VW*2-1)*ty*VW/VH,y=(1-cy/VH*2)*ty,d=add(add(C.f,C.r,x),C.u,y);let t=d[1]<-.02?-C.e[1]/d[1]:200;t=min(t,200);const p=add(C.e,d,t);return{x:p[0]+20,y:max(1.2,p[2])}}
function ekran(x,y,z=0){const v=sub([X(x),z,y],C.e),d=dot(v,C.f),ty=TAN();return[(dot(v,C.r)/d/ty*VH/VW+1)/2*VW,(1-dot(v,C.u)/d/ty)/2*VH]}
/* ---- Kare ---- */
function basla(tema,dt=0){V.dt=dt;CZ.length=0;if(gl.isContextLost())return;cevre(tema);for(const k in ME)ME[k].d.a.length=0;TR.a.length=0}
function U(P,S){const u=P.u;gl.uniformMatrix4fv(u.VP,false,S.VP);gl.uniformMatrix4fv(u.SVP,false,S.SVP);if(u.EYE)gl.uniform3fv(u.EYE,S.e);if(u.SUN)gl.uniform3fv(u.SUN,S.sun);if(u.SUNC)gl.uniform3fv(u.SUNC,S.p.sc);if(u.SKYC)gl.uniform3fv(u.SKYC,S.p.sky);if(u.GRC)gl.uniform3fv(u.GRC,S.p.gr);if(u.FOGC)gl.uniform3fv(u.FOGC,hx(S.p.fog));gl.uniform1f(u.FOGD,S.p.fd);gl.uniform1f(u.TIME,V.t);gl.uniform1f(u.JUMP,S.j);gl.uniform1f(u.NIGHT,S.n);gl.uniform1i(u.GOLGE,S.g);gl.uniform1i(u.MODE,S.m);gl.uniform1f(u.KAY,S.k);gl.uniform1f(u.CIM,S.c);gl.uniform3fv(u.GA,S.GA);gl.uniform3fv(u.GB,S.GB);gl.uniform1i(u.SH,0);gl.uniform1i(u.NOI,1);gl.uniform1i(u.ATL,2);if(u.DOK){gl.uniform1i(u.DOK,3)}if(u.R1){const r=S.p.r1||[-.6,.35,-.72,.55],q=S.p.r2||[.75,.25,-.6,.35];gl.uniform4f(u.R1,...nor(r),r[3]);gl.uniform4f(u.R2,...nor(q),q[3]);gl.uniform3fv(u.R1C,S.p.r1c||S.p.sky);gl.uniform3fv(u.R2C,S.p.r2c||S.p.sky)}}
function bitir(dt,o={}){if(gl.isContextLost())return;V.t+=dt;sarsinti=max(0,sarsinti-dt);JP=max(0,JP-dt);
 for(const q of par){q.t+=dt;q.v[1]-=(q.kf?2.4:5)*dt;if(q.kf){q.v[1]=max(q.v[1],-2.2);q.p[0]+=sin(V.t*5+q.f)*dt}q.p=add(q.p,q.v,dt);if(q.p[1]<.05)q.p[1]=.05;const u=1-q.t/q.o,r=q.kf?q.r:q.r*(1+q.t*3),k=[...q.k,q.kf?min(1,u*3):u*.5],z=q.kf?k:[...q.k,0];if(q.kf){const c=cos(V.t*9+q.f);const a=[C.r[0]*r,0,C.r[2]*r],b=[0,r*c,r*.4];tri(add(q.p,a),add(q.p,b),sub(q.p,a),k);tri(sub(q.p,a),sub(q.p,b),add(q.p,a),k)}else for(let i=0;i<8;i++){const a=i/4*PI,b=(i+1)/4*PI,g=t=>add(add(q.p,C.r,cos(t)*r),C.u,sin(t)*r);tri(q.p,g(a),g(b),k,z,z)}}par=par.filter(q=>q.t<q.o);
 const[z,l]=TEMA.split('|'),sn=z==='sahne',n=sn||z==='cim'&&+l>=2,p=sn?PAL.sahne:l==='7'?PAL.idman:n?PAL.gece:PAL.aksam,sun=nor(p.sun);let E=C.e;if(sarsinti>0)E=add(E,C.r,sin(V.t*70)*sarsinti*.35);
 const ty=TAN(),as=VW/VH,nr=.5,fr=260,Pm=new Float32Array([1/(ty*as),0,0,0,0,1/ty,0,0,0,0,-(fr+nr)/(fr-nr),-1,0,0,-2*fr*nr/(fr-nr),0]),lk=(e,b)=>new Float32Array([b.r[0],b.u[0],-b.f[0],0,b.r[1],b.u[1],-b.f[1],0,b.r[2],b.u[2],-b.f[2],0,-dot(b.r,e),-dot(b.u,e),dot(b.f,e),1]);
 const mr=o.merkez||[0,0,24],sr=o.yari||30,se=add(mr,sun,60),sb=baz(se,mr),So=new Float32Array([1/sr,0,0,0,0,1/sr,0,0,0,0,-2/119,0,0,0,-121/119,1]);
 const S={VP:mul(Pm,lk(E,C)),SVP:mul(So,lk(se,sb)),e:E,sun,p,n:n?1:0,j:JP>0?min(1,JP):0,m:o.mod||0,k:o.kay||0,c:z==='toprak'?0:1,GA:hx(sn?'#1d4a2e':z==='cim'?(n?'#2f6636':'#4b7434'):'#97553a'),GB:hx(sn?'#245637':z==='cim'?(n?'#3c783e':'#5b863d'):'#ad7152')};
 for(const k in ME){const d=ME[k].d;d.c=d.a.length/ME[k].st;if(d.c){gl.bindBuffer(gl.ARRAY_BUFFER,d.b);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(d.a),gl.DYNAMIC_DRAW)}}
 const hep=(pm,pl,g)=>{S.g=g;for(const k in ME){const m=ME[k],P=m.L?pl:pm;if(g&&(k==='duz'||k.endsWith('L')))continue;gl.useProgram(P.p);U(P,S);for(const h of['s','d'])if(m[h].c){gl.bindVertexArray(m[h].va);gl.drawElementsInstanced(gl.TRIANGLES,m.n,gl.UNSIGNED_SHORT,0,m[h].c)}}
  if(CZ.length){const P=g?PR.sh:PR.h,u=P.u;gl.useProgram(P.p);U(P,S);for(const c of CZ){gl.uniform4fv(u['K[0]'],c.K);if(!g){gl.uniform3fv(u['RE[0]'],c.re);gl.uniform4fv(u.YK,c.yk)}const L=HM[g?1:c.l];for(const m of[L[0],L[1+c.sac]]){gl.bindVertexArray(m.va);gl.drawElements(gl.TRIANGLES,m.n,gl.UNSIGNED_SHORT,0)}}}};
 gl.enable(gl.DEPTH_TEST);gl.disable(gl.BLEND);gl.depthMask(true);
 gl.activeTexture(gl.TEXTURE0);gl.bindTexture(gl.TEXTURE_2D,null);gl.bindFramebuffer(gl.FRAMEBUFFER,FB);gl.viewport(0,0,SZ,SZ);gl.clear(gl.DEPTH_BUFFER_BIT);gl.enable(gl.POLYGON_OFFSET_FILL);gl.polygonOffset(1.5,3);hep(PR.sm,PR.sl,1);gl.disable(gl.POLYGON_OFFSET_FILL);
 gl.bindFramebuffer(gl.FRAMEBUFFER,null);gl.viewport(0,0,cv.width,cv.height);gl.clear(gl.DEPTH_BUFFER_BIT|gl.COLOR_BUFFER_BIT);gl.bindTexture(gl.TEXTURE_2D,TX.s);gl.activeTexture(gl.TEXTURE1);gl.bindTexture(gl.TEXTURE_2D,TX.n);gl.activeTexture(gl.TEXTURE2);gl.bindTexture(gl.TEXTURE_2D,TX.a);gl.activeTexture(gl.TEXTURE3);gl.bindTexture(gl.TEXTURE_2D,TX.d);
 gl.enable(gl.SAMPLE_ALPHA_TO_COVERAGE);hep(PR.m,PR.l,0);gl.disable(gl.SAMPLE_ALPHA_TO_COVERAGE);
 gl.depthFunc(gl.LEQUAL);gl.useProgram(PR.k.p);{const u=PR.k.u;gl.uniform3fv(u.CF,C.f);gl.uniform3fv(u.CR,C.r.map(v=>v*ty*as));gl.uniform3fv(u.CU,C.u.map(v=>v*ty));gl.uniform3fv(u.S1,hx(p.S1));gl.uniform3fv(u.S2,hx(p.S2));gl.uniform3fv(u.S3,hx(p.S3));gl.uniform1f(u.NIGHT,S.n)}gl.bindVertexArray(BOS);gl.drawArrays(gl.TRIANGLES,0,3);gl.depthFunc(gl.LESS);
 if(TR.a.length){gl.enable(gl.BLEND);gl.blendFunc(gl.SRC_ALPHA,gl.ONE_MINUS_SRC_ALPHA);gl.depthMask(false);gl.useProgram(PR.t.p);gl.uniformMatrix4fv(PR.t.u.VP,false,S.VP);gl.bindVertexArray(TR.va);gl.bindBuffer(gl.ARRAY_BUFFER,TR.b);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(TR.a),gl.DYNAMIC_DRAW);gl.drawArrays(gl.TRIANGLES,0,TR.a.length/7);gl.depthMask(true)}gl.bindVertexArray(null)}
/* klibin t anında omuzların köke göre yeri (dünya ölçeği, yüz +z'ye bakarken) ve kolun boyu */
function omuz(ad,t,ayna,s){const Q=ornek(ad,t,new Float32Array(67),ayna),mt=i=>{const x=Q[i*4],y=Q[i*4+1],z=Q[i*4+2],w=Q[i*4+3];return[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w),2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w),2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]};let p=[0,Q[65],0];for(const[a,b]of[[0,1],[1,2]])p=add(p,m3(mt(a),sub(RP[b],RP[a])));const M=mt(2),a=add(p,m3(M,sub(RP[4],RP[2]))),b=add(p,m3(M,sub(RP[7],RP[2]))),L=hypot(...sub(RP[5],RP[4]))+hypot(...sub(RP[6],RP[5]))+.07;return{x:(a[0]+b[0])/2*s,y:(a[1]+b[1])/2*s,z:(a[2]+b[2])/2*s,L:L*s}}
/* vuruş: temas anında ayak topta olacak şekilde kökün yeri. yw: vuruş yönü */
const vurYer=(b,yw,t,ad='sut',s=V.os||1.5)=>{const k=KL[ad],c=cos(yw),n=sin(yw),R=(x,z)=>[(x*c+z*n)*s,(z*c-x*n)*s],a=R(k.ax,k.az),m=klipYer(ad,t),d=R(m[0],m[1]);return{x:b[0]-a[0]+d[0],y:b[1]-a[1]+d[1]}};
/* ekrandaki nokta kale düzleminde nereye düşer: x ve yerden yükseklik. Zemin daha önce kesiliyorsa null */
function kaleye(cx,cy){const ty=TAN(),x=(cx/VW*2-1)*ty*VW/VH,y=(1-cy/VH*2)*ty,d=add(add(C.f,C.r,x),C.u,y);if(d[2]>-.02)return null;const t=(6-C.e[2])/d[2],p=add(C.e,d,t);return p[1]<0?null:{x:p[0]+20,h:max(0,(p[1]-.22)/ZS)}}
window.G3={omuz,isim,kaleye,vurYer,don,KL,klipYer,pay(a,b){PT=a;PB=b},kur,V,kam,sigdir,kamera,yere,ekran,basla,bitir,atlasYukle,boy(w,h,d){VW=w;VH=h;cv.width=Math.round(w*d);cv.height=Math.round(h*d)},sifir(){kam.hazir=false;V.iz=[];V.B=null;V.kirik=[];V.halk=null;ag=null;par=[];JP=0;sarsinti=0},get ok(){return OK},baz};
})();
