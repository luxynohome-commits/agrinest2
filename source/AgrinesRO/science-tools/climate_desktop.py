"""Launch only the independent climate API and its common web dashboard."""
import os
from pathlib import Path
import socket
import sys
from threading import Thread
from time import sleep
import webbrowser
import uvicorn
from climate_api import app

def main():
    data_dir = Path(os.getenv('LOCALAPPDATA') or (Path.home()/'.local'/'share'))/'AgrinesRO'/'climate'
    os.environ.setdefault('AGRINEST_CLIMATE_DB_PATH', str(data_dir/'climate.sqlite3'))
    with socket.socket() as listener:
        listener.bind(("127.0.0.1", 0))
        port = listener.getsockname()[1]
        server = uvicorn.Server(uvicorn.Config(app, host="127.0.0.1", port=port, access_log=False, log_config=None))
        def open_form():
            while not server.started and not server.should_exit:
                sleep(0.05)
            if server.started:
                url = f"http://127.0.0.1:{port}/climate"
                if "--no-browser" in sys.argv:
                    print(url, flush=True)
                else:
                    webbrowser.open(url)
        Thread(target=open_form, daemon=True).start()
        server.run(sockets=[listener])

if __name__ == "__main__":
    main()
