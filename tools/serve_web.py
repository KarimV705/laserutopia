#!/usr/bin/env python3
"""Serve the web build over HTTPS on the local network, to play from a phone.

    godot --headless --path . --export-release "Web" build/web/index.html
    python3 tools/serve_web.py [address] [port]

Godot on the web needs a secure context, so plain http works only on
localhost. This makes a self-signed certificate (build/cert.pem) once; the
phone's browser warns about it the first time: choose "proceed anyway".

Every response is sent with "no-cache", so a device always gets the latest
build. Earlier builds installed a caching service worker (PWA); a device that
still has one is sent a replacement that clears the cache, unregisters itself
and reloads the page.
"""
import http.server
import os
import socket
import ssl
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WEB = os.path.join(ROOT, "build", "web")
CERT = os.path.join(ROOT, "build", "cert.pem")
KEY = os.path.join(ROOT, "build", "key.pem")


# Replaces the old caching service worker on devices that still run it.
CLEAR_SERVICE_WORKER = b"""
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (event) => event.waitUntil((async () => {
  for (const key of await caches.keys()) await caches.delete(key);
  await self.registration.unregister();
  for (const client of await self.clients.matchAll()) client.navigate(client.url);
})()));
"""


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=WEB, **kwargs)

    def end_headers(self):
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()

    def do_GET(self):
        path = self.path.split("?")[0]
        if path.endswith(".service.worker.js") and not os.path.exists(os.path.join(WEB, path.lstrip("/"))):
            self.send_response(200)
            self.send_header("Content-Type", "text/javascript")
            self.send_header("Content-Length", str(len(CLEAR_SERVICE_WORKER)))
            self.end_headers()
            self.wfile.write(CLEAR_SERVICE_WORKER)
            return
        super().do_GET()


def lan_address():
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
        s.connect(("192.168.0.1", 9))  # no packet is sent; picks the LAN interface
        return s.getsockname()[0]


def main():
    address = sys.argv[1] if len(sys.argv) > 1 else lan_address()
    port = int(sys.argv[2]) if len(sys.argv) > 2 else 8443
    if not os.path.exists(os.path.join(WEB, "index.html")):
        sys.exit("No build in build/web: export the Web preset first.")
    if not os.path.exists(CERT):
        subprocess.run(["openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-days", "365",
                        "-keyout", KEY, "-out", CERT, "-subj", "/CN=LaserUtopia local",
                        "-addext", f"subjectAltName=IP:{address},DNS:localhost"],
                       check=True, capture_output=True)

    server = http.server.ThreadingHTTPServer((address, port), Handler)
    context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    context.load_cert_chain(CERT, KEY)
    server.socket = context.wrap_socket(server.socket, server_side=True)
    print(f"Open https://{address}:{port}/ on a device in the same network (Ctrl+C to stop)")
    server.serve_forever()


if __name__ == "__main__":
    main()
