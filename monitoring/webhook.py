import json, datetime
from http.server import BaseHTTPRequestHandler, HTTPServer

class H(BaseHTTPRequestHandler):
    def do_POST(self):
        data = json.loads(self.rfile.read(int(self.headers['Content-Length'])))
        for a in data['alerts']:
            print(datetime.datetime.now().strftime('%H:%M:%S'), a['status'].upper(), a['labels']['alertname'], flush=True)
        self.send_response(200)
        self.end_headers()

HTTPServer(('127.0.0.1', 5001), H).serve_forever()
