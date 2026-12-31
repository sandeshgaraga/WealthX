"""Used by the iPhone build workflow. The photo tour app calls
http://127.0.0.1:8099/<name> when a page has settled; this takes the photo and
answers when it is done.

python3 tool/photographer.py <simulator id> <folder> <seconds before giving up>
"""
import http.server, subprocess, sys, threading, time

sim, folder, limit = sys.argv[1], sys.argv[2], int(sys.argv[3])


def photo(name):
    subprocess.run(['xcrun', 'simctl', 'io', sim, 'screenshot', '--type=jpeg', f'{folder}/{name}.jpg'], timeout=60)


class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        name = ''.join(c for c in self.path if c.isalnum() or c == '-')
        print(time.strftime('%X'), name, flush=True)
        if name != 'done':
            photo(name)
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b'ok')
        if name == 'done':
            threading.Thread(target=server.shutdown).start()


server = http.server.HTTPServer(('127.0.0.1', 8099), Handler)
timer = threading.Timer(limit, lambda: (photo('timed-out'), server.shutdown()))
timer.daemon = True
timer.start()
server.serve_forever()
