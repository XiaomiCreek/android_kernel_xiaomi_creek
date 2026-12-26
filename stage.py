#!/usr/bin/env python3
"""stage.py OUT SRC PREBUILTS LISTS DEST: stage built + prebuilt modules into DEST/<partition>/."""
import os, shutil, sys

OUT, SRC, PREBUILTS, LISTS, DEST = sys.argv[1:6]
OLD = ('/video-driver-vendor/', '/graphics-kernel/', '/graphics-kernel-vendor/', '/xiaomi-hw/gsim/')
have = {}

for top in (OUT, SRC):
    for w, ds, fs in os.walk(top):
        ds[:] = [d for d in ds if d not in ('source', '.git')]
        for f in fs:
            p = os.path.join(w, f)
            if not f.endswith('.ko') or os.path.islink(p) or any(o in p[len(top):] for o in OLD):
                continue
            n = {'wlan.ko': 'qca_cld3_wlan.ko'}.get(f, f)
            have[n] = p

# Stock/prebuilt overrides (proprietary or fallback modules)
for w, ds, fs in os.walk(PREBUILTS):
    for f in fs:
        if f.endswith('.ko'):
            have[f] = os.path.join(w, f)

for part in ('vendor_ramdisk', 'vendor_dlkm', 'system_dlkm'):
    names = open(os.path.join(LISTS, part, 'modules.list')).read().split()
    miss = [n for n in names if os.path.basename(n) not in have]
    if miss:
        sys.exit('%s: not built or prebuilt: %s' % (part, ' '.join(miss)))
    for n in names:
        d = os.path.join(DEST, part, n)
        os.makedirs(os.path.dirname(d), exist_ok=True)
        shutil.copyfile(have[os.path.basename(n)], d)
    print('staged', part, len(names))
