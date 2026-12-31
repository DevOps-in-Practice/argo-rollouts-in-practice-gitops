#!/bin/bash
# Build the lab on your laptop. Safe to run again at any time.
#
#   lab/up.sh            everything
#   lab/up.sh cluster    a kind cluster with Envoy Gateway and one shared Gateway
#   lab/up.sh rollouts   Argo Rollouts
#   lab/up.sh argocd     Argo CD at http://argocd.localhost:8080
#
# Remove everything with:  kind delete cluster --name argo-lab
set -euo pipefail
cd "$(dirname "$0")"

ENVOY_GATEWAY=v1.10.1
ARGO_ROLLOUTS=v1.11.0
ARGO_CD=v3.6.7

K="kubectl --context kind-argo-lab"
say() { printf '\n==> %s\n' "$*"; }
namespace() { $K get namespace "$1" >/dev/null 2>&1 || $K create namespace "$1" >/dev/null; }

cluster() {
  if ! kind get clusters 2>/dev/null | grep -qx argo-lab; then
    say "Creating the kind cluster argo-lab"
    kind create cluster --config kind.yaml --wait 120s --quiet
  fi
  say "Installing Envoy Gateway $ENVOY_GATEWAY"
  helm --kube-context kind-argo-lab upgrade --install envoy-gateway oci://docker.io/envoyproxy/gateway-helm \
    --version "$ENVOY_GATEWAY" -n envoy-gateway-system --create-namespace --wait --timeout 10m >/dev/null 2>&1
  $K apply -f gateway.yaml >/dev/null
  $K -n gateway wait gateway/shared --for=condition=Programmed --timeout=300s
  namespace demo
}

rollouts() {
  say "Installing Argo Rollouts $ARGO_ROLLOUTS"
  namespace argo-rollouts
  $K apply --server-side --force-conflicts -n argo-rollouts \
    -f "https://github.com/argoproj/argo-rollouts/releases/download/$ARGO_ROLLOUTS/install.yaml" >/dev/null
  $K -n argo-rollouts rollout status deployment/argo-rollouts --timeout=300s
}

argocd() {
  say "Installing Argo CD $ARGO_CD"
  namespace argocd
  $K apply --server-side --force-conflicts -n argocd \
    -f "https://raw.githubusercontent.com/argoproj/argo-cd/$ARGO_CD/manifests/install.yaml" >/dev/null
  $K apply --server-side --force-conflicts -f argocd.yaml >/dev/null
  $K -n argocd rollout restart deployment/argocd-server >/dev/null
  $K -n argocd rollout status deployment/argocd-repo-server --timeout=600s | tail -1
  $K -n argocd rollout status statefulset/argocd-application-controller --timeout=600s | tail -1
  $K -n argocd rollout status deployment/argocd-server --timeout=600s | tail -1
  say "Argo CD is ready: http://argocd.localhost:8080, user admin"
  echo "This command prints the password:"
  echo "  kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
}

case "${1:-all}" in
  cluster|rollouts|argocd) "$1" ;;
  all) cluster; rollouts; argocd ;;
  *) sed -n '2,9p' "$0"; exit 2 ;;
esac
