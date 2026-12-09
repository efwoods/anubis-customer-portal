#!/usr/bin/env bash
# Production deploy for the portal SERVER (live stack, project `portal-live`).
# Runs ON the EC2 instance, started by .github/workflows/deploy-production.yml
# through AWS SSM Run Command. The client is not deployed here: Vercel builds
# it from the same push to main.
#
#   /opt/anubis-customer-portal/scripts/deploy.sh <commit sha>
#
# The whole script lives inside main() so bash has parsed all of it before the
# `git checkout` below replaces this file on disk.
set -euo pipefail

repository_directory=/opt/anubis-customer-portal

# SSM runs as root while the clone may belong to another user; without this git
# refuses to operate on the repository ("dubious ownership").
run_git() {
    git -c safe.directory="$repository_directory" "$@"
}

main() {
    local target_commit="$1"
    cd "$repository_directory"
    run_git fetch origin main
    run_git checkout --force "$target_commit"

    cd src/server
    # --wait blocks until the container's /healthz healthcheck passes and makes
    # the deploy fail when it never does.
    docker compose -f docker-compose.yml up --build -d --wait --wait-timeout 180

    docker image prune -f
    echo "Deployed $target_commit"
}

main "$@"
