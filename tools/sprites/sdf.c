/* Orthographic signed-distance-field renderer for the Broad Street sprite pipeline.
 *
 * Python poses a skeleton, turns it into primitives in camera space and calls render().
 * Every subpixel returns: primitive index, depth, camera-space normal, position in the
 * primitive's local frame (for decals: lapels, tie, face, blood), key-light shadow and AO.
 * Camera space: +x right, +y up, +z towards the viewer. Rays travel along -z.
 *
 * Build: gcc -O3 -march=native -ffast-math -fopenmp -shared -fPIC sdf.c -o libsdf.so -lm
 */
#include <math.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
  float type;      /* 0 scaled round cone along local y, 1 ellipsoid, 2 rounded box, 3 capped cone */
  float t[3];      /* origin */
  float r[9];      /* columns: local x, y, z axes in camera space, stored row-major */
  float s[3];      /* anisotropic scale applied to the local frame */
  float p[4];      /* type 0: y0,y1,r0,r1  1: rx,ry,rz  2: hx,hy,hz,round  3: h,r0,r1,round */
  float group;     /* primitives of one group blend smoothly */
  float k;         /* blend radius */
  float bound;     /* bounding radius around t */
} Prim;            /* 24 floats */

#define FAR 1e9f
#define MAXP 96

static inline float smin(float a, float b, float k) {
  if (k <= 1e-5f) return a < b ? a : b;
  float h = fmaxf(k - fabsf(a - b), 0.0f) / k;
  return fminf(a, b) - h * h * k * 0.25f;
}

static inline void to_local(const Prim *q, float x, float y, float z, float *o) {
  float dx = x - q->t[0], dy = y - q->t[1], dz = z - q->t[2];
  o[0] = q->r[0] * dx + q->r[3] * dy + q->r[6] * dz;
  o[1] = q->r[1] * dx + q->r[4] * dy + q->r[7] * dz;
  o[2] = q->r[2] * dx + q->r[5] * dy + q->r[8] * dz;
}

static inline float sd_round_cone(float x, float y, float z, float h, float r1, float r2) {
  /* axis along +y from 0 to h */
  float qx = sqrtf(x * x + z * z), qy = y;
  float b = (r1 - r2) / h, a = sqrtf(fmaxf(1.0f - b * b, 1e-6f));
  float k = -b * qx + a * qy;
  if (k < 0.0f) return sqrtf(qx * qx + qy * qy) - r1;
  if (k > a * h) return sqrtf(qx * qx + (qy - h) * (qy - h)) - r2;
  return qx * a + qy * b - r1;
}

static inline float sd_capped_cone(float x, float y, float z, float h, float r1, float r2) {
  /* half-height h, bottom radius r1, top radius r2 */
  float qx = sqrtf(x * x + z * z), qy = y;
  float k1x = r2, k1y = h, k2x = r2 - r1, k2y = 2.0f * h;
  float cax = qx - fminf(qx, (qy < 0.0f) ? r1 : r2), cay = fabsf(qy) - h;
  float t = ((k1x - qx) * k2x + (k1y - qy) * k2y) / (k2x * k2x + k2y * k2y);
  t = fminf(fmaxf(t, 0.0f), 1.0f);
  float cbx = qx - k1x + k2x * t, cby = qy - k1y + k2y * t;
  float s = (cbx < 0.0f && cay < 0.0f) ? -1.0f : 1.0f;
  return s * sqrtf(fminf(cax * cax + cay * cay, cbx * cbx + cby * cby));
}

static inline float sd_prim(const Prim *q, float x, float y, float z) {
  float l[3];
  to_local(q, x, y, z, l);
  float sx = q->s[0], sy = q->s[1], sz = q->s[2];
  float ms = fminf(sx, fminf(sy, sz));
  l[0] /= sx; l[1] /= sy; l[2] /= sz;
  int type = (int)q->type;
  if (type == 0) {
    return ms * sd_round_cone(l[0], l[1] - q->p[0], l[2], q->p[1] - q->p[0], q->p[2], q->p[3]);
  } else if (type == 1) {
    float ax = l[0] / q->p[0], ay = l[1] / q->p[1], az = l[2] / q->p[2];
    float k0 = sqrtf(ax * ax + ay * ay + az * az);
    float bx = ax / q->p[0], by = ay / q->p[1], bz = az / q->p[2];
    float k1 = sqrtf(bx * bx + by * by + bz * bz);
    return ms * (k1 > 1e-6f ? k0 * (k0 - 1.0f) / k1 : -fminf(q->p[0], fminf(q->p[1], q->p[2])));
  } else if (type == 2) {
    float r = q->p[3];
    float ax = fabsf(l[0]) - q->p[0] + r, ay = fabsf(l[1]) - q->p[1] + r, az = fabsf(l[2]) - q->p[2] + r;
    float mx = fmaxf(ax, 0), my = fmaxf(ay, 0), mz = fmaxf(az, 0);
    return ms * (sqrtf(mx * mx + my * my + mz * mz) + fminf(fmaxf(ax, fmaxf(ay, az)), 0.0f) - r);
  }
  return ms * (sd_capped_cone(l[0], l[1], l[2], q->p[0] - q->p[3], q->p[1] - q->p[3], q->p[2] - q->p[3]) - q->p[3]);
}

