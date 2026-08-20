# ==========================================
# 6. OCI Application Performance Monitoring
# ==========================================

resource "oci_apm_apm_domain" "identity_gateway_apm_domain" {
  compartment_id = var.compartment_ocid
  display_name   = "identity-gateway-apm-domain"
  description    = "APM domain for Identity Gateway microservices"
}

output "apm_data_upload_endpoint" {
  value       = oci_apm_apm_domain.identity_gateway_apm_domain.data_upload_endpoint
  description = "Use this endpoint in your Kubernetes environment variables"
}