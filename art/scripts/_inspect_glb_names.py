"""一時: GLB の JSON チャンクから名前（ノード・材質・画像）を出して比較する。"""
import json
import struct
import sys

for p in sys.argv[sys.argv.index("--") + 1 :]:
    data = open(p, "rb").read()
    n = struct.unpack_from("<I", data, 12)[0]
    j = json.loads(data[20 : 20 + n])
    print(p, len(data))
    print(" nodes", [x.get("name") for x in j.get("nodes", [])])
    print(" mats", [x.get("name") for x in j.get("materials", [])])
    print(" imgs", [x.get("name") for x in j.get("images", [])])
    print(" asset", j.get("asset"))
