# Create Container Repository for Auth Service
resource "oci_artifacts_container_repository" "auth_service_repo" {
  compartment_id = var.compartment_ocid
  display_name   = "identity-gateway/auth-service"
  is_immutable   = false
  is_public      = false
}

# Create Container Repository for User Profile Service
resource "oci_artifacts_container_repository" "profile_service_repo" {
  compartment_id = var.compartment_ocid
  display_name   = "identity-gateway/user-profile-service"
  is_immutable   = false
  is_public      = false
}