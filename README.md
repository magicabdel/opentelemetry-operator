# opentelemetry-operator Helm chart

Helm chart for the [OpenTelemetry Operator](https://github.com/open-telemetry/opentelemetry-operator)
(converted from the upstream `opentelemetry-operator.yaml` release manifest, appVersion 0.158.0).

## Prerequisites

- Kubernetes 1.24+
- Helm 3.x
- [cert-manager](https://cert-manager.io/docs/installation/) installed in the
  cluster (used to provision the webhook serving certificate)

## Install

```bash
helm install opentelemetry-operator ./chart/opentelemetry-operator \
  --namespace opentelemetry-operator-system \
  --create-namespace
```

> The original manifest created the `opentelemetry-operator-system` namespace
> itself. Following Helm conventions, this chart deploys into the release
> namespace instead — use `--namespace ... --create-namespace`.

The four OpenTelemetry CRDs (`instrumentations`, `opampbridges`,
`opentelemetrycollectors`, `targetallocators`) live in `crds/` and are
installed automatically by Helm on first install. Note that Helm does not
upgrade or delete CRDs on `helm upgrade`/`helm uninstall`.

## Key values

| Key | Default | Description |
| --- | --- | --- |
| `replicaCount` | `1` | Number of controller-manager replicas |
| `image.repository` | `ghcr.io/open-telemetry/opentelemetry-operator/opentelemetry-operator` | Operator image |
| `image.tag` | `""` (chart appVersion) | Operator image tag |
| `manager.extraArgs` | zap logging flags | Extra CLI args for the manager |
| `manager.extraEnv` | `[]` | Extra environment variables |
| `manager.leaderElection.enabled` | `true` | Enable leader election |
| `manager.enableNginxInstrumentation` | `true` | Enable nginx auto-instrumentation |
| `serviceAccount.create` | `true` | Create the ServiceAccount |
| `rbac.create` | `true` | Create RBAC resources |
| `admissionWebhooks.create` | `true` | Create webhook configurations |
| `admissionWebhooks.failurePolicy` | `Fail` | Failure policy for CRD webhooks |
| `admissionWebhooks.pods.failurePolicy` | `Ignore` | Failure policy for the pod mutation webhook |
| `admissionWebhooks.certManager.enabled` | `true` | Use cert-manager for the webhook cert |
| `admissionWebhooks.certManager.issuerRef` | `{}` | Use an existing (Cluster)Issuer instead of the self-signed one |
| `resources` | `requests: 100m / 64Mi` | Container resources |

See `values.yaml` for the full list (nodeSelector, tolerations, affinity,
podAnnotations, securityContext, priorityClassName, service ports, ...).
