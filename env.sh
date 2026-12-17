# Source from the repository root in Ubuntu.
export PATH="$HOME/.local/bin:$PATH"
export KUBECONFIG="$HOME/ese-tools/config"
mkdir -p "$HOME/ese-tools" evidence
if [ ! -f .env ]; then
  sed "s/change_this_db_password/$(openssl rand -hex 16)/g;s/replace_with_a_long_random_secret/$(openssl rand -hex 32)/" .env.example >.env
fi
