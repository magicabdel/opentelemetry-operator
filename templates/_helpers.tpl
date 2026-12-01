{{/*
Expand the name of the chart.
*/}}
{{- define "opentelemetry-operator.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "opentelemetry-operator.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "opentelemetry-operator.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "opentelemetry-operator.labels" -}}
helm.sh/chart: {{ include "opentelemetry-operator.chart" . }}
{{ include "opentelemetry-operator.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "opentelemetry-operator.selectorLabels" -}}
app.kubernetes.io/name: {{ include "opentelemetry-operator.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
control-plane: controller-manager
{{- end }}

{{/*
Name of the controller-manager Deployment.

Intentionally NOT derived from the release name: operator v0.158.0's
`operator.networkpolicy` feature gate (enabled by default) resolves the
operator's own Deployment by the hardcoded upstream name
"opentelemetry-operator-controller-manager" and aborts startup when it is
missing (open-telemetry/opentelemetry-operator#5493). Keep this name fixed
unless that gate is disabled via `manager.featureGates`.
*/}}
{{- define "opentelemetry-operator.managerDeploymentName" -}}
{{- default "opentelemetry-operator-controller-manager" .Values.manager.deploymentName | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Name of the ServiceAccount used by the controller manager.
*/}}
{{- define "opentelemetry-operator.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (printf "%s-controller-manager" (include "opentelemetry-operator.fullname" .)) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Name of the webhook Service (Service names must be valid DNS labels, max 63 chars).
*/}}
{{- define "opentelemetry-operator.webhookServiceName" -}}
{{- printf "%s-webhook-service" (include "opentelemetry-operator.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Name of the metrics Service (Service names must be valid DNS labels, max 63 chars).
*/}}
{{- define "opentelemetry-operator.metricsServiceName" -}}
{{- printf "%s-metrics-service" (include "opentelemetry-operator.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Name of the webhook serving-cert Secret.
*/}}
{{- define "opentelemetry-operator.certSecretName" -}}
{{- printf "%s-controller-manager-service-cert" (include "opentelemetry-operator.fullname" .) }}
{{- end }}

{{/*
Name of the registry credentials Secret (empty when the chart must not create one).
*/}}
{{- define "opentelemetry-operator.registrySecretName" -}}
{{- .Values.registry.secretName }}
{{- end }}

{{/*
.dockerconfigjson content for the registry credentials Secret.
*/}}
{{- define "opentelemetry-operator.dockerconfigjson" -}}
{{- if .Values.registry.dockerconfigjson }}
{{- .Values.registry.dockerconfigjson }}
{{- else }}
{{- $server := required "registry.server is required when registry.secretName is set" .Values.registry.server }}
{{- $username := required "registry.username is required when registry.secretName is set" .Values.registry.username }}
{{- $password := required "registry.password is required when registry.secretName is set" .Values.registry.password }}
{{- $auth := dict "username" $username "password" $password "auth" (printf "%s:%s" $username $password | b64enc) }}
{{- with .Values.registry.email }}
{{- $_ := set $auth "email" . }}
{{- end }}
{{- dict "auths" (dict $server $auth) | toJson }}
{{- end }}
{{- end }}

{{/*
Image pull secrets: the user provided ones plus the chart-managed registry Secret.
*/}}
{{- define "opentelemetry-operator.imagePullSecrets" -}}
{{- $secrets := default (list) .Values.imagePullSecrets }}
{{- if and .Values.registry.secretName .Values.registry.useAsImagePullSecret }}
{{- $secrets = append $secrets (dict "name" .Values.registry.secretName) }}
{{- end }}
{{- with $secrets }}
{{- toYaml (uniq .) }}
{{- end }}
{{- end }}

{{/*
Whether an explicit projected ServiceAccount token volume must be added
(only needed when the token is not automounted). Returns "true" or "".
*/}}
{{- define "opentelemetry-operator.projectedTokenEnabled" -}}
{{- if and (not .Values.automountServiceAccountToken) .Values.manager.projectedServiceAccountToken.enabled }}
{{- true }}
{{- end }}
{{- end }}

{{/*
Manager image reference.
*/}}
{{- define "opentelemetry-operator.image" -}}
{{- printf "%s:%s" .Values.image.repository (default .Chart.AppVersion .Values.image.tag) }}
{{- end }}
