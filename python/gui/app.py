"""Run from repo root: python python/gui/app.py (standard library only)."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import argparse
import json
import webbrowser
import threading
from energy_model import compare, compare_seasons, DEFAULTS, AIRCRAFT_INPUTS, PRESETS
from weather_import import june_path, import_june
from hil import BENCH

HTML=Path(__file__).with_name("index.html")

class Handler(BaseHTTPRequestHandler):
    def send(self, data, code, mime):
        self.send_response(code)
        self.send_header("Content-Type",mime)
        self.send_header("Content-Length",str(len(data)))
        self.send_header("Cache-Control","no-store")
        self.end_headers(); self.wfile.write(data)
    def do_GET(self):
        if self.path=="/": self.send(HTML.read_bytes(),200,"text/html; charset=utf-8")
        elif self.path=="/api/defaults": self.send(json.dumps(DEFAULTS).encode(),200,"application/json")
        elif self.path=="/api/design": self.send(json.dumps({"inputs":AIRCRAFT_INPUTS,"presets":PRESETS}).encode(),200,"application/json")
        elif self.path=="/api/weather": self.send(json.dumps({"june":june_path().exists()}).encode(),200,"application/json")
        elif self.path=="/api/hil/status": self.send(json.dumps(BENCH.status(),allow_nan=False).encode(),200,"application/json")
        elif self.path=="/dashboard.js": self.send(HTML.with_name("dashboard.js").read_bytes(),200,"text/javascript; charset=utf-8")
        else: self.send(b"Not found",404,"text/plain")
    def do_POST(self):
        try:
            if self.headers.get("Origin") not in (None, f"http://127.0.0.1:{self.server.server_port}", f"http://localhost:{self.server.server_port}"):
                raise ValueError("Only local dashboard requests are allowed")
            if self.headers.get_content_type()!="application/json": raise ValueError("Expected application/json")
            length=int(self.headers.get("Content-Length",0))
            if not 0 < length <= 20000: raise ValueError("Invalid request size")
            raw=json.loads(self.rfile.read(length))
            if not isinstance(raw,dict): raise ValueError("Expected parameter object")
            if self.path=="/api/simulate": result=compare(raw)
            elif self.path=="/api/scenarios": result=compare_seasons(raw)
            elif self.path=="/api/import-june":
                try: result=import_june()
                except Exception as e: raise ValueError("June import failed: "+str(e))
            elif self.path=="/api/hil/demo": BENCH.demo(raw);result=BENCH.status()
            elif self.path=="/api/hil/config": BENCH.configure(raw);result=BENCH.status()
            elif self.path=="/api/hil/connect": BENCH.connect(raw);result=BENCH.status()
            elif self.path=="/api/hil/disconnect": BENCH.disconnect();result=BENCH.status()
            else: return self.send(b"Not found",404,"text/plain")
            self.send(json.dumps(result,allow_nan=False).encode(),200,"application/json")
        except (ValueError,TypeError,KeyError) as e:
            self.send(json.dumps({"error":str(e)}).encode(),400,"application/json")
        except Exception as e:
            self.log_error("Simulation failed: %s",e)
            self.send(b'{"error":"Simulation failed; see terminal."}',500,"application/json")

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--port",type=int,default=8050)
    parser.add_argument("--no-browser",action="store_true")
    args=parser.parse_args()
    server=ThreadingHTTPServer(("127.0.0.1",args.port),Handler)
    url=f"http://127.0.0.1:{args.port}"
    print(f"UMBRA EE-1 dashboard: {url} (Ctrl+C to stop)",flush=True)
    if not args.no_browser: threading.Timer(.5,lambda:webbrowser.open(url)).start()
    try: server.serve_forever()
    except KeyboardInterrupt: pass
    finally: BENCH.disconnect();server.server_close()
if __name__=="__main__": main()
