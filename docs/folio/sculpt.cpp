#include <bits/stdc++.h>
#include <zlib.h>
using namespace std;
extern "C" size_t WebPEncodeRGBA(const unsigned char*,int,int,int,float,unsigned char**);
constexpr int W=1536,H=1024, N=W*H;
using uc=unsigned char;
struct RGB{uc r,g,b;};
struct RGBA{uc r,g,b,a;};
RGB pixels[N]; RGBA atlas[N];
bool mask[N], seen[N];
int dista[N], labels[N];
int id;
string stem;
struct Rect{int x,y,r,b;};
vector<Rect> areas;
void row(int y,int b,vector<int> split){
 int x=0; for(int e:split){areas.push_back({x,y,e,b});x=e;}
 if(x<W)areas.push_back({x,y,W,b});
}
void grid(int cols,int rows){
 for(int i=0;i<rows;i++){
  vector<int> v;
  for(int j=1;j<cols;j++)v.push_back(j*W/cols);
  row(i*H/rows,(i+1)*H/rows,v);
 }
}
void layout(){
 areas.clear();
 switch(id){
 case 5: row(0,464,{545,1010}); row(464,H,{525,961});break;
 case 6: row(0,395,{523,983});row(395,757,{492,963});row(757,H,{268,502,711,850,1084,1333});break;
 case 7: areas={{0,0,1074,1024},{1055,0,1536,470},{1082,470,1536,1024}};break;
 case 8:row(0,327,{727,1142});row(327,605,{726,1142});row(605,H,{736,1142});break;
 case 9:row(0,344,{541,1030});row(344,664,{549,986});row(664,H,{483,962});break;
 case 10:case 15:case 17: grid(4,2);break;
 case 11:row(0,485,{537,1036});row(485,H,{515,1014});break;
 case 12:row(0,474,{665,1067});row(474,H,{511,1008});break;
 case 13:row(0,481,{400,754,1149});row(481,H,{356,700,1051});break;
 case 14:row(0,301,{536,1015});row(301,638,{558,1018});row(638,H,{527,1015});break;
 case 16:row(0,262,{511,1018});row(262,641,{574,1035});row(641,H,{539,1026});break;
 case 18:case 23:case 24:case 25:case 28:grid(3,2);break;
 case 19:row(0,500,{499,1027});areas.insert(areas.end(),{{0,500,482,1024},{482,500,985,1024},{986,520,1205,757},{1180,504,1320,750},{1320,532,1536,799},{986,754,1277,1024},{1277,788,1536,1024}});break;
 case 20:row(0,297,{510,990});row(297,644,{510,1009});row(644,H,{510,1009});break;
 case 21:row(0,506,{367,719,1149});row(506,H,{375,739,1149});break;
 case 22:row(0,336,{509,1024});row(336,662,{496,1012});row(662,H,{489,1026});break;
 case 26:row(0,338,{213,393,574,785,959,1157,1341});row(338,648,{203,393,562,767,951,1156,1348});row(648,H,{212,385,568,774,959,1156,1341});break;
 case 27:row(0,500,{526,1027});areas.insert(areas.end(),{{0,500,528,1024},{528,500,1023,1024},{1023,548,1167,841},{1160,501,1377,784},{1084,785,1276,1024},{1277,677,1411,1024},{1376,511,1536,853}});break;
 }
}
void classify(){
 memset(seen,0,sizeof(seen));memset(labels,0,sizeof(labels));
 for(int i=0;i<N;i++){
  auto [r,g,b]=pixels[i];int a=g-r,c=b-g;
  bool bg= a>=1 && a<=25 && c>=15 && c<=46 && r<=(id==5?147:111) && c>.93*a && c<3.8*a+11;
  if(r<37&&g<51&&c>=12&&a>3&&a<22&&c<41)bg=true;
  if(a>=-4&&a<20&&c>=18&&c<38&&r<115)bg=true;
  mask[i]=!bg;
 }
 // Suppress soft cast-light pools: they live on the studio floor,
 // whereas in the game these are emitted onto the actual paving.
 for(int y=3;y<H-3;y++)for(int x=3;x<W-3;x++){
  int n=y*W+x;
  if(!mask[n])continue;
  auto p=pixels[n]; if(p.g>158||p.r>218||p.b>173||int(p.b)<p.g-36||p.r<p.g-35)continue;
  int diff=0;
  for(int k:{-3,3,-3*W,3*W}){auto d=pixels[n+k];diff=max(diff,abs(d.r-p.r)+abs(d.g-p.g)+abs(d.b-p.b));}
  if(diff<12&&p.r>40)mask[n]=false;
 }
 // Filter connected components. Preserve open spaces inside the outline.
 vector<int> q;
 for(int k=0;k<N;k++){
  if(seen[k])continue;
  q.clear();q.push_back(k);seen[k]=true;
  for(int j=0;j<int(q.size());j++){
   int i=q[j];
   for(int a:{i-W,i+W,i-1,i+1}){
    if(a>=0&&a<N&&!seen[a]&&mask[i]==mask[a]&&abs(a%W-i%W)<=1){seen[a]=true;q.push_back(a);}
   }
  }
  if(mask[k]&&q.size()<64)for(int i:q)mask[i]=false;
  if(!mask[k]&&q.size()<670)for(int i:q)mask[i]=true;
 }
 // Separate the two wheel contact patches from the pool of reflected
 // light. Preserve each spoke and the pedal at their original coordinates.
 if(id==13){
  for(int y=147;y<376;y++)for(int x=0;x<380;x++){
   int i=(y+105)*W+x+1156;
   auto [r,g,b]=pixels[i];
   float f=(x-73.f+.11f*(y-254))/60, t=(y-254)/84.f;
   float u=(x-276.f+.14f*(y-225))/55, v=(y-225)/80.f;
   if(y>274 && f*f+t*t>1.035 && u*u+v*v>1.039 && !(x>=179&&x<=214&&y<=297))mask[i]=false;
   if((f*f+t*t<.62 || u*u+v*v<.62) && b>g+19 && g>r-7 && r<116)mask[i]=false;
  }
 }
 for(int i=0;i<N;i++){
  auto [r,g,b]=pixels[i];atlas[i]={r,g,b,uc(mask[i]?255:0)};
 }
}
struct Vec{float x=0,y=0,z=0;
 Vec operator+(Vec a)const{return {x+a.x,y+a.y,z+a.z};}
 Vec operator-(Vec a)const{return {x-a.x,y-a.y,z-a.z};}
 Vec cross(Vec a)const{return {y*a.z-z*a.y,z*a.x-x*a.z,x*a.y-y*a.x};}
 Vec normal()const{float l=sqrt(x*x+y*y+z*z);return l<.0000001?Vec{0,1,0}:Vec{x/l,y/l,z/l};}
};
vector<uc> buffer;
template<class T> void writebuf(const T* p,int count=1){buffer.insert(buffer.end(),(const uc*)p,(const uc*)(p+count));}
template<class T> void savevec(vector<T>&v){writebuf(v.data(),v.size());}
void sculpt(Rect box,int slot){
 auto [L,T,R,B]=box; int l=R,t=B,r=L,b=T;
 // Demand local coverage in a box to ignore shadows and tips of adjacent areas.
 vector<int> xcount(W),ycount(H);
 for(int y=T;y<B;y++)for(int x=L;x<R;x++){if(mask[y*W+x]){xcount[x]++;ycount[y]++;}}
 int cutoff=id==26||id==6?3:8;
 for(int x=L;x<R;x++)if(xcount[x]>cutoff){l=min(l,x);r=max(r,x);}
 for(int y=T;y<B;y++)if(ycount[y]>cutoff){t=min(t,y);b=max(b,y);}
 // Trim disconnected border fragments when a neighbour enters the nominal grid.
 for(int x=(l+r)/2;x>=l;x--)if(xcount[x]<=1&&x<l+.28*(r-l)){l=x+1;break;}
 for(int x=(l+r)/2;x<=r;x++)if(xcount[x]<=1&&x>l+.72*(r-l)){r=x-1;break;}
 for(int y=(t+b)/2;y>=t;y--)if(ycount[y]<=1&&y<t+.28*(b-t)){t=y+1;break;}
 for(int y=(t+b)/2;y<=b;y++)if(ycount[y]<=1&&y>t+.72*(b-t)){b=y-1;break;}
 l=max(L,l-2);r=min(R-1,r+2);t=max(T,t-2);b=min(B-1,b+2);
 int w=r-l,h=b-t; assert(w>8&&h>8);
 int maxd=0;
 for(int y=t;y<=b;y++)for(int x=l;x<=r;x++){
  int n=y*W+x;
  dista[n]=!mask[n]||x==l||y==t||x==r||y==b?0:min({dista[n-1]+3,dista[n-W]+3,dista[n-W-1]+4,dista[n-W+1]+4});
 }
 for(int y=b-1;y>t;y--)for(int x=r-1;x>l;x--){
  int n=y*W+x;
  dista[n]=min({dista[n],dista[n+1]+3,dista[n+W]+3,dista[n+W+1]+4,dista[n+W-1]+4});maxd=max(maxd,dista[n]);
 }
 bool botanical=id==8||id==28||((id==14||id==16)&&slot<3);
 bool small=id==6||id==26||id==8||id==28;
 bool vehicle=id==13||(id==22&&(slot==2||slot==4||slot>=7));
 bool animal=id==5||id==6;
 int res=(id==7?68:(small?(id==8?16:id==26?19:25):id==5?38:29));
 int nx=max(10,int(res*sqrt(float(w)/h))),ny=max(11,int(res*sqrt(float(h)/w)));
 float thick=(botanical?.224f:vehicle?.18f:animal?.242f:.246f)*min(1.0f,h*1.35f/w);
 if(id==9&&slot==8)thick=.071;
 if(id==9&&slot==7)thick=.031;
 if(id==7)thick=.283;
 if(id==26)thick=.314;
 vector<Vec> pts,norm;
 vector<float> uv;
 vector<int> indices;
 int m=nx+1;
 vector<int> map(m*(ny+1),-1);
 auto vertex=[&](int i,int j){
   int &a=map[j*m+i]; if(a>=0)return a;
   a=pts.size();
   float u=float(i)/nx,v=float(j)/ny;
   int x=round(l+w*u),y=round(t+h*v),n=y*W+x;
   float x0=u-.5f, height=(1.f-v)*h/w;
   float q=clamp(dista[n]/float(max(1,maxd)),0.f,1.f);
   float roundness=sqrt(q*(2.f-q));
   float rb=sin(M_PI*u);
   float light=(.3f*pixels[n].r+.5f*pixels[n].g+.2f*pixels[n].b)/255.f;
   float bead=(light-.42f)*min(1.f,q*6.f);
   float profile=.036f+.904f*roundness+.06f*rb;
   if(!animal&&!botanical&&id!=26)profile=.115f+.76f*sqrt(roundness)+.125f*sqrt(max(0.f,rb));
   float z=thick*profile;
   float zf=z+bead*(botanical?.079f:.038f);
   float zb=-z*.93f;
   float y0=height*1.048f;
   // Back-project the plate onto the front and back at its original
   // elevation. A displaced relief must not push the far rim up through
   // fur or petals. Let the volume meet the floor in a continuous curve.
   float foot=min(1.f,y0/(.34f*thick));
   zf*=foot; zb*=foot;
   constexpr float tilt=.30573068f; // tan(17 degrees)
   float yf=y0+tilt*zf, yb=y0+tilt*zb;
   if(id==9&&slot==7){yf=yb=.012f;zf=.511-v;zb=zf-.015f;yb=0;}
   pts.push_back({x0,yf,zf});pts.push_back({x0,yb,zb});
   for(int k=0;k<2;k++){uv.push_back((l+.5f+u*w)/W);uv.push_back((t+.5f+v*h)/H);}
   return a;
 };
 vector<bool> cells(nx*ny);
 auto full=[&](int i,int j)->bool{return i>=0&&i<nx&&j>=0&&j<ny&&cells[j*nx+i];};
 for(int j=0;j<ny;j++)for(int i=0;i<nx;i++){
  int count=0;
  for(int y=t+j*h/ny;y<=t+(j+1)*h/ny;y+=2)for(int x=l+i*w/nx;x<=l+(i+1)*w/nx;x+=2)count+=mask[y*W+x];
  cells[j*nx+i]=count>0;
 }
 auto tri=[&](int a,int b,int c){indices.insert(indices.end(),{a,b,c});};
 auto side=[&](int a,int b){tri(a,a+1,b);tri(b,a+1,b+1);};
 for(int j=0;j<ny;j++)for(int i=0;i<nx;i++)if(full(i,j)){
   int a=vertex(i,j),b0=vertex(i+1,j),c=vertex(i+1,j+1),d=vertex(i,j+1);
   tri(a,b0,d);tri(d,b0,c);tri(a+1,d+1,b0+1);tri(d+1,c+1,b0+1);
   if(!full(i-1,j))side(d,a);
   if(!full(i+1,j))side(b0,c);
   if(!full(i,j-1))side(a,b0);
   if(!full(i,j+1))side(c,d);
 }
 // The alpha contour usually falls between grid points. Join both
 // skins along that contour using the same two triangles as the surface.
 // This keeps whiskers, sloping roofs and small petals from growing
 // squared-off blocks when viewed from above.
 if(!(id==9 && slot==7)){
  std::map<pair<int,int>,int> ring;
  auto sample=[&](int a){
   int px=clamp(int(uv[2*a]*W),l,r),py=clamp(int(uv[2*a+1]*H),t,b);
   return dista[py*W+px];
  };
  auto section=[&](int a,int b){
   if(sample(a)<sample(b))swap(a,b);
   pair<int,int> key={a,b};
   auto got=ring.find(key);if(got!=ring.end())return got->second;
   float lo=0.f,hi=1.f;
   auto blend=[](float x,float y,float k){return x+(y-x)*k;};
   for(int step=0;step<7;step++){
    float m=(lo+hi)*.5f;
    int x=clamp(int(blend(uv[2*a],uv[2*b],m)*W),l,r);
    int y=clamp(int(blend(uv[2*a+1],uv[2*b+1],m)*H),t,b);
    if(dista[y*W+x]>=4)lo=m;else hi=m;
   }
   int q=pts.size();
   for(int k=0;k<2;k++){
    Vec a0=pts[a+k],a1=pts[b+k];
    float x=blend(a0.x,a1.x,lo),y=blend(a0.y,a1.y,lo),z=blend(a0.z,a1.z,lo);
    pts.push_back({x,y,z});
    float inside=lo*.92f;
    uv.push_back(blend(uv[a*2],uv[b*2],inside));
    uv.push_back(blend(uv[a*2+1],uv[b*2+1],inside));
   }
   ring.emplace(key,q);
   return q;
  };
  auto contour=[&](int a,int b,int c){
   int first=-1,last=-1;
   auto edge=[&](int i,int j){
    if(sample(i)>=4 && sample(j)<4)first=section(i,j);
    if(sample(i)<4 && sample(j)>=4)last=section(j,i);
   };
   edge(a,b);edge(b,c);edge(c,a);
   if(first>=0 && last>=0 && first!=last)side(first,last);
  };
  for(int j=0;j<ny;j++)for(int i=0;i<nx;i++)if(full(i,j)){
   int a=vertex(i,j),b0=vertex(i+1,j),c=vertex(i+1,j+1),d=vertex(i,j+1);
   contour(a,b0,d);contour(d,b0,c);
  }
 }
 norm.resize(pts.size());
 for(int i=0;i<int(indices.size());i+=3){
  int a=indices[i],b=indices[i+1],c=indices[i+2];
  Vec v=(pts[c]-pts[a]).cross(pts[b]-pts[a]).normal();
  norm[a]=norm[a]+v;norm[b]=norm[b]+v;norm[c]=norm[c]+v;
 }
 for(auto &v:norm)v=v.normal();
 int sizes[]={int(pts.size()),int(indices.size())};writebuf(sizes,2);
 savevec(pts);savevec(norm);savevec(uv);savevec(indices);
 printf("%02d %02d   %4d %4d %4d %4d  v %5d  aspect %.2f\n",id,slot,l,t,r,b,sizes[0],float(h)/w);
}
int main(int argc,char**argv){
 for(id=argc>=2?atoi(argv[1]):5;id<=(argc>=3?atoi(argv[2]):28);id++){
  stem=to_string(id+100).substr(1);ifstream in("raw/"+stem+".rgb",ios::binary);in.read((char*)pixels,sizeof(pixels));assert(in);
  classify();layout();buffer.clear();
  int len=areas.size();writebuf(&len);
  for(int a=0;a<len;a++)sculpt(areas[a],a);
  unsigned long maxlen=compressBound(buffer.size());vector<uc> enc(maxlen);
  assert(compress2(enc.data(),&maxlen,buffer.data(),buffer.size(),9)==Z_OK);
  string target="models/"+stem;
  ofstream out(target+".vol",ios::binary);int sz=buffer.size();out.write((char*)&sz,4);out.write((char*)enc.data(),maxlen);
  unsigned char *data=nullptr;
  size_t bytes=WebPEncodeRGBA((uint8_t*)atlas,W,H,4*W,91,&data);
  assert(bytes>0 && out.good());ofstream tex(target+".webp",ios::binary);tex.write((char*)data,bytes);assert(tex.good());free(data);
 }
}
