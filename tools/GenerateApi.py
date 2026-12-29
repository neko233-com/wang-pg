#!/usr/bin/env python3
"""Generate reviewed package API HTML with exact compiler symbols; no acquisition."""
import argparse, pathlib, secrets, shutil, subprocess, sys
root=pathlib.Path(__file__).resolve().parent.parent
p=argparse.ArgumentParser()
p.add_argument("--wang-root",type=pathlib.Path,required=True)
p.add_argument("--wang",type=pathlib.Path,required=True)
p.add_argument("--component",choices=['root', 'pool'],default="root")
p.add_argument("--lock-owner",type=pathlib.Path)
p.add_argument("--cache-root",type=pathlib.Path)
p.add_argument("--locked-alias")
p.add_argument("--check",action="store_true")
args=p.parse_args()
tool=args.wang_root.resolve(strict=True); target=root if args.component=="root" else root/args.component
profile="reviewed-api-"+secrets.token_hex(12); temporary=tool/"build/external-api-reference"/profile
if temporary.exists():raise ValueError("unexpected existing temporary profile")
cmd=[sys.executable,"-B",str(tool/"scripts/build-external-api-reference.py"),"--wang",str(args.wang.resolve(strict=True)),"--metadata",str(target/"docs/Metadata.json"),"--profile",profile]
if args.component=="root":
    if args.lock_owner or args.cache_root or args.locked_alias: p.error("root selects current checked entry directly")
    cmd+=["--project",str(root)]
else:
    if not (args.lock_owner and args.cache_root and args.locked_alias):p.error("child requires exact lock owner, cache root and alias")
    cmd+=["--lock-owner",str(args.lock_owner.resolve(strict=True)),"--cache-root",str(args.cache_root.resolve(strict=True)),"--locked-alias",args.locked_alias]
try:
    subprocess.run(cmd,cwd=tool,check=True,timeout=120)
    for name in ("index.html","inventory.json","search.json","en/index.html","zh-CN/index.html"):
        source=temporary/name; data=source.read_bytes()
        if len(data)>4*1024*1024:raise ValueError("generated output exceeds cap")
        dest=target/"docs/api"/name
        if args.check:
            if dest.read_bytes()!=data:raise ValueError("stale generated API: "+name)
        else:
            dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(data)
finally:
    if temporary.exists():shutil.rmtree(temporary)
