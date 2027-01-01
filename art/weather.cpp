// Offline, deterministic texture data for the GL compatibility renderer.
// g++ -O3 -std=c++17 art/weather.cpp -o weather && ./weather
// Convert the PPM/PGM outputs to 8-bit PNG without color conversion.
#include <algorithm>
#include <cmath>
#include <fstream>
#include <random>
#include <vector>
using namespace std;
constexpr int W=2048,H=W/2;
constexpr float tau=6.283185307f;
mt19937 seed(72132);
float rand01(){return (seed()>>8)/16777216.f;}
unsigned char pack(float f){return (unsigned char)clamp(int(f*255+.5f),0,255);}
struct Vec {
    float x,y;
    Vec operator+(Vec a)const{return {x+a.x,y+a.y};}
    Vec operator*(float a)const{return {x*a,y*a};}
};
template<class T> T sample(const vector<T>&v, float x,float y,int w=W,int h=H){
    int i=floor(x),j=floor(y);
    float u=x-i,b=y-j;
    int l=i&(w-1),r=(i+1)&(w-1);
    int row=(j&(h-1))*w,n=((j+1)&(h-1))*w;
    return (v[row+l]*(1-u)+v[row+r]*u)*(1-b)+(v[n+l]*(1-u)+v[n+r]*u)*b;
}
float smooth(float x){x=clamp(x,0.f,1.f);return x*x*(3-2*x);}
int main(){
    vector<Vec> wind(W*H);
    vector<float> tracer(W*H),scratch(W*H),stream(W*H);
    for(int k:{8,16,32,64,128,256,512}){
        vector<float> field(k*k*2);
        for(auto&g:field)g=rand01()-.5f;
        for(int i=0;i<W*H;i++){
            float x=(i%W)*k/float(H),y=(i/W)*k/float(H);
            float n=sample(field,floor(x)+smooth(x-floor(x)),floor(y)+smooth(y-floor(y)),2*k,k);
            stream[i]+=n*15.f*pow(8.f/k,0.92f);
            tracer[i]+=n;
        }
    }
    for(int i=0;i<W*H;i++){
        float y=i/W;
        float lat=tau*(y/H-0.5f);
        float jet=1.25f*cos(8*lat)+0.65f*cos(14*lat)+0.3f*sin(24*lat);
        wind[i]={jet+stream[(i+W)%(W*H)]-stream[(i+W*H-W)%(W*H)],
                 stream[(i+W*H-1)%(W*H)]-stream[(i+1)%(W*H)]};
    }
    // Alternating eddies, with an elliptical vortex centered on Cassini's GRS.
    for(int s=0;s<=480;s++){
        bool red=s==480;
        float cx=W*(red?.365f:rand01()),cy=H*(red?.613f:.09f+.82f*rand01());
        float a=red?51.f:5.f+25.f*pow(rand01(),3.f),b=a*(red?.57f:.78f);
        float spin=red?3.8f:(.4f+rand01()*1.35f)*(s%2?1:-1);
        for(int y=max(0,int(cy-3*b));y<min(float(H),cy+3*b);y++)
            for(int x=int(cx-3*a);x<cx+3*a;x++){
                float u=(x-cx)/a,v=(y-cy)/b,r=u*u+v*v;
                float rate=spin*exp(-.87f*r);
                auto &jet=wind[y*W+(x&(W-1))];
                jet=jet*(red?smooth((r-.66f)/2.f):1.f)+Vec{v,-u*b/a}*rate;
            }
    }
    ofstream flow("wind.ppm",ios::binary);
    flow<<"P6\n1024 512\n255\n";
    for(int y=0;y<H;y+=2)for(int x=0;x<W;x+=2){
        Vec v=sample(wind,x+.5f,y+.5f);
        flow.put(pack(.5f+v.x/6.f)).put(pack(.5f+v.y/6.f)).put(pack(.5f+stream[y*W+x]/23.f));
    }
    // Advect a passive dye using a midpoint backtrace. Weak forcing adds
    // fresh detail as interpolation diffuses the smallest filaments.
    vector<Vec> back(W*H);
    for(int i=0;i<W*H;i++){
        Vec p={float(i%W),float(i/W)},m=p+wind[i]*(-.60f);
        back[i]=p+sample(wind,m.x,m.y)*(-1.2f);
    }
    for(int k=0;k<56;k++){
        for(int i=0;i<W*H;i++)
            scratch[i]=sample(tracer,back[i].x,back[i].y)*.996f+.069f*(rand01()-.5f);
        swap(tracer,scratch);
    }
    ofstream gas("filaments.pgm",ios::binary);
    gas<<"P5\n2048 1024\n255\n";
    for(int i=0;i<W*H;i++){
        float mid=tracer[i],blur=0;
        for(int d:{-8,8,-8*W,8*W})blur+=tracer[(i+d+W*H)%(W*H)];
        gas.put(pack(.5f+.24f*mid+.18f*(mid-.25f*blur)));
    }
    // Periodic cellular granulation. Store the direction to the nearest
    // cell center and the distance to the second-nearest boundary.
    ofstream plasma("cells.ppm",ios::binary);
    plasma<<"P6\n512 512\n255\n";
    constexpr int K=48;
    vector<Vec> sites(K*K);
    for(auto &p:sites)p={rand01(),rand01()};
    for(int i=0;i<512*512;i++){
        float x=(i%512)*K/512.f,y=(i/512)*K/512.f;
        float best=10,next=10;
        Vec offset={};
        for(int v=int(y)-2;v<=int(y)+2;v++)for(int u=int(x)-2;u<=int(x)+2;u++){
            Vec p=sites[(v+K)%K*K+(u+K)%K]+Vec{u-x,v-y};
            float d=p.x*p.x+p.y*p.y;
            if(d<best){next=best;best=d;offset=p;}
            else if(d<next)next=d;
        }
        plasma.put(pack(.5f+offset.x*.48f)).put(pack(.5f+offset.y*.48f)).put(pack(sqrt(next)-sqrt(best)));
    }
}
