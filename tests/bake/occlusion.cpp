// Bake cosine-weighted, short-range ambient occlusion into one byte per
// vertex. Works with indexed surfaces in bind space. No external libraries.
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <vector>
#include <string>
using namespace std;
struct Vec {
    float x,y,z;
    Vec operator+(Vec q)const{return {x+q.x,y+q.y,z+q.z};}
    Vec operator-(Vec q)const{return {x-q.x,y-q.y,z-q.z};}
    Vec operator*(float t)const{return {x*t,y*t,z*t};}
    float dot(Vec q)const{return x*q.x+y*q.y+z*q.z;}
    Vec cross(Vec q)const{return {y*q.z-z*q.y,z*q.x-x*q.z,x*q.y-y*q.x};}
    Vec unit()const{return *this*(1.f/sqrtf(max(1.e-15f,dot(*this))));}
};
struct Face { Vec a,b,c,m; };
struct Box{
    int first,last,left=-1,right=-1;
    Vec lo={1e6f,1e6f,1e6f},hi={-1e6f,-1e6f,-1e6f};
    void add(Vec p){
        lo={min(lo.x,p.x),min(lo.y,p.y),min(lo.z,p.z)};
        hi={max(hi.x,p.x),max(hi.y,p.y),max(hi.z,p.z)};
    }
};
vector<Face> fs;
vector<Box> boxes;
int build(int start,int end){
    int id=boxes.size();
    Box h{start,end};
    for(int i=start;i<end;++i){auto &t=fs[i];h.add(t.a);h.add(t.b);h.add(t.c);}
    boxes.push_back(h);
    if(end-start>7){
        Vec e=h.hi-h.lo;
        Vec axis=e.x>e.y&&e.x>e.z?Vec{1,0,0}:e.y>e.z?Vec{0,1,0}:Vec{0,0,1};
        int j=(start+end)/2;
        nth_element(fs.begin()+start,fs.begin()+j,fs.begin()+end,[=](const Face&a,const Face&b){return axis.dot(a.m)<axis.dot(b.m);});
        h.left=build(start,j);h.right=build(j,end); boxes[id]=h;
    }
    return id;
}
float trace(int k,Vec o,Vec d,Vec inv,float limit){
    const Box &h=boxes[k];
    Vec a=h.lo-o,b=h.hi-o;
    float left=max({.0002f,min(a.x*inv.x,b.x*inv.x),min(a.y*inv.y,b.y*inv.y),min(a.z*inv.z,b.z*inv.z)});
    float right=min({limit,max(a.x*inv.x,b.x*inv.x),max(a.y*inv.y,b.y*inv.y),max(a.z*inv.z,b.z*inv.z)});
    if(left>right)return limit;
    if(h.left>=0)return trace(h.right,o,d,inv,trace(h.left,o,d,inv,limit));
    for(int i=h.first;i<h.last;++i){
        auto &t=fs[i];Vec edge=t.b-t.a,side=t.c-t.a,p=d.cross(side);
        float det=p.dot(edge);if(fabsf(det)<1.e-10f)continue;
        Vec r=o-t.a;
        float u=r.dot(p)/det;if(u<0||u>1)continue;
        Vec q=r.cross(edge);
        float v=d.dot(q)/det;if(v<0||v+u>1)continue;
        float dist=side.dot(q)/det;if(dist>.0002f)limit=min(limit,dist);
    }
    return limit;
}
int main(int argc,char**argv){
    if(argc!=2)return 1;
    string name=argv[1];
    FILE*f=fopen((name+".geo").c_str(),"rb"); if(!f)return 1;
    int nv=0,ni=0;
    if(!fread(&nv,4,1,f)||!fread(&ni,4,1,f)||nv<=0||ni%3||ni<=0)return 1;
    vector<Vec> p(nv),n(nv);vector<int> idx(ni);
    if(!fread(p.data(),nv*12,1,f)||!fread(n.data(),nv*12,1,f)||!fread(idx.data(),ni*4,1,f))return 1;
    fclose(f);
    for(int i=0;i<ni;i+=3){
        Vec a=p.at(idx[i]),b=p.at(idx[i+1]),c=p.at(idx[i+2]);
        fs.push_back({a,b,c,(a+b+c)*(1.f/3)});
    }
    build(0,fs.size());
    const float radius=clamp((boxes[0].hi-boxes[0].lo).y*.086f,.052f,.14f);
    const int rays=name.find("casts")!=string::npos?128:96;
    vector<float> field(nv),total(nv),weight(nv);
    for(int i=0;i<nv;++i){
        Vec normal=n[i].unit(),u=normal.cross(fabsf(normal.y)<.8?Vec{0,1,0}:Vec{1,0,0}).unit(),v=normal.cross(u);
        Vec o=p[i]+normal*(radius*.014f);
        float amount=0;
        for(int j=0;j<rays;++j){
            float phi=j*2.39996323f,r2=(j+.5f)/rays;
            Vec d=(u*cosf(phi)+v*sinf(phi))*sqrtf(r2)+normal*sqrtf(1-r2);
            float hit=trace(0,o,d,{1/(d.x+1e-12f),1/(d.y+1e-12f),1/(d.z+1e-12f)},radius);
            amount+=1-sqrtf(hit/radius);
        }
        field[i]=amount/rays;
    }
    for(int i=0;i<ni;++i){
        int a=idx[i],b=idx[i-i%3+(i+1)%3];
        float f=max(0.f,n[a].dot(n[b]));
        total[a]+=field[b]*f;weight[a]+=f;
        total[b]+=field[a]*f;weight[b]+=f;
    }
    FILE*out=fopen((name+".bin").c_str(),"wb");if(!out)return 1;
    for(int i=0;i<nv;++i){
        float ambient=(field[i]*9+total[i])/(9+weight[i]);
        fputc(255-min(31,int(ambient*37.f+.5f))*8,out);
    }
    return fclose(out);
}
