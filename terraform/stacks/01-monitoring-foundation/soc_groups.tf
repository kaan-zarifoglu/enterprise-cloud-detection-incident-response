# Dedicated Sentinel reader and responder security groups.
resource "azuread_group" "soc_sentinel_readers" {
  display_name            = "sg-azure-soc-sentinel-readers"
  description             = "Approved SOC analysts for read-only Microsoft Sentinel triage."
  security_enabled        = true
  mail_enabled            = false
  assignable_to_role      = false
  owners                  = [data.azuread_client_config.current.object_id]
  prevent_duplicate_names = true
  members                 = [var.soc_pilot_user_object_id]
}

resource "azuread_group" "soc_sentinel_responders" {
  display_name            = "sg-azure-soc-sentinel-responders"
  description             = "Approved SOC responders for scoped Microsoft Sentinel incident response."
  security_enabled        = true
  mail_enabled            = false
  assignable_to_role      = false
  owners                  = [data.azuread_client_config.current.object_id]
  prevent_duplicate_names = true
  members                 = []
}
