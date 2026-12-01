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
| `imagePullSecrets` | `[]` | Existing pull secrets, e.g. `[{name: my-creds}]` |
| `registry.secretName` | `""` | Name of the `kubernetes.io/dockerconfigjson` Secret to create; empty = no Secret |
| `registry.server` / `username` / `password` / `email` | `""` | Credentials used to build `.dockerconfigjson` |
| `registry.dockerconfigjson` | `""` | Raw `.dockerconfigjson`, overrides the fields above |
| `registry.useAsImagePullSecret` | `true` | Append the created Secret to the pod `imagePullSecrets` |
| `manager.deploymentName` | `opentelemetry-operator-controller-manager` | Controller-manager Deployment name — pinned, see note below |
| `manager.featureGates` | `""` | Value for `--feature-gates`, e.g. `-operator.networkpolicy` |
| `manager.extraArgs` | zap logging flags | Extra CLI args for the manager |
| `manager.extraEnv` | `[]` | Extra environment variables |
| `manager.leaderElection.enabled` | `true` | Enable leader election |
| `manager.enableNginxInstrumentation` | `true` | Enable nginx auto-instrumentation |
| `serviceAccount.create` | `true` | Create the ServiceAccount |
| `serviceAccount.automountServiceAccountToken` | `false` | `automountServiceAccountToken` on the ServiceAccount object |
| `automountServiceAccountToken` | `false` | Automount the SA token into the manager pod |
| `manager.projectedServiceAccountToken.enabled` | `true` | Mount an explicit projected SA token when automount is disabled |
| `manager.projectedServiceAccountToken.expirationSeconds` | `3600` | Lifetime of the projected token |
| `rbac.create` | `true` | Create RBAC resources |
| `admissionWebhooks.create` | `true` | Create webhook configurations |
| `admissionWebhooks.failurePolicy` | `Fail` | Failure policy for CRD webhooks |
| `admissionWebhooks.pods.failurePolicy` | `Ignore` | Failure policy for the pod mutation webhook |
| `admissionWebhooks.certManager.enabled` | `true` | Use cert-manager for the webhook cert |
| `admissionWebhooks.certManager.issuerRef` | `{}` | Use an existing (Cluster)Issuer instead of the self-signed one |
| `resources` | `requests: 100m / 64Mi` | Container resources |

See `values.yaml` for the full list (nodeSelector, tolerations, affinity,
podAnnotations, securityContext, priorityClassName, service ports, ...).

## Deployment name is pinned (operator v0.158.0 bug)

The controller-manager Deployment is always named
`opentelemetry-operator-controller-manager`, regardless of the Helm release
name. Operator v0.158.0 ships the `operator.networkpolicy` feature gate
enabled by default and, when active, the manager resolves **its own Deployment
by that hardcoded name** to set owner references on its NetworkPolicy. Any
other name makes the manager crash right after leader election with:

```
problem running manager: deployments.apps "opentelemetry-operator-controller-manager" not found
```

See [open-telemetry/opentelemetry-operator#5493](https://github.com/open-telemetry/opentelemetry-operator/issues/5493)
(the gate was demoted back to alpha/disabled in 0.160.0).

Consequences:

- Only one release of this chart can be installed per namespace.
- Do not set `nameOverride` on 0.158.0: the operator's generated NetworkPolicy
  selects its pods via the hardcoded label
  `app.kubernetes.io/name: opentelemetry-operator`.
- Alternatively disable the gate entirely (then the pinned name no longer
  matters): `--set manager.featureGates=-operator.networkpolicy`. Consider this
  anyway on CNIs that enforce NetworkPolicy — the 0.158.0 self-policy also
  lacks a DNS egress rule.

## ServiceAccount token

Both the ServiceAccount and the manager pod set
`automountServiceAccountToken: false` by default. Because the operator still
needs to reach the Kubernetes API, the token is instead injected through an
explicit projected volume at the standard in-cluster path
(`/var/run/secrets/kubernetes.io/serviceaccount`), controlled by
`manager.projectedServiceAccountToken`.

To fall back to the kubelet default automount:

```bash
helm upgrade opentelemetry-operator . \
  --set automountServiceAccountToken=true \
  --set serviceAccount.automountServiceAccountToken=true
```

Disabling both `automountServiceAccountToken` and
`manager.projectedServiceAccountToken.enabled` leaves the operator without API
credentials and it will not start.

## Private registry

```bash
helm install opentelemetry-operator . \
  --set image.repository=my-registry.example.com/opentelemetry-operator \
  --set registry.secretName=otel-registry-creds \
  --set registry.server=my-registry.example.com \
  --set registry.username=robot \
  --set registry.password='s3cr3t'
```

Setting `registry.secretName` is what triggers the creation of the
`kubernetes.io/dockerconfigjson` Secret; it is then referenced from the manager
pod. If the Secret already exists in the namespace, leave `registry.secretName`
empty and use `imagePullSecrets` instead:

```bash
helm install opentelemetry-operator . \
  --set imagePullSecrets[0].name=my-existing-creds
```
