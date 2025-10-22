#!/bin/bash
set -e

export PATH="$PATH:/root/.local/bin"
cd /root/.venvs/jupyter_dir
. jupyter_venv/bin/activate

mkdir -p /root/.logs /root/.startup_files

if [[ $USE_PASS == true ]]; then
    # Jupyter token
    export JUPYTER_TOKEN=$(openssl rand -hex 32)


    echo "🔑 Jupyter password: ${JUPYTER_TOKEN}"
    echo "---"

    # 2. Start Jupyter Lab
    nohup jupyter lab \
        --ip="0.0.0.0" \
        --port=8888 \
        --allow-root \
        --no-browser \
        --NotebookApp.password='' \
        --NotebookApp.token="${JUPYTER_TOKEN}" \
        --NotebookApp.disable_check_xsrf=False \
        --notebook-dir=/root \
        --NotebookApp.base_url=/jupyter/ \
        --NotebookApp.allow_origin='*' \
        > /root/.logs/jupyter_error.log 2>&1 &
else
    # 2. Start Jupyter Lab (w/o password)
    nohup jupyter lab \
        --ip="0.0.0.0" \
        --port=8888 \
        --allow-root \
        --no-browser \
        --NotebookApp.password='' \
        --NotebookApp.token='' \
        --NotebookApp.disable_check_xsrf=True \
        --notebook-dir=/root \
        --NotebookApp.base_url=/jupyter/ \
        --NotebookApp.allow_origin='*' \
        > /root/.logs/jupyter_error.log 2>&1 &
fi