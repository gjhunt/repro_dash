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
    # Jupyter token (kept out of the environment so kernels can't read it)
    jupyter_token=$(openssl rand -hex 32)
    xsrf_off=False

    echo "🔑 Jupyter password: ${jupyter_token}"
    echo "---"
else
    # No token and no XSRF check (see the USE_PASS=false warning)
    jupyter_token=''
    xsrf_off=True
fi

# Start Jupyter Lab (Jupyter Server 2 option names)
nohup jupyter lab \
    --ip="127.0.0.1" \
    --port=8888 \
    --no-browser \
    --IdentityProvider.token="${jupyter_token}" \
    --ServerApp.disable_check_xsrf=${xsrf_off} \
    --ServerApp.root_dir=${CONTAINER_HOME} \
    --ServerApp.base_url=/jupyter/ \
    $root_opt \
    > ${CONTAINER_HOME}/.logs/jupyter_error.log 2>&1 &
