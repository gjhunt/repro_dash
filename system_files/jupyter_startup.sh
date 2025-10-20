export PATH="$PATH:/root/.local/bin"
cd /root/.venvs/jupyter_dir
. jupyter_venv/bin/activate
jupyter lab \
    --ip="0.0.0.0" \
    --port=8888 \
    --allow-root \
    --no-browser \
    --NotebookApp.password='' \
    --NotebookApp.token='' \
    --notebook-dir=/root \
    --NotebookApp.base_url=/jupyter/ \
    --NotebookApp.allow_origin='*' \
    --NotebookApp.disable_check_xsrf=True \
    > /root/.logs/jupyter_error.log 2>&1 &    