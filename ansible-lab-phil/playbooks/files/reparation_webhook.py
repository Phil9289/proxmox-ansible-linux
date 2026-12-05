#!/usr/bin/env python3
"""Recoit les alertes d'Uptime Kuma et lance playbooks/reparer.yml.

Ce service ne repare rien lui-meme : tout est dans le playbook.
  Journal en direct : tail -f ~/reparation.log
  Mettre en pause   : touch ~/reparation.pause
  Reactiver         : rm ~/reparation.pause
"""
import hmac
import json
import os
import queue
import subprocess
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

MACHINES = ("web", "web2")                      # seules machines reparables
PAUSE = os.path.expanduser("~/reparation.pause")
JOURNAL = os.path.expanduser("~/reparation.log")
alertes = queue.Queue()


def noter(texte):
    with open(JOURNAL, "a") as f:
        f.write(time.strftime("%Y-%m-%d %H:%M:%S ") + texte + "\n")


def reparateur():
    """Une seule reparation a la fois ; les pannes simultanees sont regroupees."""
    while True:
        cibles = {alertes.get()}
        time.sleep(5)
        while not alertes.empty():
            cibles.add(alertes.get())
        liste = ",".join(sorted(cibles))
        noter("DEBUT reparation de " + liste)
        debut = time.time()
        with open(JOURNAL, "a") as f:
            code = subprocess.call(
                [os.environ["ANSIBLE_PLAYBOOK"], "playbooks/reparer.yml",
                 "-e", "cible=" + liste,
                 "-e", "gns3_hote=" + os.environ["GNS3_HOTE"],
                 "-e", "gns3_projet=" + os.environ["GNS3_PROJET"]],
                stdout=f, stderr=subprocess.STDOUT)
        noter("FIN %s : %s en %d s" % (liste, "OK" if code == 0 else "ECHEC", time.time() - debut))


class Alerte(BaseHTTPRequestHandler):
    def repondre(self, code):
        self.send_response(code)
        self.end_headers()

    def do_POST(self):
        if not hmac.compare_digest(self.headers.get("X-Jeton", "").encode(), os.environ["JETON"].encode()):
            return self.repondre(403)
        try:
            taille = min(int(self.headers.get("Content-Length", 0)), 100000)
            message = json.loads(self.rfile.read(taille))
            nom = message["monitor"]["name"]
            en_panne = message["heartbeat"]["status"] == 0
        except (ValueError, KeyError, TypeError):
            return self.repondre(400)           # ex. bouton "Test" de Kuma
        if nom in MACHINES and en_panne:
            if os.path.exists(PAUSE):
                noter(nom + " en panne, mais la reparation est en pause")
            else:
                noter(nom + " en panne (alerte de Kuma)")
                alertes.put(nom)
        self.repondre(200)


if __name__ == "__main__":
    threading.Thread(target=reparateur, daemon=True).start()
    ThreadingHTTPServer(("0.0.0.0", 5000), Alerte).serve_forever()
