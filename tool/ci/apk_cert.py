#!/usr/bin/env python3
"""Print the SHA-256 of each signer certificate in an APK's v2/v3 signature block."""
import struct, sys, hashlib

def certs(path):
    d = open(path, 'rb').read()
    eocd = d.rfind(b'PK\x05\x06')
    cd_off = struct.unpack('<I', d[eocd + 16:eocd + 20])[0]
    assert d[cd_off - 16:cd_off] == b'APK Sig Block 42', 'no APK signing block'
    size = struct.unpack('<Q', d[cd_off - 24:cd_off - 16])[0]
    blk = d[cd_off - size - 8:cd_off - 24]
    pos = 8
    out = {}
    while pos < len(blk):
        ln = struct.unpack('<Q', blk[pos:pos + 8])[0]
        bid = struct.unpack('<I', blk[pos + 8:pos + 12])[0]
        val = blk[pos + 12:pos + 8 + ln]
        pos += 8 + ln
        if bid not in (0x7109871a, 0xf05368c0):
            continue
        name = 'v2' if bid == 0x7109871a else 'v3'
        def lp(b, o):
            n = struct.unpack('<I', b[o:o + 4])[0]
            return b[o + 4:o + 4 + n], o + 4 + n
        signers, _ = lp(val, 0)
        o = 0
        while o < len(signers):
            signer, o = lp(signers, o)
            sd, _ = lp(signer, 0)
            digests, p = lp(sd, 0)
            cl, p = lp(sd, p)
            q = 0
            while q < len(cl):
                c, q = lp(cl, q)
                out.setdefault(name, []).append(hashlib.sha256(c).hexdigest())
    return out

for f in sys.argv[1:]:
    print(f, certs(f))
