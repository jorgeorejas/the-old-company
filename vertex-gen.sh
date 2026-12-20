#!/usr/bin/env bash
# Genera una imagen con Vertex AI y la guarda en PNG.
#   ./vertex-gen.sh <modelo> "<prompt>" <salida.png> [entrada.png ...]
# Modelos Gemini (gemini-*-image*): admite imágenes de entrada para editar o como referencia.
# Modelos Imagen (imagen-*): solo texto.
# Variables: VERTEX_PROJECT (obligatoria: tu proyecto de Google Cloud), VERTEX_LOCATION (global para
#            Gemini, us-central1 para Imagen), ASPECT (1:1), SIZE (1K | 2K | 4K, solo Gemini 3).
# VERTEX_PROJECT y VERTEX_LOCATION pueden ir en vertex.local.env junto a este script (está en .gitignore).
set -euo pipefail
MODEL="${1:?modelo}"; PROMPT="${2:?prompt}"; OUT="${3:?salida.png}"; shift 3
LOCAL_ENV="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/vertex.local.env"
if [[ -f "$LOCAL_ENV" ]]; then
  # El entorno manda sobre el fichero local.
  _P="${VERTEX_PROJECT:-}"; _L="${VERTEX_LOCATION:-}"
  # shellcheck disable=SC1090
  source "$LOCAL_ENV"
  VERTEX_PROJECT="${_P:-${VERTEX_PROJECT:-}}"; VERTEX_LOCATION="${_L:-${VERTEX_LOCATION:-}}"
fi
PROJECT="${VERTEX_PROJECT:?define VERTEX_PROJECT (o ponlo en vertex.local.env; ver docs/arte.md#vertex-ai)}"
ASPECT="${ASPECT:-1:1}"
TOKEN="$(gcloud auth application-default print-access-token --quiet 2>/dev/null || gcloud auth print-access-token --quiet)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

if [[ "$MODEL" == imagen-* ]]; then
  LOC="${VERTEX_LOCATION:-us-central1}"
  URL="https://${LOC}-aiplatform.googleapis.com/v1/projects/${PROJECT}/locations/${LOC}/publishers/google/models/${MODEL}:predict"
  python3 -c 'import json,sys; print(json.dumps({"instances":[{"prompt":sys.argv[1]}],"parameters":{"sampleCount":1,"aspectRatio":sys.argv[2]}}))' "$PROMPT" "$ASPECT" > "$TMP/req.json"
else
  LOC="${VERTEX_LOCATION:-global}"
  HOST="aiplatform.googleapis.com"; [[ "$LOC" != global ]] && HOST="${LOC}-aiplatform.googleapis.com"
  URL="https://${HOST}/v1/projects/${PROJECT}/locations/${LOC}/publishers/google/models/${MODEL}:generateContent"
  python3 - "$PROMPT" "$ASPECT" "${SIZE:-}" "$@" > "$TMP/req.json" <<'EOF'
import json, sys, base64, mimetypes
prompt, aspect, size, *images = sys.argv[1:]
parts = [{"inlineData": {"mimeType": mimetypes.guess_type(p)[0] or "image/png",
                         "data": base64.b64encode(open(p, "rb").read()).decode()}} for p in images]
parts.append({"text": prompt})
cfg = {"responseModalities": ["IMAGE"], "imageConfig": {"aspectRatio": aspect}}
if size: cfg["imageConfig"]["imageSize"] = size
print(json.dumps({"contents": [{"role": "user", "parts": parts}], "generationConfig": cfg}))
EOF
fi

curl -sS -X POST -H "Authorization: Bearer ${TOKEN}" -H "x-goog-user-project: ${PROJECT}" \
  -H "Content-Type: application/json" "$URL" --data-binary @"$TMP/req.json" > "$TMP/res.json"

python3 - "$TMP/res.json" "$OUT" <<'EOF'
import json, sys, base64
d = json.load(open(sys.argv[1])); out = sys.argv[2]
if "error" in d: sys.exit("Vertex: " + d["error"].get("message", "")[:500])
data = None
if "predictions" in d: data = d["predictions"][0]["bytesBase64Encoded"]
else:
    for c in d.get("candidates", []):
        for p in c.get("content", {}).get("parts", []):
            if "inlineData" in p: data = p["inlineData"]["data"]; break
            if "text" in p: print(p["text"], file=sys.stderr)
if not data: sys.exit("Sin imagen en la respuesta")
open(out, "wb").write(base64.b64decode(data)); print(out)
EOF
