"""A stand-in for the metrics endpoint: prints one line per OTLP/HTTP push it receives.

hack/test-codespace-vm.sh points the real otelcol at it and asserts on the first line.
"""
import gzip
import http.server
import sys


def yn(flag):
    return "yes" if flag else "no"


class Sink(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        body = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        encoding = self.headers.get("Content-Encoding", "none")
        raw = gzip.decompress(body) if encoding == "gzip" else body
        # The leading byte is protobuf's length prefix, so only the whole string matches: the key "region", not its value.
        print(
            "POST %s tenant=%s encoding=%s job=%s instance=%s image_tag=%s region=%s cpu=%s target_attrs=%s disk_ids=%s collector_pressure=%s"
            % (
                self.path,
                self.headers.get("X-Scope-OrgID"),
                encoding,
                yn(b"\x06cde-vm" in raw),
                yn(b"instance-label-check" in raw),
                yn(b"\x09image_tag" in raw and b"image-label-check" in raw),
                yn(b"\x06region" in raw and b"region-label-check" in raw),
                yn(b"node_cpu_seconds_total" in raw),
                yn(any(a in raw for a in (b"server.port", b"server.address", b"url.scheme"))),
                yn(b"node_disk_info" in raw or b"node_disk_filesystem_info" in raw),
                yn(b"\x08pressure" in raw),
            ),
            flush=True,
        )
        self.send_response(200)
        self.end_headers()

    def log_message(self, *args):
        pass


http.server.HTTPServer(("127.0.0.1", int(sys.argv[1])), Sink).serve_forever()
