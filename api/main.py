"""Counts visits to the site. Stores one number and nothing about the visitor."""
import functions_framework
from google.cloud import firestore

_client = None


def _visits():
    global _client
    if _client is None:
        _client = firestore.Client()
    return _client.collection("site").document("visits")


@functions_framework.http
def visits(request):
    if request.method not in ("GET", "POST"):
        return {"error": "Use GET or POST"}, 405, {"Allow": "GET, POST"}
    ref = _visits()
    if request.method == "POST":
        # Firestore does the adding, so visits at the same moment are all counted.
        ref.set({"count": firestore.Increment(1)}, merge=True)
    count = (ref.get().to_dict() or {}).get("count", 0)
    return {"count": count}, 200, {"Cache-Control": "no-store"}
