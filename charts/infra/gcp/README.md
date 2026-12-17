# external-dns-gcp-infra

Cloud DNS permissions for ExternalDNS on GKE with Config Connector.

## Prerequisites

Config Connector must already be running and able to manage custom roles and
IAM bindings in the applicable Google Cloud projects. Enable the Cloud DNS API,
create the managed zones, and enable Workload Identity Federation for GKE before
installing this chart.

## Install

Save the following as `dns-infra-values.yaml` and fill in your own project IDs,
GKE project number, and managed zone names.

```yaml
projectId: dns-example
zones:
  - example-com
workloadIdentity:
  projectId: gke-example
  projectNumber: "123456789012"
```

```shell
helm upgrade --install external-dns-gcp-infra ./charts/infra/gcp \
  --namespace config-connector-resources --values dns-infra-values.yaml
```

Use an existing namespace watched by Config Connector. Wait for the release's
`IAMCustomRole` and `IAMPolicyMember` objects to become Ready before starting
ExternalDNS.

The main ExternalDNS chart uses these values in the namespace set by
`workloadIdentity.namespace`:

```yaml
provider:
  name: google
policy: upsert-only
serviceAccount:
  name: external-dns
extraArgs:
  google-project: dns-example
  zone-id-filter:
    - example-com
```

Use the Kubernetes service account name from `workloadIdentity.serviceAccountName`.
Keep `zone-id-filter` aligned with `zones` so ExternalDNS only tries to list records
in zones it can manage. Cloud DNS requires project-level permission to list
managed zones, so the chart grants `dns.managedZones.list` on the DNS project.
Record permissions are granted on each named zone.

Direct federation uses the Kubernetes service account without an
`iam.gke.io/gcp-service-account` annotation. To impersonate an existing Google
service account instead, set `googleServiceAccount.email` to its email
and set the following in the **main** ExternalDNS chart:

```yaml
serviceAccount:
  annotations:
    iam.gke.io/gcp-service-account: external-dns@gke-example.iam.gserviceaccount.com
```

Remove the annotation if you switch back to direct federation. Clusters sharing
a workload identity pool share the identity of Kubernetes service accounts with
the same namespace and name.

## Uninstall

Stop ExternalDNS and remove the bindings before uninstalling the release so
Config Connector can revoke access before deleting the custom roles.

```shell
kubectl delete iampolicymembers --namespace config-connector-resources \
  --selector app.kubernetes.io/instance=external-dns-gcp-infra --wait
helm uninstall external-dns-gcp-infra --namespace config-connector-resources --wait
```

Existing zones, DNS records, and the optional Google service account remain.

## Values

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| googleServiceAccount.email | string | `""` | Existing Google service account email for impersonation. Empty selects direct federation. |
| projectId | string | `""` | Google Cloud project ID that contains the managed zones. |
| workloadIdentity.namespace | string | `"external-dns"` | Namespace of the Kubernetes service account used by ExternalDNS. |
| workloadIdentity.projectId | string | `""` | Project ID of the GKE workload identity pool. |
| workloadIdentity.projectNumber | string | `""` | String project number of the GKE workload identity pool. Required for direct federation. |
| workloadIdentity.serviceAccountName | string | `"external-dns"` | Name of the Kubernetes service account used by ExternalDNS. |
| zones | list | `[]` | Names of existing Cloud DNS managed zones in projectId. |
