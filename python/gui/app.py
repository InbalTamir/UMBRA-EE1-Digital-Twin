"""Run from repo root: python python/gui/app.py (standard library only)."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import argparse
import json
import webbrowser
import threading
from energy_model import compare, DEFAULTS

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
        else: self.send(b"Not found",404,"text/plain")
    def do_POST(self):
        if self.path!="/api/simulate": return self.send(b"Not found",404,"text/plain")
        try:
            length=int(self.headers.get("Content-Length",0))
            if not 0 < length <= 20000: raise ValueError("Invalid request size")
            raw=json.loads(self.rfile.read(length))
            if not isinstance(raw,dict): raise ValueError("Expected parameter object")
            result=compare(raw)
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
    finally: server.server_close()
if __name__=="__main__": main()
