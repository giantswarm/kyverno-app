{{/* vim: set filetype=mustache: */}}
{{/* Expand the name of the chart. This is suffixed with -alertmanager, which means subtract 13 from longest 63 available */}}
{{- define "kyverno-stack.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 50 | trimSuffix "-" -}}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
The components in this chart create additional resources that expand the longest created name strings.
The longest name that gets created adds and extra 37 characters, so truncation should be 63-35=26.
*/}}
{{- define "kyverno-stack.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 26 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 26 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 26 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/* Fullname suffixed with operator */}}
{{- define "kyverno-stack.operator.fullname" -}}
{{- printf "%s-operator" (include "kyverno-stack.fullname" .) -}}
{{- end }}

{{/* Fullname suffixed with prometheus */}}
{{- define "kyverno-stack.prometheus.fullname" -}}
{{- printf "%s-prometheus" (include "kyverno-stack.fullname" .) -}}
{{- end }}

{{/* Fullname suffixed with alertmanager */}}
{{- define "kyverno-stack.alertmanager.fullname" -}}
{{- printf "%s-alertmanager" (include "kyverno-stack.fullname" .) -}}
{{- end }}

{{/* Create chart name and version as used by the chart label. */}}
{{- define "kyverno-stack.chartref" -}}
{{- (replace "+" "_" .Chart.Version | printf "%s-%s" .Chart.Name) | trunc 63 -}}
{{- end }}

{{/* Generate basic labels */}}
{{- define "kyverno-stack.labels" }}
{{- include "kyverno-stack.selectorLabels" . }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/version: "{{ replace "+" "_" .Chart.AppVersion }}"
app.kubernetes.io/part-of: {{ template "kyverno-stack.name" . }}
chart: {{ template "kyverno-stack.chartref" . }}
release: {{ $.Release.Name | quote }}
heritage: {{ $.Release.Service | quote }}
application.giantswarm.io/team: {{ index .Chart.Annotations "io.giantswarm.application.team" | quote }}
{{- if .Values.commonLabels}}
{{ toYaml .Values.commonLabels }}
{{- end }}
{{- end }}

{{/* Create the name of kyverno-stack service account to use */}}
{{- define "kyverno-stack.operator.serviceAccountName" -}}
{{- if .Values.prometheusOperator.serviceAccount.create -}}
    {{ default (include "kyverno-stack.operator.fullname" .) .Values.prometheusOperator.serviceAccount.name }}
{{- else -}}
    {{ default "default" .Values.prometheusOperator.serviceAccount.name }}
{{- end -}}
{{- end -}}

{{/* Create the name of prometheus service account to use */}}
{{- define "kyverno-stack.prometheus.serviceAccountName" -}}
{{- if .Values.prometheus.serviceAccount.create -}}
    {{ default (include "kyverno-stack.prometheus.fullname" .) .Values.prometheus.serviceAccount.name }}
{{- else -}}
    {{ default "default" .Values.prometheus.serviceAccount.name }}
{{- end -}}
{{- end -}}

{{/* Create the name of alertmanager service account to use */}}
{{- define "kyverno-stack.alertmanager.serviceAccountName" -}}
{{- if .Values.alertmanager.serviceAccount.create -}}
    {{ default (include "kyverno-stack.alertmanager.fullname" .) .Values.alertmanager.serviceAccount.name }}
{{- else -}}
    {{ default "default" .Values.alertmanager.serviceAccount.name }}
{{- end -}}
{{- end -}}

{{/*
Allow the release namespace to be overridden for multi-namespace deployments in combined charts
*/}}
{{- define "kyverno-stack.namespace" -}}
  {{- if .Values.namespaceOverride -}}
    {{- .Values.namespaceOverride -}}
  {{- else -}}
    {{- .Release.Namespace -}}
  {{- end -}}
{{- end -}}

{{/* Allow KubeVersion to be overridden. */}}
{{- define "kyverno-stack.ingress.kubeVersion" -}}
  {{- $kubeVersion := default .Capabilities.KubeVersion.Version .Values.kubeVersionOverride -}}
  {{/* Special use case for Amazon EKS, Google GKE */}}
  {{- if and (regexMatch "\\d+\\.\\d+\\.\\d+-(?:eks|gke).+" $kubeVersion) (not .Values.kubeVersionOverride) -}}
    {{- $kubeVersion = regexFind "\\d+\\.\\d+\\.\\d+" $kubeVersion -}}
  {{- end -}}
  {{- $kubeVersion -}}
{{- end -}}

{{/* Get Ingress API Version */}}
{{- define "kyverno-stack.ingress.apiVersion" -}}
  {{- if and (.Capabilities.APIVersions.Has "networking.k8s.io/v1") (semverCompare ">= 1.19.x" (include "kyverno-stack.ingress.kubeVersion" .)) -}}
      {{- print "networking.k8s.io/v1" -}}
  {{- else if .Capabilities.APIVersions.Has "networking.k8s.io/v1beta1" -}}
    {{- print "networking.k8s.io/v1beta1" -}}
  {{- else -}}
    {{- print "extensions/v1beta1" -}}
  {{- end -}}
{{- end -}}

{{/* Check Ingress stability */}}
{{- define "kyverno-stack.ingress.isStable" -}}
  {{- eq (include "kyverno-stack.ingress.apiVersion" .) "networking.k8s.io/v1" -}}
{{- end -}}

{{/* Check Ingress supports pathType */}}
{{/* pathType was added to networking.k8s.io/v1beta1 in Kubernetes 1.18 */}}
{{- define "kyverno-stack.ingress.supportsPathType" -}}
  {{- or (eq (include "kyverno-stack.ingress.isStable" .) "true") (and (eq (include "kyverno-stack.ingress.apiVersion" .) "networking.k8s.io/v1beta1") (semverCompare ">= 1.18.x" (include "kyverno-stack.ingress.kubeVersion" .))) -}}
{{- end -}}

{{- define "kyverno-stack.crdInstall" -}}
{{- printf "%s-%s" ( include "kyverno-stack.name" . ) "crd-install" | replace "+" "_" | trimSuffix "-" -}}
{{- end -}}

{{- define "kyverno-stack.CRDInstallAnnotations" -}}
"helm.sh/hook": "pre-install,pre-upgrade"
"helm.sh/hook-delete-policy": "before-hook-creation,hook-succeeded"
{{- end -}}

{{- define "kyverno-stack.selectorLabels" -}}
app.kubernetes.io/name: "{{ template "kyverno-stack.name" . }}"
app.kubernetes.io/instance: "{{ template "kyverno-stack.name" . }}"
{{- end -}}

{{/* Create a label which can be used to select any orphaned crd-install hook resources */}}
{{- define "kyverno-stack.CRDInstallSelector" -}}
{{- printf "%s" "crd-install-hook" -}}
{{- end -}}

{{/* Define upgrade job variables */}}
{{- define "kyverno-stack.upgradeJob.name" -}}
{{- printf "%s-%s" ( include "kyverno-stack.name" . ) "upgrade-job" | replace "+" "_" | trimSuffix "-" -}}
{{- end -}}

{{- define "kyverno-stack.upgradeJob.annotations" -}}
"helm.sh/hook": "pre-upgrade"
"helm.sh/hook-delete-policy": "before-hook-creation,hook-succeeded,hook-failed"
{{- end -}}

{{/* Egress to a DNS resolver on the node, such as AKS LocalDNS, rendered only when ciliumNetworkPolicy.localNodeDNS.enabled is true. Takes the root context and optional DNS rules. */}}
{{- define "kyverno-stack.localNodeDNSEgress" -}}
{{- if .root.Values.ciliumNetworkPolicy.localNodeDNS.enabled -}}
- toEntities:
  - host
  toPorts:
  - ports:
    - port: "53"
      protocol: ANY
    {{- with .rules }}
    rules:
      dns:
        {{- toYaml . | nindent 8 }}
    {{- end }}
{{- end -}}
{{- end -}}

{{/* Egress rules for image signature verification, used by the allow-kyverno-image-verification-egress CNP for the admission and reports controllers. */}}
{{- define "kyverno-stack.imageVerificationEgress" -}}
{{- $cfg := .Values.ciliumNetworkPolicy.imageVerificationEgress -}}
{{- if $cfg.enabled -}}
{{- if not $cfg.fqdns -}}
{{- fail "ciliumNetworkPolicy.imageVerificationEgress.fqdns must not be empty when imageVerificationEgress.enabled is true: list the registry and Sigstore FQDNs to allow, or set enabled to false" -}}
{{- end -}}
# Allow DNS for the image verification FQDNs only
- toEndpoints:
  - matchLabels:
      "k8s:io.kubernetes.pod.namespace": kube-system
      "k8s:k8s-app": coredns
  - matchLabels:
      "k8s:io.kubernetes.pod.namespace": kube-system
      "k8s:k8s-app": k8s-dns-node-cache
  toPorts:
  - ports:
    - port: "1053"
      protocol: ANY
    - port: "53"
      protocol: ANY
    rules:
      dns:
        {{- toYaml $cfg.fqdns | nindent 8 }}
{{- with include "kyverno-stack.localNodeDNSEgress" (dict "root" . "rules" $cfg.fqdns) }}
{{ . }}
{{- end }}
# Allow image verification FQDNs connection
- toFQDNs:
  {{- toYaml $cfg.fqdns | nindent 2 }}
  toPorts:
  - ports:
    - port: {{ default "443" $cfg.port | quote }}
      protocol: TCP
{{- end -}}
{{- end }}
