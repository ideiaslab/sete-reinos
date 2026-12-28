#include <jni.h>
#include <cmath>
#include <algorithm>
#include "terrain_consts.h"

static inline float hash2f(int ix, int iz) {
    unsigned int h = (unsigned int)(ix * 374761393 + iz * 668265263);
    h = (h ^ (h >> 13)) * 1274126177u;
    return (float)((h ^ (h >> 16)) & 0xffffffffu) / 4294967296.0f;
}

static float noise2f(float x, float z) {
    int ix = (int)std::floor(x);
    int iz = (int)std::floor(z);
    float fx = x - ix;
    float fz = z - iz;
    float ux = fx * fx * (3.0f - 2.0f * fx);
    float uz = fz * fz * (3.0f - 2.0f * fz);
    float a = hash2f(ix, iz);
    float b = hash2f(ix + 1, iz);
    float c = hash2f(ix, iz + 1);
    float d = hash2f(ix + 1, iz + 1);
    return a + (b - a) * ux + (c - a) * uz + (a - b - c + d) * ux * uz;
}

static float ridged2f(float x, float z) {
    float n = noise2f(x, z) * 0.65f + noise2f(x * 2.1f + 13.0f, z * 2.1f - 7.0f) * 0.35f;
    return 1.0f - std::fabs(n * 2.0f - 1.0f);
}

static float distToEdgesF(float x, float z) {
    float best = 1e9f;
    for (int i = 0; i < CONTINENT_N; i++) {
        int j = (i == 0) ? CONTINENT_N - 1 : i - 1;
        float ax = CONTINENT[j][0], az = CONTINENT[j][1];
        float bx = CONTINENT[i][0], bz = CONTINENT[i][1];
        float dx = bx - ax, dz = bz - az;
        float len2 = dx * dx + dz * dz;
        if (len2 < 1e-9f) len2 = 1.0f;
        float t = ((x - ax) * dx + (z - az) * dz) / len2;
        if (t < 0.0f) t = 0.0f;
        if (t > 1.0f) t = 1.0f;
        float px = ax + dx * t;
        float pz = az + dz * t;
        float dd = std::hypot(x - px, z - pz);
        if (dd < best) best = dd;
    }
    return best;
}

static float smoothstepf(float e0, float e1, float x) {
    float t = (x - e0) / (e1 - e0);
    if (t < 0.0f) t = 0.0f;
    if (t > 1.0f) t = 1.0f;
    return t * t * (3.0f - 2.0f * t);
}

extern "C" JNIEXPORT jdouble JNICALL
Java_com_ideiaslab_setereinos_NativeBridge_nativeTerrainHeight(JNIEnv* env, jclass cls, jdouble x, jdouble z) {
    float X = (float)x * (2.4f / 54.0f);
    float Z = (float)z * (2.4f / 54.0f);
    float h =
        std::sin(X * 0.055f + 1.7f) * std::cos(Z * 0.062f - 0.6f) * 3.6f +
        std::sin(X * 0.128f - 0.9f) * std::cos(Z * 0.108f + 2.1f) * 1.7f +
        std::sin((X + Z) * 0.235f) * 0.55f +
        std::sin(X * 0.61f - Z * 0.37f) * 0.18f +
        std::sin(X * 0.019f + 2.1f) * std::cos(Z * 0.027f - 1.4f) * 2.8f;
    h += (noise2f((float)x * 0.014f + 3.1f, (float)z * 0.014f - 8.2f) - 0.5f) * 3.4f;
    float ridge = std::sin(X * 0.031f + 0.4f) * std::cos(Z * 0.043f - 1.2f);
    h += std::max(0.0f, ridge) * std::max(0.0f, ridge) * 9.5f;
    float ridge2 = std::sin(X * 0.071f - 0.6f) * std::cos(Z * 0.059f + 1.1f);
    h += std::max(0.0f, ridge2) * std::max(0.0f, ridge2) * 4.0f;
    float edge = distToEdgesF((float)x, (float)z);
    float y = 1.2f + h * smoothstepf(1.2f, 26.0f * WORLD_GROW, edge);

    float mountain = 0.0f;
    float jag = 0.72f + 0.28f * ridged2f((float)x * 0.006f + 4.7f, (float)z * 0.006f - 2.3f) + (noise2f((float)x * 0.016f, (float)z * 0.016f) - 0.5f) * 0.22f;
    for (int i = 0; i < PEAKS_N; i++) {
        float r = PEAKS[i].r * WORLD_GROW;
        float d = std::hypot((float)x - PEAKS[i].x, (float)z - PEAKS[i].z);
        if (d < r) {
            float t = 1.0f - d / r;
            float profile = std::pow(t, PEAKS[i].hh > 0 ? 1.55f : 1.3f) * jag;
            y += PEAKS[i].hh * (PEAKS[i].hh > 0 ? 1.22f : 1.08f) * profile;
            if (PEAKS[i].hh > 0 && t > mountain) mountain = t;
        }
    }
    if (mountain > 0.01f) {
        float crag = (ridged2f((float)x * 0.012f - 5.1f, (float)z * 0.012f + 2.8f) - 0.48f) * 24.0f;
        y += crag * mountain * mountain;
        y += (noise2f((float)x * 0.035f + 1.3f, (float)z * 0.035f - 4.1f) - 0.5f) * 5.2f * mountain;
    }
    // plains (vale do Tadeu)
    {
        float pd = std::hypot((float)x - PLAIN_X, (float)z - PLAIN_Z);
        if (pd < PLAIN_R) {
            float t = 1.0f - pd / PLAIN_R;
            y = y + (2.4f - y) * std::pow(t, 1.5f);
        }
    }
    return (jdouble)std::max(0.45f, y);
}

extern "C" JNIEXPORT jint JNICALL
Java_com_ideiaslab_setereinos_NativeBridge_nativePing(JNIEnv* env, jclass cls) {
    return 42;
}
