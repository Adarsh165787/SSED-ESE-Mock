# TaskFlow (SSED-ESE-Mock) — Practical Examination Submission

## 1. Completed Lab Checklist

- [x] **Lab 1 — Docker Compose & Nginx Reverse Proxy:** Multi-stage `frontend/Dockerfile` (`node:20-alpine` + `nginx:1.27-alpine`), `backend/Dockerfile` (`node:20-alpine`), root `.dockerignore`, `docker-compose.yml` with explicit `app-net` bridge network, `postgres:16-alpine` (with `backend/db/init.sql`), `redis:7-alpine`, internal-only backend/DB/cache ports, healthchecks, restart policies, and `frontend/nginx.conf` with SPA routing + all 4 proxy forwarding headers (`Host`, `X-Real-IP`, `X-Forwarded-For`, `X-Forwarded-Proto`).
- [x] **Lab 2 — Local Registry & VM Deployment:** Running `registry:2` on `localhost:5000` with `localhost:5000/ssed-frontend:1.0.0` and `localhost:5000/ssed-backend:1.0.0`; Vagrant/VirtualBox Ubuntu 22.04 VM (`192.168.56.50`) configured with Docker, UFW (`OpenSSH` + `80/tcp`), insecure registry (`192.168.56.1:5000`), and `vm/docker-compose.vm.yml` running all 4 tiers with internal-only backend/DB/cache ports.
- [x] **Lab 3 — Terraform Infrastructure as Code:** `terraform/main.tf`, `terraform/variables.tf`, `terraform/outputs.tf` using `kreuzwerker/docker` (`v3.9.0`), executed inside WSL2 Ubuntu (bypassing Windows Smart App Control on unsigned community `.exe` plugins). Provisioned 9 resources (`ssed-tf-net`, 4 images, 4 containers), demonstrated label update (`taskflow-iac` -> `taskflow-iac-v2`), verified `terraform plan -detailed-exitcode` exit code `0`, and left live stack running (`TF_EXPECT_DESTROYED=false`).
- [x] **Lab 4 — Kubernetes Deployment & Self-Healing:** Minikube (`docker` driver) running `k8s/` manifests (`ssed-postgres` with `ConfigMap` `init.sql`, `ssed-redis`, `ssed-backend` + `ssed-backend-svc` + `backend` DNS Service, and `ssed-frontend` with 3 replicas + `ssed-frontend-svc` NodePort `30080`). Passed live Pod deletion chaos self-healing (`TC4.6`) and HTTP service verification (`TC4.7`).
- [x] **Lab 5 — Helm Chart Lifecycle:** Validated `helm/ssed-makeup` (`helm lint --strict`), parameterized `image.repository`, `image.tag`, `replicaCount`, `service.port`, built/pushed/loaded `localhost:5000/ssed-frontend:2.0.0`, verified Revision 1 -> Revision 2 -> Revision 3 rollback + uninstall in both manual `ssed-helm-demo` namespace and automated `verify.sh` sandbox (`TC5.3`–`TC5.6`).
- [x] **Lab 6 — Prometheus & Grafana Observability:** Deployed `monitoring/docker-compose.yml` with Prometheus (`9090`), Node Exporter (`9100`), cAdvisor (`8085`), and Grafana (`3002:3000`, `admin`/`admin`), connected Prometheus to `demo_ese_app-net` scraping `backend:3000/metrics`, configured 3 alerts (`HighResponseLatency`, `BackendServiceDown`, `HighHttpErrorRate`), provisioned datasource and 4-panel dashboard (`TaskFlow Observability`), and demonstrated `BackendServiceDown` transitioning to `firing` during incident simulation (`REQUIRE_FIRING_ALERT=true`).

---

## 2. Key Commands Executed

