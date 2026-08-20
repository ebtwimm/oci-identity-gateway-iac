# 🚀 OCI Cloud-Native Identity Gateway & Microservices Infrastructure

An enterprise-grade, fully automated microservices architecture deployed on **Oracle Cloud Infrastructure (OCI)** using **Terraform**, **Oracle Kubernetes Engine (OKE)**, **OCI DevOps CI/CD Pipelines**, and instrumented with **OpenTelemetry & OCI Application Performance Monitoring (APM)**.

---

## 🏗️ Architecture & Technology Stack

* **Cloud Provider:** Oracle Cloud Infrastructure (OCI) (`me-jeddah-1`)
* **Infrastructure as Code (IaC):** Terraform
* **Container Orchestration:** Oracle Kubernetes Engine (OKE) with NGINX Ingress Controller
* **CI/CD Automation:** OCI DevOps Build Pipelines & OCI Container Registry (OCIR)
* **Application Services:** Python FastAPI microservices (`auth-service`, `user-profile-service`)
* **Observability:** OpenTelemetry SDK & OCI Application Performance Monitoring (APM)

---

## 📂 Project Structure


oci-identity-gateway-iac/
├── auth-service/            # FastAPI microservice (Auth & Login)
├── user-profile-service/    # FastAPI microservice (User profiles)
├── apm.tf                   # Terraform config for OCI APM Domain
├── devops.tf                # Terraform config for OCI DevOps Projects & Pipelines
├── network.tf               # VCN, subnets, internet gateways, and security lists
├── ocir.tf                  # OCI Container Registry setup
├── oke.tf                   # OKE Kubernetes cluster and node pools
├── provider.tf              # OCI Provider configuration
├── variables.tf             # Terraform input variables
├── build_spec.yaml          # OCI DevOps managed build specification
├── deployment.yaml          # Kubernetes deployment manifests
├── ingress.yaml             # NGINX Ingress routing rules
├── deploy.ps1               # Deployment automation helper script
├── delete.ps1               # Teardown automation helper script
└── README.md                # Project documentation
🛠️ Implementation Roadmap & Status
Codify and Provision Infrastructure (Days 1–2): Provisioned core networking, OKE clusters, and APM domains via Terraform.

Containerized Microservices (Days 3–4): Developed lightweight FastAPI microservices with defined requirements.txt dependencies.

Secrets Management (Day 5): Configured secure environment variables for APM data keys and service authentication.

Kubernetes Orchestration (Days 6–7): Deployed services onto OKE with active health checks and NGINX Ingress path-based routing (/auth and /profile).

Automated CI/CD Pipelines (Days 8–9): Implemented OCI DevOps build specs (build_spec.yaml) to automatically build, tag, and push images to OCIR.

Distributed Tracing & APM (Day 10): Integrated OpenTelemetry libraries to capture live distributed request spans and export telemetry straight to OCI APM.

🚦 How to Deploy & Test
Prerequisite: Make sure Docker Desktop is open and the engine is running before executing scripts or provisioning containers.

1. Provision Infrastructure with Terraform
PowerShell
terraform init
terraform apply -auto-approve
2. Configure Kubeconfig & Verify Environment
PowerShell
$env:KUBECONFIG=".\kubeconfig"
kubectl get pods
3. Trigger CI/CD Build Pipeline
Push code updates to your repository.

Start a manual run in the OCI DevOps Build Pipelines console to compile and push new container images to OCIR.

4. Deploy to Kubernetes & Configure Ingress
PowerShell
kubectl apply -f deployment.yaml
kubectl apply -f ingress.yaml

# Verify Ingress routing status
kubectl get ingress
kubectl describe ingress gateway-ingress
5. Using Automation Scripts & Cluster Management
If using the provided PowerShell helper scripts for deployment or teardown, make sure to bypass script execution policy if needed:

PowerShell
Set-ExecutionPolicy Bypass -Scope Process

# Run deployment helper script
powershell -ExecutionPolicy Bypass -File .\deploy.ps1
# Or directly:
.\deploy.ps1

# Monitor pod rollouts in real-time
kubectl get pods -w

# Cleanup/Teardown helper script (if resetting environment)
powershell -ExecutionPolicy Bypass -File .\delete.ps1
kubectl delete pods --all
6. Test Endpoints via Ingress
Access the live microservices through your NGINX Ingress public IP:

Health Check: http://<INGRESS_IP>/auth/health

Login Endpoint: http://<INGRESS_IP>/auth/login

Author: Ebtsam Al-Yzidi
