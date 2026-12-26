#pragma once
#include <math.h>
#include <stdbool.h>
#include "../Sources/TabZone.h"

// Normalized coordinates, origin in the lower left. Reserve the corners for Glide.
typedef struct {
    int path;
    double x,y,previous,last,changed;
    double lastX,velocity;
    int direction;
    bool started,blocked,active;
} Swipe;

// Velocity is expressed in trackpad widths per second. A short, deliberate
// movement, a pause before lifting, or a reversal should not keep scrolling.
static int momentum(const Swipe *s,double t){
    if(!s->active || s->blocked || !isfinite(t) || t<s->last || t-s->last>.075 ||
       fabs(s->lastX-s->x)<.075 || (s->lastX-s->x)*s->direction<=0)return 0;
    double speed=s->velocity*s->direction;
    if(speed<1.1)return 0;
    int extra=speed<1.7 ? 1 : speed<2.4 ? 2 : speed<3.2 ? 3 : 4;
    return s->direction*extra;
}

static int step(Swipe *s, int n, int path, double x, double y, double t, bool chrome, double sensitivity){
    if(n==0){ *s=(Swipe){0};return 0; }
    if(!chrome || n!=1 || !isfinite(x) || !isfinite(y) || !isfinite(t)
       || x<0 || x>1 || y<0 || y>1 || (s->started && (path!=s->path || t<s->last))){
        s->blocked=true;
    }
    if(s->blocked)return 0;
    if(s->started){
        double dt=t-s->last;
        if(dt>.09)s->velocity=0;
        else if(dt>0){
            double v=(x-s->lastX)/dt;
            // Smooth across frames, while braking quickly on a change of direction.
            if(v*s->velocity<0 && fabs(x-s->lastX)>.003)s->velocity=0;
            s->velocity+=(1-exp(-dt/.032))*(v-s->velocity);
        }
    }
    s->last=t;
    s->lastX=x;
    if(!s->started){
        s->started=true;s->path=path;s->x=s->previous=x;s->y=y;
        s->blocked=!inTabZone(x,y);
        return 0;
    }
    double dx=x-s->previous,dy=fabs(y-s->y);
    if(dy>(s->active?.12:.05)){s->blocked=true;return 0;}
    double travel=fabs(dx)*sensitivity;
    if(!s->active && (travel<.055 || fabs(dx)<dy*1.6))return 0;
    if(s->active && (travel<.135 || t-s->changed<.14))return 0;
    s->active=true;s->previous=x;s->changed=t;
    s->direction=dx>0 ? 1:-1;
    return s->direction;
}
