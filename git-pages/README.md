# git-pages

![Version: 1.3.0](https://img.shields.io/badge/Version-1.3.0-informational?style=flat-square) ![Type: application](https://img.shields.io/badge/Type-application-informational?style=flat-square) ![AppVersion: 0.10.2](https://img.shields.io/badge/AppVersion-0.10.2-informational?style=flat-square)

A Helm chart to run git-pages on Kubernetes

**Homepage:** <https://git.bartoostveen.nl/bart/git-pages-chart>

## Maintainers

| Name          | Email                  | URL                       |
| ------------- | ---------------------- | ------------------------- |
| Bart Oostveen | <bart@bartoostveen.nl> | <https://bartoostveen.nl> |

## Source Code

- <https://git.bartoostveen.nl/bart/git-pages-chart.git>

## Values

| Key | Type | Default | Description |
| ---- - | --- - -- | ---- - ---- | ------ ------- |
| affinity | object | `{}` ||
| autoscaling | object | `{"enabled":false,"maxReplicas":100,"minReplicas":1,"targetCPUUtilizationPercentage":80}` | This section is for setting up autoscaling; more information: <https://kubernetes.io/docs/concepts/workloads/autoscaling/>/> |
| caddy | object | `{"args":[],"command":[],"config":"{\n    admin off\n    persist_config off\n    email {env.ACME_EMAIL}\n    auto_https disable_redirects\n\n    on_demand_tls {\n        permission http http://localhost:3001\n    }\n}\n\nhttp://, https:// {\n    tls {\n        on_demand\n    }\n\n    reverse_proxy http://localhost:3000\n}\n","containerPorts":{"http":80,"https":443},"enabled":false,"env":[],"envFrom":[],"extraVolumeMounts":[],"image":{"pullPolicy":"IfNotPresent","repository":"caddy","tag":"2.11.9-alpine"},"livenessProbe":{"initialDelaySeconds":5,"periodSeconds":10,"tcpSocket":{"port":"caddy-http"}},"persistence":{"accessModes":["ReadWriteOnce"],"enabled":false,"mountPath":"/data","size":"1Gi","subPath":""},"readinessProbe":{"initialDelaySeconds":5,"periodSeconds":10,"tcpSocket":{"port":"caddy-http"}},"resources":{},"securityContext":{},"service":{"annotations":{},"httpPort":80,"httpsPort":443,"nodePort":{"http":"","https":""},"type":""}}` | Caddy reverse proxy sidecar configuration for TLS termination and On-Demand TLS It provisions TLS certificates through git-pages' proxy functionality/port on-demand. |
| caddy.command | list | `[]` | Container command and arguments (leave empty to use image defaults) |
| caddy.config | string | `"{\n    admin off\n    persist_config off\n    email {env.ACME_EMAIL}\n    auto_https disable_redirects\n\n    on_demand_tls {\n        permission http http://localhost:3001\n    }\n}\n\nhttp://, https:// {\n    tls {\n        on_demand\n    }\n\n    reverse_proxy http://localhost:3000\n}\n"` | Caddyfile configuration |
| caddy.containerPorts | object | `{"http":80,"https":443}` | Container ports for Caddy |
| caddy.enabled | bool | `false` | Enable Caddy reverse proxy container |
| caddy.env | list | `[]` | Environment variables for Caddy |
| caddy.envFrom | list | `[]` | Environment variables from secrets/configmaps |
| caddy.extraVolumeMounts | list | `[]` | Additional volume mounts for the Caddy container |
| caddy.image | object | `{"pullPolicy":"IfNotPresent","repository":"caddy","tag":"2.11.9-alpine"}` | Caddy container image |
| caddy.image.tag | string | `"2.11.9-alpine"` | Overrides the image tag |
| caddy.livenessProbe | object | `{"initialDelaySeconds":5,"periodSeconds":10,"tcpSocket":{"port":"caddy-http"}}` | Liveness probe for Caddy |
| caddy.persistence | object | `{"accessModes":["ReadWriteOnce"],"enabled":false,"mountPath":"/data","size":"1Gi","subPath":""}` | Persistent storage configuration for Caddy data (certificates, keys) |
| caddy.readinessProbe | object | `{"initialDelaySeconds":5,"periodSeconds":10,"tcpSocket":{"port":"caddy-http"}}` | Readiness probe for Caddy |
| caddy.resources | object | `{}` | Resource requests and limits for the Caddy container |
| caddy.securityContext | object | `{}` | Security context for the Caddy container |
| caddy.service | object | `{"annotations":{},"httpPort":80,"httpsPort":443,"nodePort":{"http":"","https":""},"type":""}` | Caddy service configuration |
| caddy.service.annotations | object | `{}` | Service annotations when Caddy is enabled |
| caddy.service.nodePort | object | `{"http":"","https":""}` | nodePorts for NodePort service type |
| caddy.service.type | string | `""` | Service type override when Caddy is enabled (e.g. LoadBalancer, NodePort, ClusterIP). If not set, inherits .Values.service.type. |
| fullnameOverride | string | `""` ||
| gitPages.config | object | `{"acme":{"accept-tos":false,"directory":"https://acme-v02.api.letsencrypt.org/directory","email":""},"audit":{"collect":false,"include-ip":"","node-id":0,"notify-url":""},"fallback":{"insecure":false,"proxy-to":"https://codeberg.page"},"limits":{"allow-basic-auth":false,"allow-expiration":false,"allowed-custom-headers":["X-Clacks-Overhead"],"allowed-repository-url-prefixes":[],"concurrent-uploads":1024,"forbidden-domains":[],"git-large-object-threshold":"1M","max-inline-file-size":"256B","max-manifest-size":"1M","max-site-size":"128M","max-symlink-depth":16,"update-timeout":"60s"},"log-format":"text","observability":{"slow-response-threshold":"500ms"},"secrets":{"fs":{"root":"/data"},"type":"fs"},"server":{"https":"-","metrics":"tcp/0.0.0.0:3002","pages":"tcp/0.0.0.0:3000","proxy":"-"},"storage":{"fs":{"root":"/data"},"type":"fs"},"wildcard":[{"authorization":"forgejo","clone-url":"https://codeberg.org/<user>/<project>.git","domain":"codeberg.page","index-repo":"pages","index-repo-branch":"main"}]}` | Configuration for git-pages in YAML format See: <https://git-pages.org/running-a-server/#configuration>n> |
| gitPages.config.acme | object | `{"accept-tos":false,"directory":"https://acme-v02.api.letsencrypt.org/directory","email":""}` | ACME configuration for automatic TLS certificate provisioning. Ignored if the `https`` listener is set to "-" |
| gitPages.config.server | object | `{"https":"-","metrics":"tcp/0.0.0.0:3002","pages":"tcp/0.0.0.0:3000","proxy":"-"}`| Listener configuration. Use "-" to disable the listener. |
| httpRoute | object |`{"annotations":{},"enabled":false,"hostnames":["git-pages.local"],"parentRefs":[{"name":"gateway","sectionName":"http"}],"rules":[{"matches":[{"path":{"type":"PathPrefix","value":"/headers"}}]}]}`| Expose the service via gateway-api HTTPRoute Requires Gateway API resources and suitable controller installed within the cluster (see: <https://gateway-api.sigs.k8s.io/guides/>/>) |
| httpRoute.annotations | object |`{}`| HTTPRoute annotations. |
| httpRoute.enabled | bool |`false`| HTTPRoute enabled. |
| httpRoute.hostnames | list |`["git-pages.local"]`| Hostnames matching HTTP header. |
| httpRoute.parentRefs | list |`[{"name":"gateway","sectionName":"http"}]`| Which Gateways this Route is attached to. |
| httpRoute.rules | list |`[{"matches":[{"path":{"type":"PathPrefix","value":"/headers"}}]}]`| List of rules and filters applied. |
| image | object |`{"pullPolicy":"IfNotPresent","repository":"codeberg.org/git-pages/git-pages","tag":""}`| This sets the container image; more information: <https://kubernetes.io/docs/concepts/containers/images/>/> |
| image.pullPolicy | string |`"IfNotPresent"`| This sets the pull policy for images. |
| image.tag | string |`""`| Overrides the image tag whose default is the chart appVersion. |
| imagePullSecrets | list |`[]`| This is for the secrets for pulling an image from a private repository; more information: <https://kubernetes.io/docs/tasks/configure-pod-container/pull-image-private-registry/>/> |
| ingress | object |`{"annotations":{},"className":"","enabled":false,"hosts":[{"host":"git-pages.local","paths":[{"path":"/","pathType":"ImplementationSpecific"}]}],"tls":[]}`| This block is for setting up the ingress; more information: <https://kubernetes.io/docs/concepts/services-networking/ingress/>/> |
| livenessProbe | object |`{"tcpSocket":{"port":"http"}}`| This is to setup the liveness and readiness probes; more information: <https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/>/> |
| nameOverride | string |`""`| This is to override the chart name. |
| nodeSelector | object |`{}`||
| persistence | object |`{"enabled":true,"mountPath":"/data","size":"10Gi"}`| Persistent storage configuration for deployed sites |
| podAnnotations | object |`{}`| This is for setting Kubernetes Annotations to a Pod. For more information check out: <https://kubernetes.io/docs/concepts/overview/working-with-objects/annotations/>/> |
| podLabels | object |`{}`| This is for setting Kubernetes Labels to a Pod. For more information check out: <https://kubernetes.io/docs/concepts/overview/working-with-objects/labels/>/> |
| podSecurityContext | object |`{}`||
| readinessProbe.tcpSocket.port | string |`"http"`||
| replicaCount | int |`1`| This will set the replicaset count; more information: <https://kubernetes.io/docs/concepts/workloads/controllers/replicaset/>/> |
| resources | object |`{}`||
| securityContext | object |`{}`||
| service | object |`{"annotations":{},"metricsPort":3002,"port":3000,"proxyPort":3001,"type":"ClusterIP"}`| This is for setting up a service; more information: <https://kubernetes.io/docs/concepts/services-networking/service/>/> |
| service.annotations | object |`{}`| Annotations to add to the service |
| service.port | int |`3000`| This sets the ports; more information: <https://kubernetes.io/docs/concepts/services-networking/service/#field-spec-ports>s> |
| service.type | string |`"ClusterIP"`| This sets the service type; more information: <https://kubernetes.io/docs/concepts/services-networking/service/#publishing-services-service-types>s> |
| serviceAccount | object |`{"annotations":{},"automount":true,"create":true,"name":""}`| This section builds out the service account; more information: <https://kubernetes.io/docs/concepts/security/service-accounts/>/> |
| serviceAccount.annotations | object |`{}`| Annotations to add to the service account. |
| serviceAccount.automount | bool |`true`| Automatically mount a ServiceAccount's API credentials? |
| serviceAccount.create | bool |`true`| Specifies whether a service account should be created. |
| serviceAccount.name | string |`""`| The name of the service account to use. If not set and create is true, a name is generated using the fullname template. |
| serviceMonitor.enabled | bool |`false`||
| serviceMonitor.interval | string |`"30s"`||
| serviceMonitor.namespace | string |`""`||
| serviceMonitor.scrapeTimeout | string |`"10s"`||
| strategy | object |`{"type":"Recreate"}`| Deployment strategy with a better sensible default for a service with shared storage |
| tolerations | list |`[]`||
| volumeMounts | list |`[]`| Additional volumeMounts on the output Deployment definition. |
| volumes | list |`[]` | Additional volumes on the output Deployment definition. |