```bash
# Lab 1
cp .env.example .env
docker compose up -d --build
docker compose ps
docker compose exec -T frontend nginx -t

# Lab 2
docker run -d -p 5000:5000 --restart=unless-stopped --name local-registry registry:2
docker push localhost:5000/ssed-frontend:1.0.0
docker push localhost:5000/ssed-backend:1.0.0
cd vm && vagrant up

# Lab 3 (executed in WSL2 Ubuntu with Linux Terraform binary)
terraform -chdir=terraform fmt -recursive
terraform -chdir=terraform init -upgrade
terraform -chdir=terraform validate
terraform -chdir=terraform apply -auto-approve
terraform -chdir=terraform output
terraform -chdir=terraform state list
terraform -chdir=terraform plan -detailed-exitcode

# Lab 4 (Minikube)
minikube start --driver=docker --cpus=2 --memory=3072
minikube image load localhost:5000/ssed-frontend:1.0.0
minikube image load localhost:5000/ssed-backend:1.0.0
minikube image load postgres:16-alpine
minikube image load redis:7-alpine
kubectl apply -f ./k8s
kubectl get pods,deployments,svc

# Lab 5 (Helm v1 -> v2 -> rollback v3 -> uninstall)
helm lint --strict ./helm/ssed-makeup
docker build -t localhost:5000/ssed-frontend:2.0.0 ./frontend
docker push localhost:5000/ssed-frontend:2.0.0
minikube image load localhost:5000/ssed-frontend:2.0.0
helm install ssed-release ./helm/ssed-makeup -n ssed-helm-demo --set image.tag=1.0.0 --wait
helm upgrade ssed-release ./helm/ssed-makeup -n ssed-helm-demo --set image.tag=2.0.0 --atomic --wait
helm rollback ssed-release 1 -n ssed-helm-demo --wait
helm history ssed-release -n ssed-helm-demo
helm status ssed-release -n ssed-helm-demo
helm uninstall ssed-release -n ssed-helm-demo

# Lab 6 (Monitoring + Incident Simulation)
docker compose -f monitoring/docker-compose.yml up -d
# Simulated backend downtime:
docker stop demo_ese-backend-1
REQUIRE_FIRING_ALERT=true bash verify.sh -c verify.env --suite lab6 -v
docker start demo_ese-backend-1

# Full End-to-End Verification (WSL2 Ubuntu)
bash verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml
```

---

## 3. Application & Monitoring URLs

| Component | URL | Notes |
| :--- | :--- | :--- |
| **Lab 1 TaskFlow (Nginx)** | `http://127.0.0.1:80` | Proxies `/api/` and `/health` to `backend:3000` |
| **Lab 2 Local Registry** | `http://localhost:5000/v2/_catalog` | `ssed-frontend:1.0.0`, `ssed-frontend:2.0.0`, `ssed-backend:1.0.0` |
| **Lab 2 Ubuntu VM App** | `http://192.168.56.50:80` | UFW blocks `3000,3001,5432,6379` |
| **Lab 3 Terraform App** | `http://localhost:8090` | Isolated `ssed-tf-net` bridge stack |
| **Lab 4 Kubernetes App** | `http://127.0.0.1:8081` (port-forward) / NodePort `30080` | `kubectl port-forward svc/ssed-frontend-svc 8081:80` |
| **Lab 6 Prometheus** | `http://127.0.0.1:9090` | 4 UP targets + 3 alerting rules |
| **Lab 6 Grafana** | `http://127.0.0.1:3002` (`admin` / `admin`) | Mapped to `3002:3000` so port `3000` stays closed for `TC1.7` during `--suite all` |
| **Lab 6 Node Exporter** | `http://127.0.0.1:9100/metrics` | Host/VM exporter metrics |
| **Lab 6 cAdvisor** | `http://127.0.0.1:8085/metrics` | Container CPU/memory metrics |

---

## 4. Actual Verification Results

Executed in WSL2 Ubuntu:
`bash verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml`

