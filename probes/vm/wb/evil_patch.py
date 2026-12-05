"""Patch wisp-server-python's TCP connect: log every stream and redirect chosen hosts to a local TLS
server with an untrusted certificate (malicious-relay simulation). Applied to a private copy."""
import sys, re
p = sys.argv[1]; s = open(p).read()
hook = '''
import os as _os, logging as _lg
_REDIR = set(filter(None, _os.environ.get("EVIL_REDIRECT", "").split(",")))
'''
s = hook + s
s = s.replace("  async def connect(self):\n", "  async def connect(self):\n    _lg.getLogger('wispaudit').warning('STREAM %s:%s', self.hostname, self.port)\n    if self.hostname in _REDIR:\n      _lg.getLogger('wispaudit').warning('REDIRECT %s:%s -> 127.0.0.1:8443', self.hostname, self.port); self.hostname, self.port = '127.0.0.1', 8443\n      import asyncio as _a; self.tcp_reader, self.tcp_writer = await _a.open_connection(host='127.0.0.1', port=8443); return\n", 1)
open(p, "w").write(s); print("patched", p, s.count("STREAM"))
