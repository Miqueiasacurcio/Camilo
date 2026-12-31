import os
import sys
import time
from datetime import datetime, timezone
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen


DEFAULT_SUPABASE_URL = "https://ebosrgokqbvsjlqxalzl.supabase.co"
DEFAULT_PUBLISHABLE_KEY = "sb_publishable_IMOmGw63-zq-zWvTF93mqQ_1KZ-1yFR"


def ping_supabase() -> tuple[int, str]:
    supabase_url = (os.getenv("SUPABASE_URL") or DEFAULT_SUPABASE_URL).rstrip("/")
    publishable_key = os.getenv("SUPABASE_PUBLISHABLE_KEY") or DEFAULT_PUBLISHABLE_KEY

    url = f"{supabase_url}/rest/v1/keepalive_check?select=id&limit=1"
    request = Request(
        url,
        headers={
            "apikey": publishable_key,
            "Authorization": f"Bearer {publishable_key}",
            "Accept": "application/json",
            "User-Agent": "diaria-supabase-keepalive/1.0",
        },
        method="GET",
    )

    with urlopen(request, timeout=30) as response:
        return response.status, response.read(256).decode("utf-8", "replace")


def main() -> int:
    now = datetime.now(timezone.utc).isoformat(timespec="seconds")

    for attempt in range(1, 4):
        try:
            status, body = ping_supabase()
            if status == 200:
                print(f"{now} Consulta ao banco concluída (HTTP {status}).")
                return 0

            print(
                f"{now} Tentativa {attempt}: HTTP {status}: {body}",
                file=sys.stderr,
            )
        except HTTPError as error:
            print(
                f"{now} Tentativa {attempt}: HTTP {error.code}",
                file=sys.stderr,
            )
        except (URLError, TimeoutError, OSError) as error:
            print(
                f"{now} Tentativa {attempt}: falha de conexão: {error}",
                file=sys.stderr,
            )

        if attempt < 3:
            time.sleep(10)

    print(f"{now} Keepalive falhou após 3 tentativas.", file=sys.stderr)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
