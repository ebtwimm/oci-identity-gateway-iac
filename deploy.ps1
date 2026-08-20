# Stop execution if any command fails
$ErrorActionPreference = "Stop"

Write-Host "=== [1/10] Provisioning Infrastructure with Terraform == ==" -ForegroundColor Cyan
terraform apply -auto-approve

Write-Host "=== [2/10] Configuring KUBECONFIG ===" -ForegroundColor Cyan
$env:KUBECONFIG=".\kubeconfig"

Write-Host "=== [3/10] Authenticating with OCIR ===" -ForegroundColor Cyan
docker login me-jeddah-1.ocir.io

Write-Host "=== [4/10] Building Local Docker Images ===" -ForegroundColor Cyan
docker build -t me-jeddah-1.ocir.io/ax92czhpay3y/identity-gateway/auth-service:v1 ./auth-service
docker build -t me-jeddah-1.ocir.io/ax92czhpay3y/identity-gateway/user-profile-service:v1 ./user-profile-service

Write-Host "=== [5/10] Pushing Images to OCIR ===" -ForegroundColor Cyan
docker push me-jeddah-1.ocir.io/ax92czhpay3y/identity-gateway/auth-service:v1
docker push me-jeddah-1.ocir.io/ax92czhpay3y/identity-gateway/user-profile-service:v1

Write-Host "=== [6/10] Creating Kubernetes Secrets ===" -ForegroundColor Cyan
# App Secrets
kubectl create secret generic app-secrets `
  --from-literal=jwt-signing-key="super-secret-jwt-key-change-me" `
  --from-literal=database-password="super-secret-db-password" `
  --dry-run=client -o yaml | kubectl apply -f -

# OCIR Registry Secret (using your provided credentials)
kubectl create secret docker-registry ocir-secret `
  --namespace=default `
  --docker-server=me-jeddah-1.ocir.io `
  --docker-username="ax92czhpay3y/Default/aebtsam@techvisions.com.sa" `
  --docker-password="8;#3:o>uGPt59KZ7D7}5" `
  --docker-email="aebtsam@techvisions.com.sa" `
  --dry-run=client -o yaml | kubectl apply -f -

Write-Host "=== [7/10] Applying Kubernetes Deployments & Services ===" -ForegroundColor Cyan
kubectl apply -f k8s-deployments.yaml

Write-Host "=== [8/10] Installing NGINX Ingress Controller ===" -ForegroundColor Cyan
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/cloud/deploy.yaml

Write-Host "=== [9/10] Applying Ingress Routing Rules ===" -ForegroundColor Cyan
kubectl apply -f ingress.yaml

Write-Host "=== [10/10] Fetching External Load Balancer IP ===" -ForegroundColor Cyan
Write-Host "Waiting for external IP assignment..." -ForegroundColor Yellow
kubectl get svc ingress-nginx-controller -n ingress-nginx

Write-Host "Deployment completed successfully!" -ForegroundColor Green