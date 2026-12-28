#!/usr/bin/env python3
"""Vibe Grove: one command for mentors.

Starts the game server (Godot, headless) AND serves the web build on ONE port, so players can
either open  http://<your-address>:9080  in a browser, or join from the desktop game with the
same address. Uses only the Python standard library.

    python3 tools/serve.py                       (macOS, Linux)
    py tools\\serve.py                            (Windows)

How it works: this script listens on the public port. A request for a web page is answered
from export/web. A WebSocket upgrade (the game's network traffic) is passed straight through to
the Godot server, which listens on a private port on this computer only.
"""
import argparse
import asyncio
import gzip
import mimetypes
import os
from pathlib import Path
import re
import shutil
import signal
import socket
import subprocess
import sys
from tempfile import TemporaryDirectory

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.dirname(HERE)
TYPES = {".wasm": "application/wasm", ".js": "text/javascript", ".pck": "application/octet-stream",
         ".html": "text/html; charset=utf-8", ".png": "image/png", ".json": "application/json"}
COMPRESS = {".wasm", ".js", ".html", ".pck", ".json"}
_gzip_cache = {}


def find_godot(explicit):
    if explicit:
        return explicit
    if os.environ.get("GODOT"):
        return os.environ["GODOT"]
    for name in ("godot4", "godot", "Godot"):
        found = shutil.which(name)
        if found:
            return found
    return None


def camp_url(saved):
    address = os.environ.get("VIBE_ACTIVATION_URL", "").strip()
    if not address:
        previous = saved.read_text(encoding="utf-8").strip() if saved.is_file() else ""
        hint = " [%s]" % previous if previous else ""
        address = input("Activation HTTPS address from the camp desk%s: " % hint).strip() or previous
    address = address.removesuffix("/")
    if len(address) > 255 or not re.fullmatch(r"https://[a-z0-9-]+(?:\.[a-z0-9-]+)+(?:/[a-z0-9-]+)*", address):
        sys.exit("Use the HTTPS address only, without a query, port or card code.")
    saved.parent.mkdir(parents=True, exist_ok=True)
    saved.write_text(address + "\n", encoding="utf-8")
    return address


