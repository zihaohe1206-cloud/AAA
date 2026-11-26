import sys, tiktoken
enc = tiktoken.get_encoding("o200k_base")
for p in sys.argv[1:]:
    t = open(p, encoding="utf-8").read()
    n = len(enc.encode(t)); cjk = sum(1 for c in t if '\u3400' <= c <= '\u9fff' or '\uff00' <= c <= '\uffef' or '\u3000' <= c <= '\u303f')
    print(f"{p}: chars={len(t)} cjk={cjk} o200k_tokens={n} chars_per_token={len(t)/n:.2f}")
