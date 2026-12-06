#!/usr/bin/env python3
"""Recoit les alertes d'Uptime Kuma et lance playbooks/repair.yml.

Ce service ne repare rien lui-meme : tout est dans le playbook.
  Journal en direct : tail -f ~/repair.log
  Mettre en pause   : touch ~/repair.pause
  Reactiver         : rm ~/repair.pause
"""
import hmac
import json
import os
import queue
import subprocess
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

MACHINES = ("web", "web2", "proxy")             # seules machines reparables
PAUSE = os.path.expanduser("~/repair.pause")
LOG = os.path.expanduser("~/repair.log")
alerts = queue.Queue()


def write_log(text):
    with open(LOG, "a") as f:
        f.write(time.strftime("%Y-%m-%d %H:%M:%S ") + text + "\n")


def repair_worker():
    """Une seule reparation a la fois ; les pannes simultanees sont regroupees."""
    while True:
        targets = {alerts.get()}
        time.sleep(5)
        while not alerts.empty():
            targets.add(alerts.get())
        names = ",".join(sorted(targets))
        write_log("DEBUT reparation de " + names)
        start = time.time()
        with open(LOG, "a") as f:
            code = subprocess.call(
                [os.environ["ANSIBLE_PLAYBOOK"], "playbooks/repair.yml",
                 "-e", "target=" + names,
                 "-e", "gns3_host=" + os.environ["GNS3_HOST"],
                 "-e", "gns3_project=" + os.environ["GNS3_PROJECT"]],
                stdout=f, stderr=subprocess.STDOUT)
        write_log("FIN %s : %s en %d s" % (names, "OK" if code == 0 else "ECHEC", time.time() - start))


class Alert(BaseHTTPRequestHandler):
    def reply(self, code):
        self.send_response(code)
        self.end_headers()

    def do_POST(self):
        if not hmac.compare_digest(self.headers.get("X-Token", "").encode(), os.environ["TOKEN"].encode()):
            return self.reply(403)
        try:
            size = min(int(self.headers.get("Content-Length", 0)), 100000)
            message = json.loads(self.rfile.read(size))
            name = message["monitor"]["name"]
            down = message["heartbeat"]["status"] == 0
        except (ValueError, KeyError, TypeError):
            return self.reply(400)              # ex. bouton "Test" de Kuma
        if name in MACHINES and down:
            if os.path.exists(PAUSE):
                write_log(name + " en panne, mais la reparation est en pause")
            else:
                write_log(name + " en panne (alerte de Kuma)")
                alerts.put(name)
        self.reply(200)


if __name__ == "__main__":
    threading.Thread(target=repair_worker, daemon=True).start()
    ThreadingHTTPServer(("0.0.0.0", 5000), Alert).serve_forever()
