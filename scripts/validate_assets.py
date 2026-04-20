#!/usr/bin/env python3
from __future__ import annotations
import argparse, json
from pathlib import Path


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--manifest', required=True)
    parser.add_argument('--root', required=True)
    args = parser.parse_args()
    root = Path(args.root)
    manifest = json.loads(Path(args.manifest).read_text())
    missing = []
    for domain, entries in manifest.get('expected_packages', {}).items():
        for key, rel in entries.items():
            if rel == 'evalplus':
                continue
            path = root / rel
            if not path.exists():
                missing.append((domain, key, str(path)))
    if missing:
        print('Missing assets:')
        for item in missing:
            print('	'.join(item))
        raise SystemExit(1)
    print('All expected assets are present.')

if __name__ == '__main__':
    main()
