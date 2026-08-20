# 1. Virtual Cloud Network (VCN)
resource "oci_core_vcn" "gateway_vcn" {
  compartment_id = var.compartment_ocid
  cidr_block     = "10.0.0.0/16"
  display_name   = "identity-gateway-vcn"
  dns_label      = "gatewayvcn"
}

# 2. Internet Gateway for Public API Endpoint & Load Balancers
resource "oci_core_internet_gateway" "igw" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.gateway_vcn.id
  display_name   = "gateway-igw"
}

# 3. NAT Gateway for Private Worker Nodes Outbound Internet Access
resource "oci_core_nat_gateway" "nat_gw" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.gateway_vcn.id
  display_name   = "gateway-nat-gw"
}

# 4. Service Gateway for Private Worker Nodes to Reach OCI Services (OCIR, etc.)
data "oci_core_services" "all_services" {
  filter {
    name   = "name"
    values = ["All .* Services In Oracle Services Network"]
    regex  = true
  }
}

resource "oci_core_service_gateway" "service_gw" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.gateway_vcn.id
  services {
    service_id = data.oci_core_services.all_services.services[0].id
  }
  display_name = "gateway-service-gw"
}

# 5. Public Route Table (For API Endpoint & Load Balancers)
resource "oci_core_route_table" "public_rt" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.gateway_vcn.id
  display_name   = "gateway-public-rt"

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.igw.id
  }
}

# 6. Private Route Table (Routing to NAT & Service Gateways)
resource "oci_core_route_table" "private_rt" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.gateway_vcn.id
  display_name   = "gateway-private-rt"

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_nat_gateway.nat_gw.id
  }

  route_rules {
    destination       = data.oci_core_services.all_services.services[0].cidr_block
    destination_type  = "SERVICE_CIDR_BLOCK"
    network_entity_id = oci_core_service_gateway.service_gw.id
  }
}

# 7. Security Lists
resource "oci_core_security_list" "public_sec_list" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.gateway_vcn.id
  display_name   = "gateway-public-sec-list"

  ingress_security_rules {
    protocol = "6"
    source   = "0.0.0.0/0"
    tcp_options {
      min = 6443
      max = 6443
    }
  }

  ingress_security_rules {
    protocol = "6"
    source   = "10.0.0.0/16"
    tcp_options {
      min = 12250
      max = 12250
    }
  }

  ingress_security_rules {
    protocol = "all"
    source   = "10.0.0.0/16"
  }

  egress_security_rules {
    protocol    = "all"
    destination = "0.0.0.0/0"
  }
}

resource "oci_core_security_list" "private_sec_list" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.gateway_vcn.id
  display_name   = "gateway-private-sec-list"

  ingress_security_rules {
    protocol = "all"
    source   = "10.0.0.0/16"
  }

  ingress_security_rules {
    protocol = "6"
    source   = "10.0.0.0/16"
    tcp_options {
      min = 10250
      max = 10250
    }
  }

  egress_security_rules {
    protocol    = "all"
    destination = "0.0.0.0/0"
  }
}
# 8. Subnets with fresh CIDRs and DNS labels to avoid OCI conflicts
resource "oci_core_subnet" "public_lb_subnet" {
  compartment_id    = var.compartment_ocid
  vcn_id            = oci_core_vcn.gateway_vcn.id
  cidr_block        = "10.0.3.0/24" # Shifted to avoid old overlap
  display_name      = "public-lb-subnet"
  dns_label         = "publbsub"     # Changed to avoid duplicate label error
  route_table_id    = oci_core_route_table.public_rt.id
  security_list_ids = [oci_core_security_list.public_sec_list.id]
}

resource "oci_core_subnet" "private_node_subnet" {
  compartment_id             = var.compartment_ocid
  vcn_id                     = oci_core_vcn.gateway_vcn.id
  cidr_block                 = "10.0.4.0/24" # Shifted private range
  display_name               = "private-node-subnet"
  dns_label                  = "privnodes"   # Changed to avoid conflict
  prohibit_public_ip_on_vnic = true
  route_table_id             = oci_core_route_table.private_rt.id
  security_list_ids          = [oci_core_security_list.private_sec_list.id]
}