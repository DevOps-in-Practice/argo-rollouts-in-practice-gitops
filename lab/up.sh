#!/bin/bash
# Build the whole lab: a kind cluster, Envoy Gateway, the shared Gateway, Argo Rollouts and Argo CD.
# Safe to run again. Remove everything with:  kind delete cluster --name argo-lab
set -euo pipefail
cd "$(dirname "$0")"

ENVOY_GATEWAY=v1.10.1
ARGO_ROLLOUTS=v1.11.0
ARGO_CD=v3.6.7

kind get clusters 2>/dev/null | grep -qx argo-lab || kind create cluster --config kind.yaml
K="kubectl --context kind-argo-lab"

helm --kube-context kind-argo-lab upgrade --install envoy-gateway oci://docker.io/envoyproxy/gateway-helm \
  --version "$ENVOY_GATEWAY" -n envoy-gateway-system --create-namespace --wait
$K apply -f gateway.yaml
$K -n gateway wait gateway/shared --for=condition=Programmed --timeout=180s

$K get namespace argo-rollouts >/dev/null 2>&1 || $K create namespace argo-rollouts
$K apply --server-side -n argo-rollouts \
  -f "https://github.com/argoproj/argo-rollouts/releases/download/$ARGO_ROLLOUTS/install.yaml"
$K -n argo-rollouts rollout status deployment/argo-rollouts --timeout=180s

$K get namespace argocd >/dev/null 2>&1 || $K create namespace argocd
$K apply --server-side --force-conflicts -n argocd \
  -f "https://raw.githubusercontent.com/argoproj/argo-cd/$ARGO_CD/manifests/install.yaml" >/dev/null
$K apply --server-side --force-conflicts -f argocd.yaml
$K -n argocd rollout restart deployment/argocd-server
$K -n argocd rollout status deployment/argocd-server --timeout=300s
$K -n argocd rollout status deployment/argocd-repo-server --timeout=300s
$K -n argocd rollout status statefulset/argocd-application-controller --timeout=300s
$K get namespace demo >/dev/null 2>&1 || $K create namespace demo

echo "Lab ready. Apps answer at http://<name>.localhost:8080"
echo "Argo CD: http://argocd.localhost:8080, user admin. Password:"
echo "  kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
