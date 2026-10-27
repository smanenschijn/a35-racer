"""Serve the Godot web export (godot/build/web) on localhost without browser caching, for testing."""
import http.server
import os
import socket
import sys


WEB = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'godot', 'build', 'web')


class NoCache(http.server.SimpleHTTPRequestHandler):
    # The export folder is recreated on every export: resolve it per request instead of chdir'ing into it.
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=WEB, **kwargs)

    def end_headers(self):
        self.send_header('Cache-Control', 'no-store')
        super().end_headers()


port = int(sys.argv[1]) if len(sys.argv) > 1 else 5235
class DualStack(http.server.ThreadingHTTPServer):
    """Listen on both ::1 and 127.0.0.1 (browsers resolve localhost either way)."""
    address_family = socket.AF_INET6

    def server_bind(self):
        self.socket.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_V6ONLY, 0)
        super().server_bind()


DualStack(('::', port), NoCache).serve_forever()
