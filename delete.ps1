# Ensure KUBECONFIG is targeted properly incase it's a fresh shell session
$env:KUBECONFIG=".\kubeconfig"

Write-Host "=== [1/6] Deleting Ingress Routing Rules ===" -ForegroundColor Yellow
kubectl delete -f ingress.yaml --ignore-not-found=true

Write-Host "=== [2/6] Deleting NGINX Ingress Controller (Triggers OCI Load Balancer Deletion) ===" -ForegroundColor Yellow
kubectl delete -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/cloud/deploy.yaml --ignore-not-found=true

Write-Host "=== [3/6] Deleting Application Deployments and Services ===" -ForegroundColor Yellow
kubectl delete -f k8s-deployments.yaml --ignore-not-found=true

Write-Host "=== [4/6] Deleting Kubernetes Secrets ===" -ForegroundColor Yellow
kubectl delete secret app-secrets ocir-secret --ignore-not-found=true

Write-Host "=== [5/6] Waiting 50 Seconds for OCI to Release VNICs & Load Balancer ===" -ForegroundColor Yellow
Start-Sleep -Seconds 50

Write-Host "=== [6/6] Destroying OCI Infrastructure via Terraform ===" -ForegroundColor Yellow
terraform destroy -auto-approve

Write-Host "Teardown completed successfully!" -ForegroundColor Green