/* Smooth union inside a group, hard union between groups. Primitives arrive sorted by group. */
static float scene(const Prim *P, const int *list, int n, float x, float y, float z, int *who) {
  float best = FAR, dg = FAR, nearest = FAR;
  int g = -1, wg = -1, wb = -1;
  for (int i = 0; i < n; i++) {
    const Prim *q = &P[list[i]];
    float d = sd_prim(q, x, y, z);
    int gi = (int)q->group;
    if (gi != g) {
      if (dg < best) { best = dg; wb = wg; }
      g = gi; dg = d; wg = list[i]; nearest = d;
    } else {
      if (d < nearest) { nearest = d; wg = list[i]; }
      dg = smin(dg, d, q->k);
    }
  }
  if (dg < best) { best = dg; wb = wg; }
  if (who) *who = wb;
  return best;
}

/* out: H*W*12 floats: hit, depth, nx, ny, nz, lx, ly, lz, shadow, ao, group, (unused) */
int render(const float *prims, int np, int W, int H, float x0, float y0, float step,
           const float *light, float zfar, float znear, float *out) {
  const Prim *P = (const Prim *)prims;
  if (np > MAXP) return -1;
  const int T = 16;
  int tw = (W + T - 1) / T, th = (H + T - 1) / T;
#pragma omp parallel for schedule(dynamic, 1) collapse(2)
  for (int ty = 0; ty < th; ty++)
    for (int tx = 0; tx < tw; tx++) {
      int list[MAXP], n = 0;
      float cx = x0 + (tx + 0.5f) * T * step, cy = y0 - (ty + 0.5f) * T * step, half = 0.71f * T * step;
      for (int i = 0; i < np; i++) {
        float dx = P[i].t[0] - cx, dy = P[i].t[1] - cy;
        float R = P[i].bound + half + P[i].k;
        if (dx * dx + dy * dy < R * R) list[n++] = i;
      }
      int all[MAXP];
      for (int i = 0; i < np; i++) all[i] = i;
      for (int py = ty * T; py < (ty + 1) * T && py < H; py++)
        for (int px = tx * T; px < (tx + 1) * T && px < W; px++) {
          float *o = out + ((size_t)py * W + px) * 12;
          memset(o, 0, 12 * sizeof(float));
          o[0] = -1.0f;
          if (!n) continue;
          float x = x0 + (px + 0.5f) * step, y = y0 - (py + 0.5f) * step, z = zfar;
          int who = -1, hit = 0;
          for (int it = 0; it < 90; it++) {
            float d = scene(P, list, n, x, y, z, &who);
            if (d < 0.0009f) { hit = 1; break; }
            z -= d * 0.86f + 0.0002f;
            if (z < znear) break;
          }
          if (!hit || who < 0) continue;
          const float e = 0.0032f;
          float a = scene(P, list, n, x + e, y - e, z - e, 0), b = scene(P, list, n, x - e, y - e, z + e, 0);
          float c = scene(P, list, n, x - e, y + e, z - e, 0), d = scene(P, list, n, x + e, y + e, z + e, 0);
          float nx = a - b - c + d, ny = -a - b + c + d, nz = -a + b - c + d;
          float il = 1.0f / sqrtf(nx * nx + ny * ny + nz * nz + 1e-12f);
          nx *= il; ny *= il; nz *= il;
          float l[3];
          to_local(&P[who], x, y, z, l);
          /* key-light shadow */
          float sh = 1.0f, t = 0.02f;
          float ox = x + nx * 0.006f, oy = y + ny * 0.006f, oz = z + nz * 0.006f;
          if (nx * light[0] + ny * light[1] + nz * light[2] > 0.0f) {
            for (int it = 0; it < 18 && t < 0.24f; it++) {
              float dd = scene(P, all, np, ox + light[0] * t, oy + light[1] * t, oz + light[2] * t, 0);
              if (dd < 0.0015f) { sh = 0.0f; break; }
              sh = fminf(sh, 14.0f * dd / t);
              t += fmaxf(dd * 0.9f, 0.008f);
            }
          }
          float ao = 0.0f, w = 1.0f;
          for (int i = 1; i <= 3; i++) {
            float hh = 0.022f * i;
            ao += w * (hh - scene(P, list, n, x + nx * hh, y + ny * hh, z + nz * hh, 0));
            w *= 0.6f;
          }
          o[0] = (float)who; o[1] = z; o[2] = nx; o[3] = ny; o[4] = nz;
          o[5] = l[0]; o[6] = l[1]; o[7] = l[2]; o[8] = sh; o[9] = 1.0f - fminf(fmaxf(ao * 9.0f, 0.0f), 1.0f);
          o[10] = P[who].group;
        }
    }
  return 0;
}