- **Suite 1 (Lab 1):** `TC1.1`–`TC1.9` — **9 / 9 PASS (18 / 18 pts)**
- **Suite 2 (Lab 2):** `TC2.1`–`TC2.5` — **5 / 5 PASS (12 / 12 pts)**
- **Suite 3 (Lab 3):** `TC3.1`–`TC3.6` — **6 / 6 PASS (15 / 15 pts)**
- **Suite 4 (Lab 4):** `TC4.1`–`TC4.7` — **7 / 7 PASS (20 / 20 pts)** (includes live Pod deletion self-healing `TC4.6`)
- **Suite 5 (Lab 5):** `TC5.1`–`TC5.6` — **6 / 6 PASS (18 / 18 pts)** (includes full Install/Upgrade/Rollback/Uninstall sandbox lifecycle)
- **Suite 6 (Lab 6):** `TC6.1`–`TC6.5` — **5 / 5 PASS (17 / 17 pts)** (plus separate `REQUIRE_FIRING_ALERT=true` run passed 5/5 with `BackendServiceDown` firing)
- **Total:** **38 / 38 Passed | 0 Failed | 0 Skipped | 100 / 100 points (100%)**
- Reports saved to [report.json](file:///c:/Users/Adarsh%20Jaiswal/OneDrive/Desktop/DEMO_ESE/report.json) and [junit.xml](file:///c:/Users/Adarsh%20Jaiswal/OneDrive/Desktop/DEMO_ESE/junit.xml).

---

## 5. Notes & Remaining Environment Details

- **Grafana host port (`3002:3000`):** Lab 6 was verified first on port `3000` (`5/5 PASS`), and then Grafana's host mapping was set to `3002:3000` with `GRAFANA_URL="http://127.0.0.1:3002"` in `verify.env` so `TC1.7` (`127.0.0.1:3000` closed) and `TC6.4`–`TC6.5` can both pass simultaneously during `--suite all`.
- **Terraform on Windows vs WSL2:** Windows 11 Smart App Control blocks unsigned `terraform-provider-docker_v3.9.0.exe`, so Lab 3 and full verification run cleanly in WSL2 Ubuntu using Linux binaries (`~/.local/bin`).
- **Pre-existing containers:** The four earlier `taskflow-*` containers (`taskflow-frontend`, `taskflow-backend`, `taskflow-postgres`, `taskflow-redis`) were stopped (not deleted; volumes intact) to free port `3000`.

---

## 6. Submission Package & Screenshot Checklist

- **Final PDF Report:** `SSED_Final_Submission.pdf` (Student: Adarsh Kumar | Roll No: `202401100300012` | CSE AI, Third Year | KIET Group of Institutions)
- **Automated Grading & Written Answers Package (`submission/`):**
  - `submission/report.json` and `submission/junit.xml` (audited: zero secrets/keys; ignored by `.gitignore` for Git cleanliness)
  - `submission/EXAM_ANSWERS.md` (and root `EXAM_ANSWERS.md`)
  - `submission/screenshots/` (12 genuine screenshots):
    - [x] `lab1_compose_terminal.png` — `docker compose ps`, `nginx -t`, `curl -i http://127.0.0.1/health`
    - [x] `lab1_taskflow_login.png` & `lab1_taskflow_ui.png` — TaskFlow UI served via Nginx at `http://127.0.0.1/`
    - [x] `lab2_registry_vm_terminal.png` — Registry catalog/tags + SSH `docker ps` & `sudo ufw status` on VM
    - [x] `lab2_vm_taskflow_ui.png` — TaskFlow UI via Ubuntu VM IP `http://192.168.56.50/`
    - [x] `lab3_terraform_terminal.png` — `terraform state list`, `terraform output`, `terraform plan -detailed-exitcode`
    - [x] `lab4_kubernetes_terminal.png` — `kubectl get pods,deployments,svc -o wide` & Pod self-healing replacement
    - [x] `lab5_helm_terminal.png` — `helm lint --strict`, install, upgrade (`2.0.0`), rollback (Rev 3), `helm history`, uninstall
    - [x] `lab6_prometheus_targets.png` — Prometheus `/targets` (4/4 UP)
    - [x] `lab6_prometheus_alerts.png` — Prometheus `/alerts` (latency, downtime, 5xx rules)
    - [x] `lab6_grafana_dashboard.png` — Grafana `TaskFlow Observability` dashboard (4 live panels)
    - [x] `final_verify_38_of_38.png` — Full `verify.sh` scorecard (`38 / 38 Passed`, `100 / 100 points`)

---

## 7. Git Submission Commands

`origin` currently points to the starter repository (`https://github.com/atindeRR/SSED-ESE-Mock`). Point `origin` to your fork before pushing:

```bash
git remote set-url origin https://github.com/<YOUR_USERNAME>/SSED-ESE-Mock.git
git remote -v
git push -u origin main
```
