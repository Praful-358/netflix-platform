{{- define "netflix.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "netflix.labels" -}}
app.kubernetes.io/name: {{ include "netflix.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version }}
{{- end -}}

{{- define "netflix.selector" -}}
app.kubernetes.io/name: {{ include "netflix.name" .root }}
app.kubernetes.io/component: {{ .component }}
{{- end -}}
