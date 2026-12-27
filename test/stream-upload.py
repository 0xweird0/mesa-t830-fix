#!/usr/bin/env python3
# Uploads pictures of video sizes again and again, draws them and checks every pixel.
# Usage: python3 -I stream-upload.py WIDTHxHEIGHT [WIDTHxHEIGHT ...]
import ctypes as C, os, sys, time
L = os.environ.get("MESA_DIR", "")
G = C.CDLL("libgbm.so.1"); E = C.CDLL("libEGL.so.1"); g = C.CDLL("libGLESv2.so.2")
P = C.c_void_p
G.gbm_create_device.restype = P
for f in ("eglGetProcAddress", "eglCreateContext"): getattr(E, f).restype = P
fd = os.open("/dev/dri/renderD128", os.O_RDWR)
gbm = G.gbm_create_device(fd)
E.eglGetProcAddress.argtypes = [C.c_char_p]
gpd = C.CFUNCTYPE(P, C.c_uint, P, P)(E.eglGetProcAddress(b"eglGetPlatformDisplayEXT"))
dpy = P(gpd(0x31D7, gbm, None))
assert E.eglInitialize(dpy, None, None)
E.eglBindAPI(0x30A0)
cfg, n = P(), C.c_int()
E.eglChooseConfig(dpy, (C.c_int * 3)(0x3040, 4, 0x3038), C.byref(cfg), 1, C.byref(n))
ctx = P(E.eglCreateContext(dpy, cfg, None, (C.c_int * 3)(0x3098, 3, 0x3038)))
assert E.eglMakeCurrent(dpy, None, None, ctx)
g.glGetString.restype = C.c_char_p
print(g.glGetString(0x1F01).decode(), "|", g.glGetString(0x1F02).decode(), flush=True)
def shader(kind, src):
    s = g.glCreateShader(kind); p = C.c_char_p(src); g.glShaderSource(s, 1, C.byref(p), None); g.glCompileShader(s); return s
prog = g.glCreateProgram()
g.glAttachShader(prog, shader(0x8B31, b"#version 300 es\nvoid main(){vec2 p=vec2(gl_VertexID&1,gl_VertexID>>1)*4.-1.;gl_Position=vec4(p,0,1);}"))
g.glAttachShader(prog, shader(0x8B30, b"#version 300 es\nprecision highp float;uniform highp sampler2D t;out vec4 c;void main(){c=vec4(texelFetch(t,ivec2(gl_FragCoord.xy),0).r,0,0,1);}"))
g.glLinkProgram(prog); g.glUseProgram(prog)
g.glPixelStorei(0x0CF5, 1); g.glPixelStorei(0x0D05, 1)
def tex(i, w, h):
    t = C.c_uint(); g.glGenTextures(1, C.byref(t)); g.glBindTexture(0x0DE1, t); g.glTexStorage2D(0x0DE1, 1, i, w, h)
    g.glTexParameteri(0x0DE1, 0x2801, 0x2600); g.glTexParameteri(0x0DE1, 0x2800, 0x2600); return t
for a in sys.argv[1:]:
    w, h = map(int, a.split("x")); out = tex(0x8058, w, h); fb = C.c_uint(); g.glGenFramebuffers(1, C.byref(fb)); g.glBindFramebuffer(0x8D40, fb)
    g.glFramebufferTexture2D(0x8D40, 0x8CE0, 0x0DE1, out, 0); src = tex(0x8229, w, h); g.glViewport(0, 0, w, h); bad = frames = 0
    buf = C.create_string_buffer(w * h * 4)
    for k in range(24):
        val = 40 + k * 8; g.glBindTexture(0x0DE1, src); g.glTexSubImage2D(0x0DE1, 0, 0, 0, w, h, 0x1903, 0x1401, bytes([val]) * (w * h))
        g.glClearColor(C.c_float(0), C.c_float(0), C.c_float(0), C.c_float(1)); g.glClear(0x4000); g.glDrawArrays(5, 0, 4); g.glReadPixels(0, 0, w, h, 0x1908, 0x1401, buf)
        wrong = w * h - buf.raw[0::4].count(bytes([val])); frames += wrong > 0; bad = max(bad, wrong)
    print(f"{a}: bad frames {frames}/24, worst {100*bad/(w*h):.1f}% wrong pixels, gl error {g.glGetError():#x}", flush=True)
