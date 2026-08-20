# ==========================================
# 1. IAM Dynamic Groups for DevOps
# ==========================================

resource "oci_identity_dynamic_group" "devops_build_dg" {
  compartment_id = var.tenancy_ocid
  name           = "identity-gateway-build-dg-${random_string.suffix.result}"
  description    = "Dynamic group for OCI DevOps build pipeline runners"
  matching_rule  = "All {resource.type = 'devopsbuildpipeline', resource.compartment.id = '${var.compartment_ocid}'}"
}

resource "oci_identity_dynamic_group" "devops_deploy_dg" {
  compartment_id = var.tenancy_ocid
  name           = "identity-gateway-deploy-dg-${random_string.suffix.result}"
  description    = "Dynamic group for OCI DevOps deployment pipeline runners"
  matching_rule  = "All {resource.type = 'devopsdeploypipeline', resource.compartment.id = '${var.compartment_ocid}'}"
}

resource "random_string" "suffix" {
  length  = 4
  special = false
  upper   = false
}

# ==========================================
# 2. OCI DevOps Project & Notification Topic
# ==========================================

resource "oci_ons_notification_topic" "devops_topic" {
  compartment_id = var.compartment_ocid
  name           = "identity-gateway-devops-topic"
  description    = "Notification topic for Identity Gateway DevOps pipeline"
}

resource "oci_devops_project" "devops_project" {
  compartment_id = var.compartment_ocid
  name           = "identity-gateway-devops-project"
  description    = "CI/CD automation project for Identity Gateway microservices"

  notification_config {
    topic_id = oci_ons_notification_topic.devops_topic.id
  }
}

resource "oci_devops_repository" "code_repo" {
  project_id      = oci_devops_project.devops_project.id
  name            = "identity-gateway-repo"
  repository_type = "HOSTED"
  description     = "Hosted Git code repository for Auth and User Profile microservices"
}

# ==========================================
# 3. Pipelines, Artifacts & Automated Stages
# ==========================================

resource "oci_devops_build_pipeline" "build_pipeline" {
  project_id   = oci_devops_project.devops_project.id
  display_name = "identity-gateway-build-pipeline"
  description  = "Build pipeline to compile, containerize, and push images to OCIR"
}

resource "oci_devops_deploy_pipeline" "deploy_pipeline" {
  project_id   = oci_devops_project.devops_project.id
  display_name = "identity-gateway-deploy-pipeline"
  description  = "Deployment pipeline for rolling updates to OKE cluster"
}

resource "oci_devops_build_pipeline_stage" "build_stage" {
  build_pipeline_id         = oci_devops_build_pipeline.build_pipeline.id
  build_pipeline_stage_type = "BUILD"
  display_name              = "CompileAndPushToOCIR"
  build_spec_file           = "build_spec.yaml"
  image                     = "OL8_X86_64_STANDARD_10"

  build_pipeline_stage_predecessor_collection {
    items {
      id = oci_devops_build_pipeline.build_pipeline.id
    }
  }

  build_source_collection {
    items {
      connection_type = "DEVOPS_CODE_REPOSITORY"
      repository_id   = oci_devops_repository.code_repo.id
      repository_url  = oci_devops_repository.code_repo.http_url
      name            = "source_repo"
      branch          = "main"
    }
  }
}


resource "oci_devops_deploy_artifact" "k8s_manifest_artifact" {
  project_id                 = oci_devops_project.devops_project.id
  argument_substitution_mode = "NONE"
  deploy_artifact_type       = "KUBERNETES_MANIFEST"
  display_name               = "k8s-manifest"

  deploy_artifact_source {
    deploy_artifact_source_type = "INLINE"
    base64encoded_content       = filebase64("${path.module}/ingress.yaml")
  }
}

data "oci_containerengine_clusters" "existing_clusters" {
  compartment_id = var.compartment_ocid
}

resource "oci_devops_deploy_environment" "oke_env" {
  project_id              = oci_devops_project.devops_project.id
  deploy_environment_type = "OKE_CLUSTER"
  cluster_id              = data.oci_containerengine_clusters.existing_clusters.clusters[0].id
  display_name            = "identity-gateway-oke-env"
}

resource "oci_devops_deploy_stage" "oke_deploy_stage" {
  deploy_pipeline_id = oci_devops_deploy_pipeline.deploy_pipeline.id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "RollingUpdateToOKE"

  deploy_stage_predecessor_collection {
    items {
      id = oci_devops_deploy_pipeline.deploy_pipeline.id
    }
  }

  oke_cluster_deploy_environment_id       = oci_devops_deploy_environment.oke_env.id
  kubernetes_manifest_deploy_artifact_ids = [oci_devops_deploy_artifact.k8s_manifest_artifact.id]
}

resource "oci_devops_trigger" "git_push_trigger" {
  project_id     = oci_devops_project.devops_project.id
  trigger_source = "DEVOPS_CODE_REPOSITORY"
  repository_id  = oci_devops_repository.code_repo.id
  display_name   = "TriggerBuildOnPush"

  actions {
    type              = "TRIGGER_BUILD_PIPELINE"
    build_pipeline_id = oci_devops_build_pipeline.build_pipeline.id
  }
}

# ==========================================
# 4. Automatic Project Logging Configuration
# ==========================================

resource "oci_logging_log_group" "devops_log_group" {
  compartment_id = var.compartment_ocid
  display_name   = "identity-gateway-log-group"
  description    = "Log group for Identity Gateway DevOps project pipelines"
}

resource "oci_logging_log" "devops_project_log" {
  display_name = "identity-gateway-project-log"
  log_group_id = oci_logging_log_group.devops_log_group.id
  log_type     = "SERVICE"
  is_enabled   = true

  configuration {
    source {
      source_type = "OCISERVICE"
      service     = "devops"
      resource    = oci_devops_project.devops_project.id
      category    = "all"
    }
  }
}