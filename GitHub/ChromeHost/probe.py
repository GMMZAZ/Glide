import json, pathlib, select, struct, subprocess, sys
info=json.loads(pathlib.Path(sys.argv[1]).read_text())
exe=sys.argv[2] if len(sys.argv)>2 else info["path"]
assert subprocess.run([exe, "chrome-extension://invalid/"]).returncode == 1
with subprocess.Popen([exe,info["allowed_origins"][0]],stdin=subprocess.PIPE,stdout=subprocess.PIPE) as p:
    try:
        assert select.select([p.stdout],[],[],6)[0],"timeout"
        length=struct.unpack("<I",p.stdout.read(4))[0]
        assert length<=128
        data=json.loads(p.stdout.read(length))
        print(data)
        assert data=={"state":"ready"}
        def set_gain(value):
            blob=json.dumps({"sensitivity":value}).encode()
            size=struct.pack("<I",len(blob))
            p.stdin.write(size[:2])
            p.stdin.flush()
            p.stdin.write(size[2:]+blob)
            p.stdin.flush()
        for value in (0.5, 1.0, 1.6, 2.4, 3.0):
            set_gain(-1)
            set_gain(value)
            assert select.select([p.stdout],[],[],3)[0],"sin confirmación"
            length=struct.unpack("<I",p.stdout.read(4))[0]
            assert json.loads(p.stdout.read(length))=={"sensitivity":value}
        print("Sensibilidad recibida y aplicada")
        assert p.poll() is None
    finally:
        p.stdin.close()
        p.wait(timeout=3)
    print("Cierre del canal OK")
