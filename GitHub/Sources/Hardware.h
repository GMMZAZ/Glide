#pragma once
#include <stdbool.h>
typedef void (*Sample)(int count,int path,float x,float y,double time);
bool connectPad(Sample callback);
void disconnectPad(void);
float level(int type);
bool setLevel(int type,float value);
int toggleTone(bool night);
