#include "Swipe.h"
#include <assert.h>
#include <stdio.h>
int main(void){
    assert(inTabZone(.5,.88) && inTabZone(.5,1));
    assert(!inTabZone(.18,.98) && !inTabZone(.82,.98));
    assert(!inTabZone(.5,.879) && !inTabZone(.5,1.01));
    Swipe s={0};
    for(int dir=-1;dir<=1;dir+=2){
        assert(!step(&s,1,1,.5,.93,0,true,1.0));
        assert(!step(&s,1,1,.5+dir*.03,.93,.01,true,1.0));
        assert(step(&s,1,1,.5+dir*.07,.93,.08,true,1.0)==dir);
        assert(!step(&s,1,1,.5+dir*.23,.93,.10,true,1.0));
        assert(step(&s,1,1,.5+dir*.24,.93,.25,true,1.0)==dir);
        assert(step(&s,1,1,.5,.93,.5,true,1.0)==-dir);
        step(&s,0,0,0,0,0,false,1.0);
    }
    for(int caseNo=0;caseNo<6;caseNo++){
        step(&s,1,2,caseNo==0?.02:.5,caseNo==1?.5:.95,0,caseNo!=2,1.0);
        step(&s,caseNo==3?2:1,caseNo==4?3:2,.51,caseNo==5?.7:.95,.05,true,1.0);
        assert(!step(&s,1,2,.75,.95,.1,true,1.0));
        step(&s,0,0,0,0,0,false,1.0);
    }
    for(int dir=-1;dir<=1;dir+=2){
        for(int i=5;i<=30;i++){
            double gain=i/10.0;
            s=(Swipe){0};
            assert(!step(&s,1,1,.5,.95,0,true,gain));
            assert(!step(&s,1,1,.5+dir*.054/gain,.95,.1,true,gain));
            double first=.5+dir*.056/gain;
            assert(step(&s,1,1,first,.95,.2,true,gain)==dir);
            assert(!step(&s,1,1,first+dir*.134/gain,.95,.4,true,gain));
            assert(step(&s,1,1,first+dir*.136/gain,.95,.5,true,gain)==dir);
        }
    }
    for(int dir=-1;dir<=1;dir+=2){
        for(int i=0;i<5;i++){
            const double speed[]={.65,1.35,2.1,2.9,4.0};
            s=(Swipe){0};
            for(int j=0;j<=12;j++){
                step(&s,1,1,.5+dir*speed[i]*(j*.01),.95,j*.01,true,1.6);
            }
            assert(momentum(&s,.13)==i*dir);
            assert(momentum(&s,.25)==0);
            Swipe cancelled=s;
            step(&cancelled,2,1,.5,.95,.125,true,1.6);
            assert(!momentum(&cancelled,.13));
            step(&s,1,1,s.lastX-dir*.025,.95,.13,true,1.6);
            assert(momentum(&s,.14)==0);
        }
        s=(Swipe){0};
        step(&s,1,1,.5,.95,0,true,1.6);
        step(&s,1,1,.5+dir*.06,.95,.02,true,1.6);
        assert(!momentum(&s,.03));
    }
    puts("OK: inercia gradual en ambos sentidos, pausa, gesto corto, cancelación y frenada");
    puts("OK: 26 niveles de sensibilidad, primer cambio y repetición en ambos sentidos");
    puts("OK: izquierda, derecha, pasos, esquinas, centro, foco, multitáctil y deriva");
}
