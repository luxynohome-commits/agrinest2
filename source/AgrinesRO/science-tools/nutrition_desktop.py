"""Launch the installed nutrition form against its own loopback science API."""
import os
import socket
import sys
from threading import Thread
from time import sleep
import webbrowser

import uvicorn



def main():
    if "--climate" in sys.argv:
        # Dispatch before importing the nutrition service: independent process/runtime.
        from climate_desktop import main as climate_main
        return climate_main()
    from scientific_api import app, nutrition_ui
    if not (nutrition_ui / "index.html").is_file():
        raise SystemExit("Nutrition UI bundle is missing from this installation")
    with socket.socket() as listener:
        listener.bind(("127.0.0.1", 0))
        port = listener.getsockname()[1]
        route = ("/soil" if "--soil" in sys.argv
                 else "/nutrition/" if "--nutrition" in sys.argv or ("--no-browser" in sys.argv and "--home" not in sys.argv)
                 else "/")
        url = f"http://127.0.0.1:{port}{route}"
        server = uvicorn.Server(uvicorn.Config(
            app, host="127.0.0.1", port=port, access_log=False, log_config=None,
        ))

        def open_form():
            while not server.started and not server.should_exit:
                sleep(0.05)
            if server.started:
                if "--no-browser" in sys.argv:
                    print(url, flush=True)
                else:
                    webbrowser.open(url)

        Thread(target=open_form, daemon=True).start()
        server.run(sockets=[listener])


if __name__ == "__main__":
    main()
