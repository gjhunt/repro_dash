#!/bin/bash
set -e

export PATH="$PATH:${CONTAINER_HOME}/.local/bin"
cd ${CONTAINER_HOME}/.venvs/jupyter_dir
. jupyter_venv/bin/activate

mkdir -p ${CONTAINER_HOME}/.logs ${CONTAINER_HOME}/.startup_files


if [[ $CONTAINER_USER == 'root' ]]; then
        root_opt='--allow-root'
fi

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
        --notebook-dir=${CONTAINER_HOME} \
        --NotebookApp.base_url=/jupyter/ \
        --NotebookApp.allow_origin='*' \
        $root_opt \
        > ${CONTAINER_HOME}/.logs/jupyter_error.log 2>&1 &
else
    # 2. Start Jupyter Lab (w/o password)
    nohup jupyter lab \
        --ip="0.0.0.0" \
        --port=8888 \
        --no-browser \
        --NotebookApp.password='' \
        --NotebookApp.token='' \
        --NotebookApp.disable_check_xsrf=True \
        --notebook-dir=${CONTAINER_HOME} \
        --NotebookApp.base_url=/jupyter/ \
        --NotebookApp.allow_origin='*' \
        $root_opt \
        > ${CONTAINER_HOME}/.logs/jupyter_error.log 2>&1 &
fi