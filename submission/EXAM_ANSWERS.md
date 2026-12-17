# TaskFlow (SSED-ESE-Mock) — Exam Written Answers

## Lab 1: Multi-Container Networking & Reverse Proxy (Docker Compose & Nginx)

1. **Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?**
   - **Automatic DNS service discovery:** Containers on a user-defined bridge network resolve each other by service or container name (e.g., `backend:3000`, `postgres:5432`, `redis:6379`) via Docker's embedded DNS server, whereas the default `bridge` network requires legacy `--link` flags or fragile hardcoded IP addresses.
   - **Network isolation & scoping:** Only containers explicitly attached to the user-defined bridge can communicate over it, isolating application tiers from unrelated containers.
   - **Dynamic attach/detach:** Containers can be connected to or disconnected from user-defined networks on the fly without recreating the container.

2. **Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.**
   - Nginx listens on the public entry point (port `80`), serves the compiled React SPA static files from `/usr/share/nginx/html` (falling back to `/index.html` for client-side routes), and proxies `/api/` and `/health` requests internally to `http://backend:3000` over the `app-net` bridge network so the backend, PostgreSQL, and Redis never need to expose host ports.
   - **Forwarded headers:**
     - `Host $host`: Preserves the original `Host` header requested by the client so the backend knows the external hostname/port.
     - `X-Real-IP $remote_addr`: Passes the client's actual IP address instead of the Nginx proxy container's IP.
     - `X-Forwarded-For $proxy_add_x_forwarded_for`: Appends the client IP to the proxy chain for auditing, rate limiting, and geolocation.
     - `X-Forwarded-Proto $scheme`: Tells the backend whether the original client request used `http` or `https`, enabling accurate redirect URLs and secure cookie handling.

---

## Lab 2: Container Image Publishing & VM Deployment

1. **Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.**
   1. **Build & Tag:** Build immutable, version-tagged images from `Dockerfile`s (e.g., `localhost:5000/ssed-frontend:1.0.0` and `localhost:5000/ssed-backend:1.0.0`).
   2. **Push to Registry:** Push the tagged images to a container registry reachable from both the build host and target VM (local `registry:2` on port `5000` or a cloud registry).
   3. **Prepare Target VM:** Provision the VM, install Docker Engine + Docker Compose, configure the host registry in `/etc/docker/daemon.json` (`insecure-registries`) if using plain HTTP, and harden the firewall (`ufw allow OpenSSH`, `ufw allow 80/tcp`, `ufw enable`).
   4. **Pull & Run:** Transfer the deployment Compose file and database init script to the VM, run `docker compose pull`, and start containers in detached mode (`docker compose up -d`) without publishing internal database, cache, or backend ports.
   5. **Verify:** Confirm containers are `Up` via `docker ps` and verify HTTP access from the host at `http://<VM_IP>`.

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

1. **Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.**
   - **Declarative provisioning:** You describe the desired end state of resources in HCL (`.tf` files) rather than imperative step-by-step commands; Terraform builds a dependency graph and computes the minimal diff needed to reach that state.
   - **Providers:** Plugins (such as `kreuzwerker/docker`) that translate HCL resource blocks into API calls against the target platform (Docker Engine, cloud APIs, hypervisors).
   - **State file (`terraform.tfstate`):** Maps HCL resource definitions to real-world resource IDs and attributes, enabling drift detection, dependency ordering, idempotent plans, and clean teardowns.

2. **What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?**
   - **`terraform init`:** Initializes the working directory, configures the state backend, and downloads required provider plugins and modules.
   - **`terraform plan`:** Refreshes state from real infrastructure, compares it against the HCL configuration, and outputs a dry-run execution plan (create/update/replace/destroy) without modifying resources.
   - **`terraform apply`:** Executes the approved execution plan in dependency order to create, update, or delete resources and records the updated resource state in `terraform.tfstate`.
   - **`terraform destroy`:** Computes the reverse dependency graph and tears down all resources tracked in the state file cleanly.

---

## Lab 4: Container Orchestration with Kubernetes

1. **Explain the exact purpose of the following fields in your manifests:**
   - **`apiVersion`:** Specifies the Kubernetes API group and version (e.g., `apps/v1`, `v1`) used to parse the resource schema.
   - **`kind`:** Declares the Kubernetes object type (e.g., `Deployment`, `Service`, `ConfigMap`).
   - **`metadata`:** Holds identifying attributes such as `name`, `namespace`, and `labels`.
   - **`spec`:** Defines the desired state and configuration of the resource.
   - **`replicas`:** Sets the desired number of identical Pod instances maintained by a Deployment's ReplicaSet.
   - **`selector`:** Defines label queries (`matchLabels` in Deployments, key-value map in Services) to identify which Pods the controller or Service manages/routes to.
   - **`template`:** Contains the Pod metadata and Pod `spec` blueprint used by the Deployment to create new Pods.
   - **Service `type`:** Determines how the Service is exposed (`ClusterIP` for cluster-internal access, `NodePort` for exposing a static port on every node, `LoadBalancer` for external cloud/metal load balancers).
   - **`port`:** The port exposed by the Service itself to clients calling the Service.
   - **`targetPort`:** The port on the backend Pod container to which the Service forwards incoming traffic.

---

## Lab 5: Application Release Management with Helm Charts

1. **Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.**
   - **`helm install`:** Renders Go templates with `values.yaml` / `--set` overrides, submits the manifests to Kubernetes, and stores the release metadata as **Revision 1** in a Kubernetes Secret.
   - **`helm upgrade`:** Renders updated templates/values, diffs against the live release, applies changes atomically (`--atomic` / `--wait`), and records a new revision (**Revision 2**).
   - **`helm rollback`:** Restores the manifest and values snapshot of a specified prior revision (e.g., Revision 1). Importantly, **Helm never overwrites history**: rolling back from Revision 2 to Revision 1 creates a new monotonically increasing **Revision 3** whose state matches Revision 1.
   - **`helm uninstall`:** Deletes all Kubernetes resources belonging to the release and purges the release history cleanly.

---

## Lab 6: Observability, Alerting & Dashboards (Prometheus & Grafana)

1. **Differentiate between Prometheus and Grafana in a monitoring architecture, clearly stating the primary responsibility of each.**
   - **Prometheus:** A time-series metrics collection, storage, and alerting engine. It periodically scrapes `/metrics` endpoints over HTTP, stores time-series data in its TSDB, evaluates PromQL queries, and triggers alert rules (`pending` / `firing`).
   - **Grafana:** A visualization and dashboarding platform. It connects to data sources like Prometheus and renders interactive time-series graphs, gauges, and tables from PromQL queries for human inspection and incident triage.

2. **Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.**
   - **Metrics** (e.g., `http_requests_total`, `http_request_duration_seconds_bucket`, `up`, `node_cpu_seconds_total`) continuously capture raw quantitative signals from the application and host.
   - **Alerts** evaluate PromQL thresholds against those metrics (such as `histogram_quantile(0.95, ...)` > 0.5s or `up == 0`) to automatically **detect** anomalies and **notify** operators when SLOs degrade.
   - **Dashboards** correlate request throughput, p95 latency, 5xx error rates, and CPU/memory utilization side by side so engineers can **diagnose** whether a slowdown stems from traffic spikes, resource exhaustion, or backend/database errors.
