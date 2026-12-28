"""Passe les messages MCP de l'agent au jeu tenu par demo.py : relais.py <port>
Le jeu reste ainsi ouvert quand l'agent fait une pause et reprend."""
import socket
import sys

sys.stdin.reconfigure(encoding="utf8")
sys.stdout.reconfigure(encoding="utf8", newline="\n")
lien = socket.create_connection(("127.0.0.1", int(sys.argv[1])))
flux = lien.makefile("rw", encoding="utf8", newline="\n")
for ligne in sys.stdin:
    if ligne.strip():
        flux.write(ligne.rstrip("\r\n") + "\n")
        flux.flush()
        reponse = flux.readline()
        if not reponse:
            break
        if reponse.strip():
            print(reponse.rstrip("\n"), flush=True)
