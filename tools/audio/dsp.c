/* The per-sample loops the soundtrack needs: band-limited oscillators, filters, strings, delay and reverb. */
#include <math.h>
#include <stdlib.h>
#include <string.h>

static double blep(double t, double dt) {
  if (t < dt) { t /= dt; return t + t - t * t - 1.0; }
  if (t > 1.0 - dt) { t = (t - 1.0) / dt; return t * t + t + t + 1.0; }
  return 0.0;
}
/* kind 0 saw, 1 pulse, 2 triangle. f is a frequency per sample, so glides and vibrato cost nothing. */
void osc(double *o, const double *f, int n, double sr, double ph, int kind, double pw) {
  /* a triangle is a square wave summed up; it has to start where a triangle would be, or every note carries a thud */
  if (kind == 2) pw = 0.5;
  double tri = ph < 0.5 ? 4.0 * ph - 1.0 : 3.0 - 4.0 * ph;
  for (int i = 0; i < n; i++) {
    double dt = f[i] / sr, v;
    if (kind == 0) v = 2.0 * ph - 1.0 - blep(ph, dt);
    else {
      v = ph < pw ? 1.0 : -1.0;
      v += blep(ph, dt);
      double t2 = ph - pw; if (t2 < 0) t2 += 1.0;
      v -= blep(t2, dt);
      if (kind == 2) { tri = tri * 0.9995 + 4.0 * dt * v; v = tri; }
    }
    o[i] = v;
    ph += dt;
    if (ph >= 1.0) ph -= 1.0;
  }
}
/* Four-pole ladder low-pass, zero-delay feedback, soft clipped input. */
void ladder(double *x, const double *cut, double k, double drive, int n, double sr) {
  double s1 = 0, s2 = 0, s3 = 0, s4 = 0;
  for (int i = 0; i < n; i++) {
    double fc = cut[i]; if (fc > sr * 0.45) fc = sr * 0.45; if (fc < 10) fc = 10;
    double g = tan(M_PI * fc / sr), G = g / (1 + g), h = 1 / (1 + g);
    double S = ((s1 * h * G + s2 * h) * G + s3 * h) * G + s4 * h;
    double u = tanh((x[i] * drive - k * S) / (1 + k * G * G * G * G));
    double v, y;
    v = (u - s1) * G; y = v + s1; s1 = y + v;
    v = (y - s2) * G; y = v + s2; s2 = y + v;
    v = (y - s3) * G; y = v + s3; s3 = y + v;
    v = (y - s4) * G; y = v + s4; s4 = y + v;
    x[i] = y * (1 + k * 0.35);
  }
}
/* State variable filter. mode 0 low, 1 band, 2 high. */
void svf(double *x, const double *cut, double q, int mode, int n, double sr) {
  double a = 0, b = 0, k = 1 / q;
  for (int i = 0; i < n; i++) {
    double fc = cut[i]; if (fc > sr * 0.47) fc = sr * 0.47; if (fc < 10) fc = 10;
    double g = tan(M_PI * fc / sr);
    double hp = (x[i] - (g + k) * a - b) / (1 + g * (g + k));
    double v = g * hp, bp = v + a; a = bp + v;
    v = g * bp; double lp = v + b; b = lp + v;
    x[i] = mode == 0 ? lp : mode == 1 ? bp * k : hp;
  }
}
/* A plucked string: noise burst round a damped delay line. */
void pluck(double *o, int n, double f, double sr, double loss, double damp, unsigned seed, double pick) {
  double len = sr / f - 0.5 - damp * 0.5;
  int N = (int)len; double fr = len - N;
  double *d = calloc(N + 2, sizeof(double));
  srand(seed);
  double prev = 0;
  for (int i = 0; i < N; i++) { double w = 2.0 * rand() / RAND_MAX - 1.0; prev = prev * 0.45 + w * 0.55; d[i] = prev; }
  int pp = (int)(N * pick); if (pp > 0) for (int i = N - 1; i >= pp; i--) d[i] -= d[i - pp] * 0.8;
  int w = 0; double last = 0, ap = 0;
  for (int i = 0; i < n; i++) {
    double a = d[w], b = d[(w + 1) % N];
    double y = a * (1 - fr) + b * fr;
    double z = (1 - damp) * y + damp * last; last = y;
    ap = z * loss;
    o[i] = y;
    d[w] = ap;
    w = (w + 1) % N;
  }
  free(d);
}
/* Ping-pong delay with a darkening, thinning loop. */
void echo(double *l, double *r, int n, int dl, int dr, double fb, double lpc, double hpc, double wet) {
  double *a = calloc(dl, sizeof(double)), *b = calloc(dr, sizeof(double));
  double la = 0, lb = 0, ha = 0, hb = 0; int i1 = 0, i2 = 0;
  for (int i = 0; i < n; i++) {
    double x = a[i1], y = b[i2];
    la += (x - la) * lpc; lb += (y - lb) * lpc;
    ha += (la - ha) * hpc; hb += (lb - hb) * hpc;
    double xf = la - ha, yf = lb - hb;
    a[i1] = tanh(l[i] + yf * fb); b[i2] = tanh(r[i] * 0.4 + xf * fb);
    l[i] = xf * wet; r[i] = yf * wet;
    if (++i1 == dl) i1 = 0;
    if (++i2 == dr) i2 = 0;
  }
  free(a); free(b);
}
/* Eight-line feedback delay network. Returns wet only. */
#define L8 8
void hall(double *l, double *r, int n, double sr, double rt, double damp, double size) {
  static const double ms[L8] = {29.7, 37.1, 41.1, 43.7, 53.3, 59.9, 67.7, 73.1};
  static const double ap[4] = {4.77, 3.59, 12.73, 9.31};
  double *d[L8], lp[L8] = {0}, g[L8]; int len[L8], w[L8] = {0};
  double *A[4], *B[4]; int al[4], aw[4] = {0};
  for (int i = 0; i < L8; i++) { len[i] = (int)(ms[i] * size * sr / 1000); d[i] = calloc(len[i], sizeof(double)); g[i] = pow(10, -3.0 * len[i] / sr / rt); }
  for (int i = 0; i < 4; i++) { al[i] = (int)(ap[i] * sr / 1000); A[i] = calloc(al[i], sizeof(double)); B[i] = calloc(al[i], sizeof(double)); }
  for (int i = 0; i < n; i++) {
    double x = l[i], y = r[i];
    for (int k = 0; k < 4; k++) {
      double u = A[k][aw[k]], v = x - 0.62 * u; A[k][aw[k]] = v; x = u + 0.62 * v;
      u = B[k][aw[k]]; v = y - 0.62 * u; B[k][aw[k]] = v; y = u + 0.62 * v;
      if (++aw[k] == al[k]) aw[k] = 0;
    }
    double o[L8], s = 0;
    for (int k = 0; k < L8; k++) { double q = d[k][w[k]]; lp[k] += (q - lp[k]) * (1 - damp); o[k] = lp[k] * g[k]; s += o[k]; }
    s *= 2.0 / L8;
    for (int k = 0; k < L8; k++) { d[k][w[k]] = (k & 1 ? y : x) + o[k] - s; if (++w[k] == len[k]) w[k] = 0; }
    l[i] = (o[0] + o[2] - o[4] + o[6]) * 0.5; r[i] = (o[1] - o[3] + o[5] + o[7]) * 0.5;
  }
  for (int i = 0; i < L8; i++) free(d[i]);
  for (int i = 0; i < 4; i++) { free(A[i]); free(B[i]); }
}
/* Envelope follower, for compression. */
void follow(double *env, const double *key, int n, double at, double rl) {
  double e = 0;
  for (int i = 0; i < n; i++) { double v = fabs(key[i]); e += (v - e) * (v > e ? at : rl); env[i] = e; }
}
