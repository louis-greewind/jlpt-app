#!/usr/bin/env python3
"""Tiny git wrapper (dulwich) since system git is not installed.
usage: jlpt_vc.py commit "msg" | tag NAME "msg" | branch NAME | checkout NAME | log | status | tags"""
import sys, os
from dulwich import porcelain as p
from dulwich.repo import Repo
R = "/run/media/green-wind/PROJECT/IosAPP/jlpt-app"
AUTH = b"Claude <noreply@anthropic.com>"
a = sys.argv[1:]
if not os.path.isdir(R + "/.git"): p.init(R)
os.chdir(R)
c = a[0]
if c == "commit":
    p.add(R, paths=[R])
    h = p.commit(R, message=a[1].encode() + b"\n\nCo-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>", author=AUTH, committer=AUTH)
    print("commit", h.decode()[:10])
elif c == "tag":
    p.tag_create(R, a[1].encode(), message=a[2].encode(), author=AUTH, annotated=True); print("tag", a[1])
elif c == "branch": p.branch_create(R, a[1]); p.update_head(R, "refs/heads/"+a[1]); print("on", a[1])
elif c == "checkout": p.checkout(R, a[1]); print("on", a[1])
elif c == "log":
    for e in p.log(R, max_entries=20) or []: pass
    p.print_log = None
    import io
    p.log(R, max_entries=20, outstream=sys.stdout)
elif c == "status":
    s = p.status(R); print({k: [x if isinstance(x,str) else x.decode() for x in v] for k,v in s.staged.items()}, [x.decode() if isinstance(x,bytes) else x for x in s.unstaged], s.untracked)
elif c == "tags":
    print([t.decode() for t in p.tag_list(R)])
