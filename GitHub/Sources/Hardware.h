#pragma once
#include <stdbool.h>
#include "TabZone.h"
bool tabsConnected(void);
void setTabsConnected(bool ready);
typedef void (*Sample)(int count,int path,float x,float y,double time);
bool connectPad(Sample callback);
void disconnectPad(void);
float level(int type);
bool setLevel(int type,float value);
int toggleTone(bool night);

bool toggleDesktop(void);
