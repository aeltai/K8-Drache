{{- define "k8-drache.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "k8-drache.fullname" -}}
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

{{- define "k8-drache.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" }}
{{- end }}

{{- define "k8-drache.labels" -}}
helm.sh/chart: {{ include "k8-drache.chart" . }}
{{ include "k8-drache.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "k8-drache.selectorLabels" -}}
app.kubernetes.io/name: {{ include "k8-drache.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{- define "k8-drache.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "k8-drache.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{- define "k8-drache.gameClaimName" -}}
{{- if .Values.persistence.game.existingClaim }}
{{- .Values.persistence.game.existingClaim }}
{{- else }}
{{- printf "%s-game" (include "k8-drache.fullname" .) }}
{{- end }}
{{- end }}

{{- define "k8-drache.wineprefixClaimName" -}}
{{- if .Values.persistence.wineprefix.existingClaim }}
{{- .Values.persistence.wineprefix.existingClaim }}
{{- else }}
{{- printf "%s-wineprefix" (include "k8-drache.fullname" .) }}
{{- end }}
{{- end }}
