{{- define "external-dns-gcp-infra.labels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "external-dns-gcp-infra.roleID" -}}
{{- printf "externalDns_%s" (printf "%s/%s/%s" .Values.projectId .Release.Namespace .Release.Name | sha256sum | trunc 16) -}}
{{- end }}
