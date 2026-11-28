"""Launch only the independent climate API and its common web dashboard."""
import socket
from threading import Thread
from time import sleep
import webbrowser
import uvicorn
from climate_api import app

def main():
    with socket.socket() as listener:
        listener.bind(("127.0.0.1", 0))
        port = listener.getsockname()[1]
        server = uvicorn.Server(uvicorn.Config(app, host="127.0.0.1", port=port, access_log=False))
        def open_form():
            while not server.started and not server.should_exit:
                sleep(0.05)
            if server.started:
                webbrowser.open(f"http://127.0.0.1:{port}/climate")
        Thread(target=open_form, daemon=True).start()
        server.run(sockets=[listener])

if __name__ == "__main__":
    main()
