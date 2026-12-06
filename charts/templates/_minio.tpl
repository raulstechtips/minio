{{/*
Helpers of this chart (raulstechtips). The silo objects come from the silo dependency.
*/}}

{{/* Common labels for the objects that this chart adds. */}}
{{- define "minio.labels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" }}
{{- end -}}

{{/* The silo object name prefix (silo.fullnameOverride). Every other silo name comes from it. */}}
{{- define "minio.fullname" -}}
{{- required "silo.fullnameOverride is required, because the certificate DNS names and the IngressRoute services come from it" .Values.silo.fullnameOverride -}}
{{- end -}}

{{/* The Infisical source of one InfisicalStaticSecret. Argument: dict "root" $ "path" <folder>. */}}
{{- define "minio.infisicalSource" -}}
{{- $inf := .root.Values.infisical -}}
infisicalAuthRef:
  name: {{ required "infisical.authRef.name is required" $inf.authRef.name | quote }}
  namespace: {{ required "infisical.authRef.namespace is required" $inf.authRef.namespace | quote }}
syncOptions:
  refreshInterval: {{ required "infisical.refreshInterval is required" $inf.refreshInterval | quote }}
sources:
  - projectSlug: {{ required "infisical.projectSlug is required" $inf.projectSlug | quote }}
    environmentSlug: {{ required "infisical.environmentSlug is required" $inf.environmentSlug | quote }}
    secretPath: {{ .path | quote }}
    recursive: false
{{- end -}}

{{/*
One IngressRoute. Arguments: dict "root" $ "name" <object name> "host" <entry> "service" <name>
"port" <port>. The entry may override entryPoints, ingressClass, middlewares and tlsSecretName.
*/}}
{{- define "minio.ingressRoute" -}}
{{- $root := .root -}}
{{- $d := $root.Values.ingressRoute -}}
{{- $h := .host -}}
{{- $middlewares := $d.middlewares -}}
{{- if hasKey $h "middlewares" }}{{ $middlewares = $h.middlewares }}{{ end -}}
{{- $tls := $h.tlsSecretName | default $d.tlsSecretName -}}
apiVersion: traefik.io/v1alpha1
kind: IngressRoute
metadata:
  name: {{ .name }}
  namespace: {{ $root.Release.Namespace }}
  labels:
    {{- include "minio.labels" $root | nindent 4 }}
  annotations:
    kubernetes.io/ingress.class: {{ $h.ingressClass | default $d.ingressClass | quote }}
spec:
  entryPoints:
    {{- toYaml ($h.entryPoints | default $d.entryPoints) | nindent 4 }}
  routes:
    - match: {{ printf "Host(`%s`)" (required (printf "host is required for IngressRoute %s" .name) $h.host) | quote }}
      kind: Rule
      {{- with $middlewares }}
      middlewares:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      services:
        - name: {{ .service }}
          port: {{ .port }}
  tls:
    secretName: {{ required (printf "tlsSecretName is required for IngressRoute %s (set ingressRoute.tlsSecretName or the tlsSecretName of the host)" .name) $tls | quote }}
{{- end -}}

{{/* Active profile: global.activeProfile wins over activeProfile. */}}
{{- define "minio.activeProfile" -}}
{{- dig "activeProfile" "" (.Values.global | default dict) | default .Values.activeProfile -}}
{{- end -}}

{{/* Labels of the Silo pods (silo chart: app is the chart name, release is the release name). */}}
{{- define "minio.siloPodLabels" -}}
app: {{ .Values.silo.nameOverride | default "silo" }}
release: {{ .Release.Name }}
{{- end -}}
