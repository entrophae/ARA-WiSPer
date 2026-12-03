#!/bin/bash

# avoid ctranslate2 + silero-vad OpenMP thread deadlock
export OMP_NUM_THREADS=1
export MKL_NUM_THREADS=1

echo "Starting STT..."
if [ ! -d "venv" ]; then
    python3 -m venv venv
fi

echo "Entering venv..."
source venv/bin/activate

# only reinstall if requirements.txt changed
REQ_HASH=$(sha256sum requirements.txt | awk '{print $1}')
if [ ! -f "venv/.req_hash" ] || [ "$(cat venv/.req_hash)" != "$REQ_HASH" ]; then
    echo "Syncing dependencies from requirements.txt..."
    pip install --no-cache-dir -r requirements.txt && echo "$REQ_HASH" > venv/.req_hash
fi

# discover nvidia libs across /opt/conda envs without hardcoding python version or env name
CONDA_NVIDIA_LIBS=$(find /opt/conda/envs /opt/conda/lib -type d -path "*/nvidia/*/lib" 2>/dev/null | tr '\n' ':')
export LD_LIBRARY_PATH="${CONDA_NVIDIA_LIBS}${LD_LIBRARY_PATH}"

set -a
source .env
set +a

echo "Starting STT service on port $PORT..."
exec python -u -m gunicorn main:app \
  -k uvicorn.workers.UvicornWorker \
  --workers 1 \
  --bind 0.0.0.0:$PORT