import pathlib, sys
# 把 bat 文件统一转成 CRLF（cmd 对 LF 换行的多行命令解析会错乱）
for p in sys.argv[1:]:
    path = pathlib.Path(p)
    if not path.exists():
        print(f"skip {p}")
        continue
    data = path.read_bytes()
    text = data.replace(b"\r\n", b"\n").replace(b"\r", b"\n")
    text = text.replace(b"\n", b"\r\n")
    if text != data:
        path.write_bytes(text)
        print(f"CRLF fixed: {p}")
    else:
        print(f"already CRLF: {p}")
