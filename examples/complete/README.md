<!--
  Header for the complete example README. Edit this file, then run `just docs`
  (or ./Sort-LdoTerraform.ps1 -IncludeExamples) to regenerate the section between the markers.
  The example's main.tf is embedded into the README automatically (see .terraform-docs.yml).
-->
<div align="center">
  <a href="https://libredevops.org">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://libredevops.org/assets/libre-devops-white.png">
      <img alt="Libre DevOps" src="https://libredevops.org/assets/libre-devops-black.png" width="200">
    </picture>
  </a>
</div>

# Complete example

Exercises the fuller surface of this module. The environment comes from the Terraform workspace
(`terraform.workspace`), not a variable. Run it with `just e2e complete`, which applies the stack
then always destroys it.

[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)

<!-- BEGIN_TF_DOCS -->
## Example configuration

```hcl
locals {
  location       = lookup(var.regions, var.loc, "uksouth")
  rg_name        = "rg-${var.short}-${var.loc}-${terraform.workspace}-002"
  nsp_name       = "nsp-${var.short}-${var.loc}-${terraform.workspace}-002"
  law_logs_name  = "log-${var.short}-${var.loc}-${terraform.workspace}-002"
  law_assoc_name = "log-${var.short}-${var.loc}-${terraform.workspace}-003"
}

module "tags" {
  source  = "libre-devops/tags/azurerm"
  version = "~> 4.0"

  environment     = "prd"
  cost_centre     = "1888/67"
  owner           = "platform@example.com"
  deployed_branch = var.deployed_branch
  deployed_repo   = var.deployed_repo
  additional_tags = { Application = "terraform-azurerm-network-security-perimeter" }
}

module "rg" {
  source  = "libre-devops/rg/azurerm"
  version = "~> 5.0"

  resource_groups = [{ name = local.rg_name, location = local.location, tags = module.tags.tags }]
}

# Two workspaces: one receives the perimeter logs, the other is the PaaS resource brought inside the
# perimeter (Log Analytics is a perimeter-supported resource, per the provider docs).
module "log_analytics" {
  source  = "libre-devops/log-analytics-workspace/azurerm"
  version = "~> 5.0"

  resource_group_id = module.rg.ids[local.rg_name]
  location          = local.location
  tags              = module.tags.tags

  log_analytics_workspaces = {
    (local.law_logs_name) = {}
    # The workspace brought inside the perimeter has a system-assigned identity: Azure warns
    # (MissingIdentityConfiguration) that intra-perimeter communication is only authenticated via a
    # managed identity, so associated resources should have one.
    (local.law_assoc_name) = { identity = { type = "SystemAssigned" } }
  }
}

# Complete call: a perimeter with inbound and outbound rules, with a workspace associated in Enforced
# mode (the perimeter actively gates the resource's public endpoints). Onboard in Learning first, then
# move to Enforced once the access rules are validated.
module "nsp" {
  source = "../../"

  resource_group_id = module.rg.ids[local.rg_name]
  location          = local.location
  tags              = module.tags.tags

  network_security_perimeters = {
    (local.nsp_name) = {
      profiles = {
        "default" = {
          access_rules = {
            "allow-corp-inbound" = {
              direction        = "Inbound"
              address_prefixes = ["203.0.113.0/24"]
            }
            "allow-updates-outbound" = {
              direction = "Outbound"
              fqdns     = ["packages.microsoft.com"]
            }
          }
          associations = {
            "law" = {
              resource_id = module.log_analytics.workspace_ids[local.law_assoc_name]
              access_mode = "Enforced"
            }
          }
        }
      }
    }
  }
}

# Ship the perimeter's access logs to the logs workspace via the diagnostic-settings module. Metrics
# are disabled because the perimeter exposes logs, not metrics.
module "diagnostics" {
  source  = "libre-devops/diagnostic-settings/azurerm"
  version = "~> 5.0"

  log_analytics_workspace_id = module.log_analytics.workspace_ids[local.law_logs_name]

  diagnostic_settings = {
    "nsp" = {
      target_resource_id = module.nsp.ids[local.nsp_name]
      enable_all_metrics = false
    }
  }
}
```

## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.17.0, < 2.0.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | >= 5.0.0, < 6.0.0 |

## Providers

No providers.

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_diagnostics"></a> [diagnostics](#module\_diagnostics) | libre-devops/diagnostic-settings/azurerm | ~> 5.0 |
| <a name="module_log_analytics"></a> [log\_analytics](#module\_log\_analytics) | libre-devops/log-analytics-workspace/azurerm | ~> 5.0 |
| <a name="module_nsp"></a> [nsp](#module\_nsp) | ../../ | n/a |
| <a name="module_rg"></a> [rg](#module\_rg) | libre-devops/rg/azurerm | ~> 5.0 |
| <a name="module_tags"></a> [tags](#module\_tags) | libre-devops/tags/azurerm | ~> 4.0 |

## Resources

No resources.

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_deployed_branch"></a> [deployed\_branch](#input\_deployed\_branch) | Git branch the deployment came from. Auto-filled in CI from TF\_VAR\_deployed\_branch. | `string` | `""` | no |
| <a name="input_deployed_repo"></a> [deployed\_repo](#input\_deployed\_repo) | Repository URL the deployment came from. Auto-filled in CI from TF\_VAR\_deployed\_repo. | `string` | `""` | no |
| <a name="input_loc"></a> [loc](#input\_loc) | Outfix: short Azure region code used in resource names (for example uks). | `string` | `"uks"` | no |
| <a name="input_regions"></a> [regions](#input\_regions) | Map of short region codes to Azure region slugs. | `map(string)` | <pre>{<br/>  "eus": "eastus",<br/>  "euw": "westeurope",<br/>  "uks": "uksouth",<br/>  "ukw": "ukwest"<br/>}</pre> | no |
| <a name="input_short"></a> [short](#input\_short) | Infix: short product code used in resource names. | `string` | `"ldo"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_association_ids"></a> [association\_ids](#output\_association\_ids) | The perimeter association ids. |
| <a name="output_diagnostic_setting_ids"></a> [diagnostic\_setting\_ids](#output\_diagnostic\_setting\_ids) | The diagnostic setting ids shipping perimeter logs to the workspace. |
| <a name="output_perimeter_ids"></a> [perimeter\_ids](#output\_perimeter\_ids) | Map of perimeter name to resource id. |
| <a name="output_tags"></a> [tags](#output\_tags) | The tags applied to the resources. |
<!-- END_TF_DOCS -->
