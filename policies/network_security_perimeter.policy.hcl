# Where a perimeter's associations should end up: Enforced. The module starts them in Learning. In an HCP
# Terraform or Terraform Enterprise policy set this checks every azurerm_network_security_perimeter_association
# in a plan, whichever module or resource block it comes from.
policy {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 5.0.0, < 6.0.0"
    }
  }
}

resource_policy "azurerm_network_security_perimeter_association" "access_mode_enforced" {
  enforcement_level = "advisory"

  enforce {
    condition     = attrs.access_mode == "Enforced"
    error_message = "Set access_mode to Enforced, so that only the perimeter's rules decide who reaches the resource over public networks. Ignore this while you are testing the rules in Learning or Audit mode, or if public network access on the resource is SecuredByPerimeter."
  }
}
