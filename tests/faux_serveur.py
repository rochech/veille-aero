"""Faux GitHub Pages + faux FreshRSS pour tester actualiser-freshrss.sh."""
import http.server, os, sys, urllib.parse

ANCIEN, NOUVEAU = sys.argv[2], sys.argv[3]
BASCULE = int(sys.argv[4])      # nb de requêtes avant de servir le nouveau fichier
JOURNAL = sys.argv[5]
compteur = {"flux": 0}

class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_GET(self):
        u = urllib.parse.urlparse(self.path)
        if u.path == "/veille.xml":
            compteur["flux"] += 1
            f = NOUVEAU if compteur["flux"] > BASCULE else ANCIEN
            data = open(f, "rb").read()
            self.send_response(200); self.end_headers(); self.wfile.write(data); return
        if u.path == "/fr/i/":
            q = urllib.parse.parse_qs(u.query)
            with open(JOURNAL, "a") as j: j.write(u.query + "\n")
            ok = (q.get("c") == ["feed"] and q.get("a") == ["actualize"] and q.get("id") == ["42"]
                  and q.get("user") == ["moi"] and q.get("token") == ["s&cret"] and q.get("ajax") == ["1"])
            self.send_response(200 if ok else 403); self.end_headers(); return
        self.send_response(404); self.end_headers()

http.server.HTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
