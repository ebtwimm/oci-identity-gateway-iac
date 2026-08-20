# 1. Fetch available Availability Domains in your region
data "oci_identity_availability_domains" "ads" {
  compartment_id = var.compartment_ocid
}

# 2. Fetch OKE-certified node image filtered specifically for x86_64, OL8, and standard nodes
data "oci_containerengine_node_pool_option" "oke_options" {
  node_pool_option_id   = "all"
  node_pool_os_arch     = "x86_64"
  node_pool_k8s_version = "v1.36.1"
}

locals {
  oke_ol8_image_id = [
    for s in data.oci_containerengine_node_pool_option.oke_options.sources :
    s.image_id if length(regexall("Oracle-Linux-8", s.source_name)) > 0 
               && !can(regex("aarch64", s.source_name))
               && !can(regex("GPU", s.source_name))
               && !can(regex("gpu", s.source_name))
  ][0]
}

# 3. Define the Kubernetes Control Plane
resource "oci_containerengine_cluster" "k8s_cluster" {
  compartment_id     = var.compartment_ocid
  kubernetes_version = "v1.36.1"
  name               = "identity-gateway-cluster"
  vcn_id             = oci_core_vcn.gateway_vcn.id

  endpoint_config {
    is_public_ip_enabled = true
    subnet_id            = oci_core_subnet.public_lb_subnet.id
  }
  
  options {
    service_lb_subnet_ids = [oci_core_subnet.public_lb_subnet.id]
  }
}

# 4. Define the Worker Node Pool with size = 1 and OKE certified image
resource "oci_containerengine_node_pool" "k8s_node_pool_v3" {
  cluster_id         = oci_containerengine_cluster.k8s_cluster.id
  compartment_id     = var.compartment_ocid
  kubernetes_version = "v1.36.1"
  name               = "gateway-worker-pool-v3"
  
  node_shape = "VM.Standard.E4.Flex"

  node_shape_config {
    ocpus         = 1
    memory_in_gbs = 8
  }

  node_source_details {
    image_id    = local.oke_ol8_image_id
    source_type = "IMAGE"
  }

  node_config_details {
    placement_configs {
      availability_domain = data.oci_identity_availability_domains.ads.availability_domains[0].name
      subnet_id           = oci_core_subnet.private_node_subnet.id
    }
    size = 1
  }
}

data "oci_containerengine_cluster_kube_config" "cluster_kube_config" {
  cluster_id    = oci_containerengine_cluster.k8s_cluster.id
  token_version = "2.0.0" 
}

resource "local_file" "kubeconfig" {
  content  = data.oci_containerengine_cluster_kube_config.cluster_kube_config.content
  filename = "${path.module}/kubeconfig"
}