def check_host(godot, web_root):
    try:
        version = subprocess.check_output([godot, "--version"], text=True, timeout=15).strip()
    except (OSError, subprocess.SubprocessError):
        sys.exit("Cannot run Godot. Set GODOT to the Godot 4.8 executable.")
    if not version.startswith("4.8."):
        sys.exit("This build needs Godot 4.8. Found " + version)
    for name in ("index.html", "index.js", "index.wasm", "index.pck"):
        path = Path(web_root) / name
        if not path.is_file() or path.stat().st_size < 1024:
            sys.exit("Missing or incomplete web export: " + name)
    print("Python %s, Godot %s and browser files found." % (sys.version.split()[0], version), flush=True)
    # A fresh checkout needs Godot's script class cache before a headless launch.
    subprocess.run([godot, "--headless", "--path", GAME, "--import"], check=True)
    with TemporaryDirectory() as tmp:
        for suite in ("data", "rules"):
            result = subprocess.run([godot, "--headless", "--path", GAME, "res://tests/run_tests.tscn"],
                                    env=dict(os.environ, TEST_ONLY=suite, TEST_TMP=tmp), timeout=90,
                                    text=True, errors="replace", stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            summary = re.search(r"\d+ checks, 0 failed", result.stdout)
            if result.returncode or not summary or "SCRIPT ERROR:" in result.stdout:
                sys.exit(result.stdout + "\nGodot " + suite + " checks failed.")
            print(suite, summary.group())
    print("Host checks passed. Test Wi-Fi from another laptop after starting the game.")


def lan_addresses():
    found = set()
    try:
        for info in socket.getaddrinfo(socket.gethostname(), None, socket.AF_INET):
            found.add(info[4][0])
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
            s.connect(("10.255.255.255", 1))   # no packet is sent; this just picks the Wi-Fi/LAN interface
            found.add(s.getsockname()[0])
    except OSError:
        pass
    return sorted(a for a in found if not a.startswith("127."))


async def pipe(reader, writer):
    try:
        while True:
            data = await reader.read(65536)
            if not data:
                break
            writer.write(data)
            await writer.drain()
    except (ConnectionError, asyncio.CancelledError):
        pass
    finally:
        try:
            writer.close()
        except Exception:
            pass


async def handle(reader, writer, args):
    try:
        head = await asyncio.wait_for(reader.readuntil(b"\r\n\r\n"), timeout=10)
    except (asyncio.IncompleteReadError, asyncio.LimitOverrunError, asyncio.TimeoutError, ConnectionError):
        writer.close()
        return
    lines = head.decode("latin-1").split("\r\n")
    try:
        method, target, _ = lines[0].split(" ", 2)
    except ValueError:
        writer.close()
        return
    headers = {}
    for line in lines[1:]:
        if ":" in line:
            k, v = line.split(":", 1)
            headers[k.strip().lower()] = v.strip()
    if headers.get("upgrade", "").lower() == "websocket":
        try:
            back_r, back_w = await asyncio.open_connection("127.0.0.1", args.internal_port)
        except OSError:
            print("A player tried to join, but the Godot game server is not answering on port %d. Is it still running?" % args.internal_port)
            writer.close()
            return
        back_w.write(head)          # pass the handshake through untouched
        await back_w.drain()
        await asyncio.gather(pipe(reader, back_w), pipe(back_r, writer))
        return
    await serve_file(method, target, headers, writer, args)


CHECK_PAGE = b"""<!doctype html><meta charset=utf-8><title>Vibe Grove check</title>
<body style="font:16px sans-serif;max-width:40em;margin:2em auto"><h2>Vibe Grove connection check</h2><pre id=o></pre>
<script>
const o=document.getElementById('o'), log=t=>o.textContent+=t+'\\n';
log('Page address: '+location.href);
log('Browser: '+navigator.userAgent);
const url=(location.protocol=='https:'?'wss://':'ws://')+location.host+'/';
log('Opening '+url+' ...');
const ws=new WebSocket(url);
const t=setTimeout(()=>log('No answer after 8 seconds.'),8000);
ws.onopen=()=>{clearTimeout(t);log('OK: the WebSocket connected. The server side works. If the game still fails, a browser extension or the game build is at fault.');ws.close()};
ws.onerror=()=>log('ERROR: the WebSocket could not connect.');
ws.onclose=e=>log('Closed: code '+e.code+(e.reason?' reason '+e.reason:''));
</script>"""


async def serve_file(method, target, headers, writer, args):
    path = target.split("?", 1)[0].split("#", 1)[0]
    if path == "/check":
        writer.write(b"HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % len(CHECK_PAGE) + CHECK_PAGE)
        await writer.drain()
        writer.close()
        return
    rel = os.path.normpath(path.lstrip("/")) or "index.html"
    if rel in (".", ""):
        rel = "index.html"
    full = os.path.abspath(os.path.join(args.web_root, rel))
    root = os.path.abspath(args.web_root)
    if method not in ("GET", "HEAD") or not (full == root or full.startswith(root + os.sep)) or not os.path.isfile(full):
        body = b"Not found. Has the web build been exported? Run tools/export_web.sh first."
        writer.write(b"HTTP/1.1 404 Not Found\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % len(body) + (body if method != "HEAD" else b""))
    else:
        ext = os.path.splitext(full)[1].lower()
        with open(full, "rb") as f:
            body = f.read()
        extra = ""
        if ext in COMPRESS and "gzip" in headers.get("accept-encoding", ""):
            if full not in _gzip_cache:
                _gzip_cache[full] = gzip.compress(body, 6)
            body = _gzip_cache[full]
            extra = "Content-Encoding: gzip\r\n"
        ctype = TYPES.get(ext) or mimetypes.guess_type(full)[0] or "application/octet-stream"
        writer.write(("HTTP/1.1 200 OK\r\nContent-Type: %s\r\nContent-Length: %d\r\n%s"
                      "Cache-Control: no-cache\r\n"
                      "Cross-Origin-Opener-Policy: same-origin\r\nCross-Origin-Embedder-Policy: require-corp\r\n"
                      "Connection: close\r\n\r\n" % (ctype, len(body), extra)).encode() + (body if method != "HEAD" else b""))
    try:
        await writer.drain()
    except ConnectionError:
        pass
    writer.close()


async def main_async(args, godot_proc):
    server = await asyncio.start_server(lambda r, w: handle(r, w, args), "0.0.0.0", args.port)
    print("\nVibe Grove is running.")
    print("  In a browser:  http://localhost:%d" % args.port)
    for a in lan_addresses():
        print("  Others on your Wi-Fi/network:  http://%s:%d   (desktop game: type %s:%d)" % (a, args.port, a, args.port))
    print("  Trouble connecting? Open  http://<address>:%d/check  in the browser for a test page." % args.port)
    print("  Press Ctrl+C to stop.\n")
    async with server:
        while True:
            if godot_proc is not None and godot_proc.poll() is not None:
                print("The Godot server stopped (exit code %s). Stopping." % godot_proc.returncode)
                return
            await asyncio.sleep(1)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    mode = ap.add_mutually_exclusive_group()
    mode.add_argument("--check", action="store_true", help="check the host setup without serving the game")
    mode.add_argument("--camp", action="store_true", help="set or reuse the camp desk's activation address")
    ap.add_argument("--port", type=int, default=9080, help="public port (default 9080)")
    ap.add_argument("--internal-port", type=int, default=0, help="private port for the Godot server (default: port + 1)")
    ap.add_argument("--godot", help="path to the Godot 4 program (or set GODOT)")
    ap.add_argument("--web-root", default=os.path.join(GAME, "export", "web"), help="folder with the exported web build")
    ap.add_argument("--save", default="", help="progress file (default: Godot's user folder)")
    ap.add_argument("--mentor-code", default="", help="secret word that lets mentors roam freely")
    ap.add_argument("--no-godot", action="store_true", help="do not start Godot; one is already running on the internal port")
    args = ap.parse_args()
    if args.no_godot and (args.camp or args.check):
        ap.error("--camp and --check require a local Godot installation")
    args.internal_port = args.internal_port or args.port + 1
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))   # so the Godot server is stopped too
    proc = None
    if not args.no_godot:
        godot = find_godot(args.godot)
        if not godot:
            sys.exit("Godot was not found. Install Godot 4, then run:  python3 tools/serve.py --godot /path/to/godot   (or set GODOT)")
        if args.check:
            check_host(godot, args.web_root)
            return
        if args.camp:
            cache = Path(GAME) / ".godot"
            if not (cache / "global_script_class_cache.cfg").is_file():
                check_host(godot, args.web_root)
            os.environ["VIBE_ACTIVATION_URL"] = camp_url(cache / "activation-url.txt")
            print("Molly's activation link:", os.environ["VIBE_ACTIVATION_URL"])
        cmd = [godot, "--headless", "--path", GAME, "--", "--server", "--port", str(args.internal_port), "--bind", "127.0.0.1"]
        if args.save:
            cmd += ["--save", args.save]
        if args.mentor_code:
            cmd += ["--mentor-code", args.mentor_code]
        proc = subprocess.Popen(cmd)
    try:
        asyncio.run(main_async(args, proc))
    except KeyboardInterrupt:
        pass
    finally:
        if proc is not None and proc.poll() is None:
            proc.terminate()   # Godot saves everybody's progress when it is asked to stop
            try:
                proc.wait(timeout=5)
            except subprocess.TimeoutExpired:
                proc.kill()


if __name__ == "__main__":
    main()
