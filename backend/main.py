from fastapi import FastAPI
from fastapi.responses import RedirectResponse, StreamingResponse
import httpx, yt_dlp, os

app = FastAPI()

SPOTIFY_CLIENT_ID = os.environ["SPOTIFY_CLIENT_ID"]
SPOTIFY_CLIENT_SECRET = os.environ["SPOTIFY_CLIENT_SECRET"]
REDIRECT_URI = os.environ["SPOTIFY_REDIRECT_URI"]
TOKENS = {}

@app.get("/spotify/login")
def login():
    url = (
        "https://accounts.spotify.com/authorize"
        f"?client_id={SPOTIFY_CLIENT_ID}&response_type=code"
        f"&redirect_uri={REDIRECT_URI}"
        "&scope=playlist-read-private%20user-library-read"
    )
    return RedirectResponse(url)

@app.get("/spotify/callback")
async def callback(code: str):
    async with httpx.AsyncClient() as c:
        r = await c.post("https://accounts.spotify.com/api/token", data={
            "grant_type": "authorization_code", "code": code,
            "redirect_uri": REDIRECT_URI,
            "client_id": SPOTIFY_CLIENT_ID, "client_secret": SPOTIFY_CLIENT_SECRET,
        })
        j = r.json()
        TOKENS["access"] = j["access_token"]
        TOKENS["refresh"] = j["refresh_token"]
    return RedirectResponse("spotifyoffline://auth-done")

async def spotify_get(path: str):
    async with httpx.AsyncClient() as c:
        r = await c.get(f"https://api.spotify.com/v1{path}", headers={"Authorization": f"Bearer {TOKENS['access']}"})
        return r.json()

@app.get("/playlists")
async def playlists():
    return await spotify_get("/me/playlists?limit=50")

@app.get("/playlists/{playlist_id}/tracks")
async def tracks(playlist_id: str):
    return await spotify_get(f"/playlists/{playlist_id}/tracks")

@app.get("/search")
async def search(q: str):
    return await spotify_get(f"/search?type=track&q={q}")

def resolve_youtube(title: str, artist: str):
    query = f"{artist} {title} audio"
    opts = {"format": "bestaudio", "noplaylist": True, "quiet": True, "default_search": "ytsearch1"}
    with yt_dlp.YoutubeDL(opts) as ydl:
        info = ydl.extract_info(query, download=False)
        entry = info["entries"][0] if "entries" in info else info
        return entry["url"]

@app.get("/download")
async def download(title: str, artist: str):
    stream_url = resolve_youtube(title, artist)
    async def gen():
        async with httpx.AsyncClient() as c:
            async with c.stream("GET", stream_url) as r:
                async for chunk in r.aiter_bytes():
                    yield chunk
    return StreamingResponse(gen(), media_type="audio/mp4")
