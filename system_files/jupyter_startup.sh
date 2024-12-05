export PATH="$PATH:/root/.local/bin"
nohup jupyter lab --ip="0.0.0.0" --port=8888 --allow-root --no-browser --NotebookApp.password='' --NotebookApp.token='' > /root/.logs/jupyter_error.log 2>&1 &
