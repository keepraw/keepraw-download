#!/usr/bin/env python3
"""Small helper retained for downstream test runners.

The project no longer prompts for a browser password. Production authentication
uses the aria2 RPC token entered in AriaNg.
"""
from pathlib import Path
import sys

if len(sys.argv) != 2:
    raise SystemExit("usage: terminal.py <project-directory>")
project = Path(sys.argv[1])
assert (project / ".env.example").is_file()
assert "ARIA2_RPC_SECRET" in (project / ".env.example").read_text()
print("terminal check passed.")
