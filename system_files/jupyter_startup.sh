#!/bin/bash
set -e

export PATH="$PATH:/home/rep/.local/bin"
cd /home/rep/.venvs/jupyter_dir
. jupyter_venv/bin/activate

mkdir -p /home/rep/.logs /home/rep/.startup_files

if [[ $USE_PASS == true ]]; then
    # Jupyter token
    export JUPYTER_TOKEN=$(openssl rand -hex 32)


    echo "🔑 Jupyter password: ${JUPYTER_TOKEN}"
    echo "---"

    # 2. Start Jupyter Lab
    nohup jupyter lab \
        --ip="0.0.0.0" \
        --port=8888 \
        --no-browser \
        --NotebookApp.password='' \
        --NotebookApp.token="${JUPYTER_TOKEN}" \
        --NotebookApp.disable_check_xsrf=False \
        --notebook-dir=/home/rep \
        --NotebookApp.base_url=/jupyter/ \
        --NotebookApp.allow_origin='*' \
        > /home/rep/.logs/jupyter_error.log 2>&1 &
else
    # 2. Start Jupyter Lab (w/o password)
    nohup jupyter lab \
        --ip="0.0.0.0" \
        --port=8888 \
        --no-browser \
        --NotebookApp.password='' \
        --NotebookApp.token='' \
        --NotebookApp.disable_check_xsrf=True \
        --notebook-dir=/home/rep \
        --NotebookApp.base_url=/jupyter/ \
        --NotebookApp.allow_origin='*' \
        > /home/rep/.logs/jupyter_error.log 2>&1 &
fi