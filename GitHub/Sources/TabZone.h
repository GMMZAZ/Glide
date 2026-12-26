#pragma once
#include <stdbool.h>

// Both readers decide ownership from the first contact, before any movement.
static inline bool inTabZone(double x, double y) {
    return x > .18 && x < .82 && y >= .88 && y <= 1;
}
