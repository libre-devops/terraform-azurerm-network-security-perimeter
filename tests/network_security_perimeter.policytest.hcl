policytest {
  targets = ["network_security_perimeter.policy.hcl"]
}

resource "azurerm_network_security_perimeter_association" "enforced" {
  attrs = {
    access_mode = "Enforced"
  }
}

# The module's default, meant for the time when the rules are being tested.
resource "azurerm_network_security_perimeter_association" "learning" {
  expect_failure = true
  attrs = {
    access_mode = "Learning"
  }
}

resource "azurerm_network_security_perimeter_association" "audit" {
  expect_failure = true
  attrs = {
    access_mode = "Audit"
  }
}
