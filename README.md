# Argo Rollouts in Practice: GitOps repository

The companion repository of the course **Argo Rollouts in Practice**. Git holds the desired state, Argo CD applies
it, and Argo Rollouts decides how fast a new version reaches the users.

| Folder | What it holds |
|---|---|
| `lab/` | The local lab: a kind cluster with Envoy Gateway, Argo Rollouts and Argo CD |
| `lab/plugin/` | The Gateway API traffic plugin, for Arm (`arm64`) and Intel or AMD (`amd64`) machines |
| `apps/` | One folder per application, with its Rollout, Services and route |
| `platform/` | From Section 5 on: Prometheus, and later the autoscaler metrics, the team chat and Grafana |
| `argocd/` | One Argo CD Application per folder in `apps/` |
| `migration/` | Lecture 2.5: the files that move the running Deployment in `apps/legacy` to a Rollout |
| `lectures/` | From Section 3 on: the files that a lecture copies over an application, in a folder per lecture |

## Start

You need Docker (about 4 CPUs and 8 GB of memory), git, [kind](https://kind.sigs.k8s.io/), kubectl,
[Helm](https://helm.sh/) and the
[Argo Rollouts kubectl plugin](https://argo-rollouts.readthedocs.io/en/stable/installation/#kubectl-plugin-installation).
On Windows, work inside WSL 2.

1. **Fork this repository**, because every release in the course is a commit that you push. Clone your fork.
2. Point the Argo CD Applications at your fork, then commit and push:

   ```bash
   lab/use-my-fork.sh
   git commit -am "Use my fork" && git push
   ```
3. Build the lab. You can run it again at any time:

   ```bash
   lab/up.sh
   ```

   Or build it in the parts of lecture 1.3: `lab/up.sh cluster`, then `lab/up.sh rollouts`, then `lab/up.sh argocd`.
4. Hand an application to Argo CD:

   ```bash
   kubectl apply -f argocd/colors.yaml
   ```

Argo CD answers at <http://argocd.localhost:8080>, and the first application at <http://demo.localhost:8080>.
The script prints the command that shows the admin password.

| Address | What it is | From lecture |
|---|---|---|
| <http://bluegreen.localhost:8080> and <http://preview.localhost:8080> | The blue-green application | 3.1 |
| <http://weighted.localhost:8080> | The canary with a traffic router | 4.2 |
| <http://shop.localhost:8080> and <http://prometheus.localhost:8080> | The shop and its metrics | 5.1 |
| <http://chat.localhost:8080> and <http://grafana.localhost:8080/d/releases> | Messages and the dashboard | 6.2 |
| <http://checkout.localhost:8080> | The capstone | 7.2 |

The chat and Grafana have no login. They are for this lab only.

## Release a new version

Change the image tag in `apps/colors/rollout.yaml` (`blue`, `yellow`, `purple`, `green`, `orange` or `red`), commit
and push. Argo CD syncs the commit, and the Rollout walks through its steps.

## Always set `resources`

Some Applications here use `RespectIgnoreDifferences=true`. With Argo CD 3.6, a sync with this option can report success
and still skip a change to a Rollout, when a container has no `resources` block or writes a value in an unusual form, such
as `cpu: 1000m` instead of `cpu: 1` ([argo-cd#23283](https://github.com/argoproj/argo-cd/issues/23283)). The application
then stays `OutOfSync`. So every Rollout in this repository that is synced with this option sets `resources`.

## Clean up

```bash
kind delete cluster --name argo-lab
```
